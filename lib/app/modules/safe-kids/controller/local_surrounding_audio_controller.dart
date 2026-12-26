import 'dart:async';

import 'package:get/get.dart';

import 'package:fgtracker/app/Data/Services/surrounding_audio_manager.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_state.dart';

import 'parent_dashboard_controller.dart';

class LocalSurroundingAudioController extends GetxController {
  final SurroundingAudioManager manager =
  SurroundingAudioManager.register();

  final ParentDashboardController dashboard =
  Get.find<ParentDashboardController>();

  final RxBool isListening = false.obs;
  final RxBool isLoading = false.obs;
  final RxBool isAvailabilityLoading = false.obs;

  final RxList<double> waveform = <double>[].obs;

  final RxList<Map<String, dynamic>> availableDevices =
      <Map<String, dynamic>>[].obs;

  final RxnString selectedSharingId = RxnString();

  final RxString availabilityError = ''.obs;

  RxInt get elapsedSeconds => manager.elapsedSeconds;

  RxDouble get parentVolume => manager.parentVolume;

  Rx<SurroundingAudioState> get sessionState =>
      manager.sessionState;

  RxString get errorMessage => manager.errorMessage;

  Worker? _sessionWorker;
  Worker? _availabilityWorker;
  Worker? _childWorker;
  Worker? _childrenWorker;
  Worker? _connectionWorker;

  bool _closing = false;

  int _availabilityGeneration = 0;

  int? _groupId;
  int? _childId;

  // ─────────────────────────────────────────
  // GETTERS
  // ─────────────────────────────────────────

  bool get hasAvailableDevices =>
      availableDevices.isNotEmpty;

  bool get hasSelectedDevice =>
      selectedSharingId.value != null &&
          availableDevices.any(
                (device) =>
            device['sharingId'] ==
                selectedSharingId.value,
          );

  bool get isSocketConnected =>
      manager.socketConnected.value;

  String get selectedChildName =>
      dashboard.selectedChild?.name ?? 'Child';

  bool get isWaitingForApproval =>
      sessionState.value ==
          SurroundingAudioState.waitingForApproval;

  bool get canStop {
    final state = sessionState.value;

    return state == SurroundingAudioState.requesting ||
        state == SurroundingAudioState.waitingForApproval ||
        state == SurroundingAudioState.connecting ||
        state == SurroundingAudioState.listening;
  }

  bool get hasActiveOrPendingSession =>
      manager.currentSession.value != null ||
          manager.pendingSessionId.value != null ||
          canStop;

  // ─────────────────────────────────────────
  // INITIALIZATION
  // ─────────────────────────────────────────

  @override
  void onInit() {
    super.onInit();

    _resetWaveform();

    _syncSessionState(manager.sessionState.value);

    _sessionWorker = ever<SurroundingAudioState>(
      manager.sessionState,
      _syncSessionState,
    );

    _availabilityWorker = ever<int>(
      manager.availabilityRevision,
          (_) {
        if (!_closing && manager.isConnected) {
          unawaited(refreshAvailability());
        }
      },
    );

    _childWorker = ever<int>(
      dashboard.selectedChildIndex,
          (_) {
        unawaited(_handleChildChanged());
      },
    );

    _childrenWorker = ever(
      dashboard.children,
          (_) {
        unawaited(_handleChildChanged());
      },
    );

    _connectionWorker = ever<bool>(
      manager.socketConnected,
          (connected) {
        if (_closing) return;

        if (!connected) {
          _availabilityGeneration++;

          availableDevices.clear();

          selectedSharingId.value = null;

          isAvailabilityLoading.value = false;

          availabilityError.value =
          'Surrounding Audio connection lost';
        }
      },
    );

    unawaited(_handleChildChanged());
  }

  // ─────────────────────────────────────────
  // SESSION STATE
  // ─────────────────────────────────────────

  void _syncSessionState(
      SurroundingAudioState state,
      ) {
    if (_closing) return;

    isListening.value =
        state == SurroundingAudioState.listening;

    isLoading.value = state.isLoading;

    if (!isListening.value) {
      _resetWaveform();
    }
  }

  // ─────────────────────────────────────────
  // SELECTED CHILD CONTEXT
  // ─────────────────────────────────────────

  Future<void> _handleChildChanged() async {
    if (_closing) return;

    final newGroupId = int.tryParse(
      dashboard.groupId,
    );

    final newChildId = int.tryParse(
      dashboard.selectedChild?.userId ?? '',
    );

    if (_groupId == newGroupId &&
        _childId == newChildId &&
        newGroupId != null &&
        newChildId != null) {
      return;
    }

    _availabilityGeneration++;

    availableDevices.clear();

    selectedSharingId.value = null;

    availabilityError.value = '';

    isAvailabilityLoading.value = false;

    _groupId = newGroupId;
    _childId = newChildId;

    final session = manager.currentSession.value;
    final pendingSession = manager.pendingSession.value;

    final activeChildChanged =
        session != null &&
            (session.groupId != newGroupId ||
                session.childId != newChildId);

    final pendingChildChanged =
        pendingSession != null &&
            (pendingSession.groupId != newGroupId ||
                pendingSession.childId != newChildId);

    if (activeChildChanged || pendingChildChanged) {
      await stopListening();
    }

    if (_closing ||
        _groupId != newGroupId ||
        _childId != newChildId) {
      return;
    }

    await refreshAvailability();
  }

  // ─────────────────────────────────────────
  // FETCH SHARING AVAILABILITY
  // ─────────────────────────────────────────

  Future<void> refreshAvailability() async {
    if (_closing) return;

    final groupId = _groupId;
    final childId = _childId;

    final generation = ++_availabilityGeneration;

    if (groupId == null ||
        groupId <= 0 ||
        childId == null ||
        childId <= 0) {
      availableDevices.clear();

      selectedSharingId.value = null;

      isAvailabilityLoading.value = false;

      availabilityError.value =
      'Please select a valid child';

      return;
    }

    isAvailabilityLoading.value = true;

    availabilityError.value = '';

    try {
      await manager.initialize();

      if (_closing ||
          generation != _availabilityGeneration ||
          _groupId != groupId ||
          _childId != childId) {
        return;
      }

      if (!manager.isConnected) {
        throw StateError(
          'Surrounding Audio socket is disconnected',
        );
      }

      final response =
      await manager.repository.getSharingStatus(
        groupId: groupId,
        childId: childId,
      );

      if (_closing ||
          generation != _availabilityGeneration ||
          _groupId != groupId ||
          _childId != childId ||
          !manager.isConnected) {
        return;
      }

      final devices = _parseSharingDevices(
        response,
        groupId: groupId,
        childId: childId,
      );

      final previousSharingId =
          selectedSharingId.value;

      availableDevices.assignAll(devices);

      if (devices.isEmpty) {
        selectedSharingId.value = null;
        return;
      }

      final previousDeviceExists = devices.any(
            (device) =>
        device['sharingId'] ==
            previousSharingId,
      );

      if (previousDeviceExists) {
        selectedSharingId.value =
            previousSharingId;
      } else if (devices.length == 1 &&
          !hasActiveOrPendingSession) {
        selectedSharingId.value =
        devices.first['sharingId'] as String;
      } else {
        selectedSharingId.value = null;
      }
    } catch (_) {
      if (_closing ||
          generation != _availabilityGeneration) {
        return;
      }

      availableDevices.clear();

      selectedSharingId.value = null;

      availabilityError.value =
      'Unable to fetch sharing availability';
    } finally {
      if (!_closing &&
          generation == _availabilityGeneration) {
        isAvailabilityLoading.value = false;
      }
    }
  }

  // ─────────────────────────────────────────
  // PARSE BACKEND SHARING ARRAY
  // ─────────────────────────────────────────

  List<Map<String, dynamic>> _parseSharingDevices(
      dynamic response, {
        required int groupId,
        required int childId,
      }) {
    if (response is! Map) {
      throw const FormatException(
        'Invalid sharing response',
      );
    }

    if (response['success'] != true) {
      throw const FormatException(
        'Sharing status request failed',
      );
    }

    final sharing = response['sharing'];

    if (sharing is! List) {
      throw const FormatException(
        'Sharing array is missing',
      );
    }

    final devices = <Map<String, dynamic>>[];

    final seenIds = <String>{};

    for (final item in sharing) {
      if (item is! Map) {
        throw const FormatException(
          'Invalid sharing device',
        );
      }

      final device =
      Map<String, dynamic>.from(item);

      // Only enabled devices are available.

      if (device['enabled'] != true) {
        continue;
      }

      // Validate requested group and child.

      if (device['groupId'] != groupId ||
          device['childId'] != childId) {
        continue;
      }

      final parentId = device['parentId'];

      if (parentId is! int || parentId <= 0) {
        continue;
      }

      // Backend sharingId is a string.

      final rawId = device['sharingId'];

      if (rawId is! String) {
        continue;
      }

      final sharingId = rawId.trim();

      if (sharingId.isEmpty) {
        continue;
      }

      // Prevent duplicate sharing devices.

      if (!seenIds.add(sharingId)) {
        continue;
      }

      device['sharingId'] = sharingId;

      devices.add(device);
    }

    return devices;
  }

  // ─────────────────────────────────────────
  // DEVICE SELECTION
  // ─────────────────────────────────────────

  void selectDevice(String? sharingId) {
    if (_closing ||
        hasActiveOrPendingSession ||
        isLoading.value ||
        isAvailabilityLoading.value) {
      return;
    }

    if (sharingId == null) {
      selectedSharingId.value = null;
      return;
    }

    final exists = availableDevices.any(
          (device) =>
      device['sharingId'] == sharingId,
    );

    if (!exists) return;

    selectedSharingId.value = sharingId;

    availabilityError.value = '';
  }

  String getDeviceName(
      Map<String, dynamic> device,
      int index,
      ) {
    // Backend currently does not provide deviceName.

    return 'Device ${index + 1}';
  }

  // ─────────────────────────────────────────
  // START / STOP LISTENING
  // ─────────────────────────────────────────

  Future<void> toggleListening() async {
    if (_closing) return;

    if (canStop) {
      await stopListening();
      return;
    }

    if (isLoading.value ||
        isAvailabilityLoading.value ||
        hasActiveOrPendingSession) {
      return;
    }

    await startListening();
  }

  Future<void> startListening() async {
    if (_closing ||
        isListening.value ||
        isLoading.value ||
        isAvailabilityLoading.value ||
        hasActiveOrPendingSession) {
      return;
    }

    final groupId = _groupId;
    final childId = _childId;
    final sharingId = selectedSharingId.value;

    if (groupId == null ||
        groupId <= 0 ||
        childId == null ||
        childId <= 0) {
      manager.errorMessage.value =
      'Please select a valid child';
      return;
    }

    if (!hasAvailableDevices) {
      manager.errorMessage.value =
      'Sharing is not available';
      return;
    }

    if (sharingId == null ||
        !hasSelectedDevice) {
      manager.errorMessage.value =
      'Please select a child device';
      return;
    }

    manager.errorMessage.value = '';

    isLoading.value = true;

    try {
      await manager.initialize();

      if (_closing ||
          _groupId != groupId ||
          _childId != childId ||
          selectedSharingId.value != sharingId) {
        return;
      }

      if (!manager.isConnected) {
        manager.errorMessage.value =
        'Unable to connect to Surrounding Audio';
        return;
      }

      if (!hasSelectedDevice ||
          isAvailabilityLoading.value) {
        manager.errorMessage.value =
        'Selected device is no longer available';
        return;
      }


      await manager.requestSession(
        groupId: groupId,
        childId: childId,
        sharingId: sharingId,
      );
    } catch (_) {
      if (!_closing) {
        manager.errorMessage.value =
        'Unable to start audio session';
      }
    } finally {
      if (!_closing) {
        _syncSessionState(
          manager.sessionState.value,
        );
      }
    }
  }

  Future<void> stopListening() async {
    try {
      await manager.stopCurrentSession();
    } catch (_) {
      manager.errorMessage.value =
      'Unable to confirm session termination';
    } finally {
      if (!_closing) {
        _resetWaveform();
      }
    }
  }


  String get formattedDuration {
    final minutes = elapsedSeconds.value ~/ 60;

    final seconds = elapsedSeconds.value % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  void _resetWaveform() {
    waveform.assignAll(
      List<double>.filled(36, 0.08),
    );
  }


  void setParentVolume(double value) {
    if (_closing) return;

    unawaited(_updateVolume(value));
  }

  Future<void> _updateVolume(double value) async {
    try {
      await manager.setParentVolume(value);
    } catch (_) {
      if (!_closing) {
        manager.errorMessage.value =
        'Unable to update audio volume';
      }
    }
  }


  @override
  void onClose() {
    _closing = true;

    _availabilityGeneration++;

    _sessionWorker?.dispose();
    _availabilityWorker?.dispose();
    _childWorker?.dispose();
    _childrenWorker?.dispose();
    _connectionWorker?.dispose();

    _sessionWorker = null;
    _availabilityWorker = null;
    _childWorker = null;
    _childrenWorker = null;
    _connectionWorker = null;

    super.onClose();
  }
}