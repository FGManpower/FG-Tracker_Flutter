import 'dart:async';
import 'dart:developer';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_foreground_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart'
    show Helper, RTCIceCandidate, RTCPeerConnectionState;
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../Model/GroupRes.dart';
import '../Repositories/surrounding_audio_repository.dart';
import 'Socket/surrounding_audio_events.dart';
import 'Socket/surrounding_audio_socket_service.dart';
import 'surrounding_audio_state.dart';
import 'surrounding_audio_session.dart';
import 'surrounding_audio_webrtc_service.dart';
import 'surrounding_audio_permission_service.dart';
import 'surrounding_audio_resource_coordinator.dart';
typedef _AudioSignal = ({
String type,
String sessionId,
int senderId,
Map<String, dynamic> signal,
});

class SurroundingAudioManager extends GetxService with WidgetsBindingObserver {
  static SurroundingAudioManager get instance =>
      Get.find<SurroundingAudioManager>();

  static SurroundingAudioManager register() {
    if (Get.isRegistered<SurroundingAudioManager>()) {
      return instance;
    }

    return Get.put(
      SurroundingAudioManager(),
      permanent: true,
    );
  }

  static const String _offerEvent = 'audioOffer';
  static const String _answerEvent = 'audioAnswer';
  static const String _iceEvent = 'audioIceCandidate';

  static const Map<String, dynamic> iceConfiguration = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
    ],
  };

  final SurroundingAudioSocketService socketService =
  SurroundingAudioSocketService();

  final SurroundingAudioWebRtcService webRtcService =
  SurroundingAudioWebRtcService();

  final SurroundingAudioPermissionService permissionService =
  SurroundingAudioPermissionService();

  final SurroundingAudioResourceCoordinator resourceCoordinator =
      SurroundingAudioResourceCoordinator.instance;
  late final SurroundingAudioRepository repository = SurroundingAudioRepository(
    socketService: socketService,
  );

  final RxBool isInitialized = false.obs;
  final RxBool sharingEnabled = false.obs;
  final RxBool socketConnected = false.obs;
  final RxBool sharingUpdating = false.obs;
  final RxBool consentProcessing = false.obs;

  final RxBool surroundingSoundPreference = false.obs;

  final Rx<SurroundingAudioState> sessionState = SurroundingAudioState.idle.obs;

  final Rxn<SurroundingAudioSession> currentSession =
  Rxn<SurroundingAudioSession>();

  final Rxn<SurroundingAudioSession> pendingSession =
  Rxn<SurroundingAudioSession>();

  final RxnString pendingSessionId = RxnString();
  final RxnString sharingId = RxnString();
  final RxnString terminationReason = RxnString();

  final RxInt availabilityRevision = 0.obs;
  final RxInt elapsedSeconds = 0.obs;

  final RxDouble parentVolume = 0.75.obs;
  final RxString errorMessage = ''.obs;

  final RxList<GroupsResData> childGroups = <GroupsResData>[].obs;

  final Rxn<int> selectedChildGroupId = Rxn<int>();

  Future<void>? _initializing;
  Future<void>? _shutdownFuture;
  Future<void>? _cleanupFuture;
  Future<void> _signalChain = Future<void>.value();
  Future<void> _releaseChain = Future<void>.value();

  Timer? _sessionTimer;
  Timer? _approvalTimer;
  Timer? _connectionTimer;
  Timer? _tickTimer;

  int _sharingGeneration = 0;
  int _connectionGeneration = 0;
  int _sessionGeneration = 0;

  int? _authenticatedUserId;
  int? _sharingParentId;

  String? _captureSessionId;
  String? _peerSessionId;

  bool _shuttingDown = false;
  bool _listenersRegistered = false;
  bool _requestInProgress = false;
  bool _descriptionSent = false;

  final Map<String, void Function(dynamic)> _listeners = {};
  final List<_AudioSignal> _signals = [];
  final List<RTCIceCandidate> _localCandidates = [];

  bool get isListening => sessionState.value == SurroundingAudioState.listening;

  bool get isConnected => socketService.isConnected;

  bool get hasActiveOrPendingSession =>
      currentSession.value != null ||
          pendingSessionId.value != null ||
          _requestInProgress ||
          consentProcessing.value ||
          _cleanupFuture != null ||
          !webRtcService.isCleanupComplete;

  bool get hasValidChildGroup {
    final groupId = selectedChildGroupId.value;

    if (groupId == null || groupId <= 0) {
      return false;
    }

    return childGroups.any(
          (group) => int.tryParse('${group.id}') == groupId,
    );
  }

  bool get hasMultipleChildGroups => childGroups.length > 1;

  GroupsResData? get selectedChildGroup {
    final groupId = selectedChildGroupId.value;

    if (groupId == null) return null;

    for (final group in childGroups) {
      if (int.tryParse('${group.id}') == groupId) {
        return group;
      }
    }

    return null;
  }

  String get formattedDuration {
    final seconds = elapsedSeconds.value;

    final hours = (seconds ~/ 3600).toString().padLeft(2, '0');

    final minutes = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');

    final remainingSeconds = (seconds % 60).toString().padLeft(2, '0');

    return '$hours:$minutes:$remainingSeconds';
  }

  bool isIncomingSession(SurroundingAudioSession session) =>
      session.childId == _authenticatedUserId;

  @override
  void onInit() {
    super.onInit();

    WidgetsBinding.instance.addObserver(this);

    SurroundingAudioForegroundService.registerStopHandler(
      _handleNativeStopRequest,
    );
  }

  void setSurroundingSoundPreference(bool value) {
    surroundingSoundPreference.value = value;
  }

  bool configureAuthenticatedUser(int userId) {
    if (userId <= 0 || _shuttingDown) {
      return false;
    }

    if (_authenticatedUserId == userId) {
      return true;
    }

    if (_authenticatedUserId != null &&
        (isConnected || sharingEnabled.value || hasActiveOrPendingSession)) {
      return false;
    }

    _authenticatedUserId = userId;

    return true;
  }

  @override
  void didChangeAppLifecycleState(
      AppLifecycleState state,
      ) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      final session = pendingSession.value;

      if (session != null && session.childId == _authenticatedUserId) {
        permissionService.dismissSessionConsent(
          sessionId: session.sessionId,
        );

        unawaited(
          declinePendingSession(
            sessionId: session.sessionId,
          ),
        );
      }

      final active = currentSession.value;

      if (state == AppLifecycleState.detached &&
          active != null &&
          active.childId == _authenticatedUserId) {
        unawaited(stopCurrentSession());
      }
    }
  }

  void updateChildGroups(
      List<GroupsResData> groups,
      ) {
    if (_shuttingDown) return;

    final validGroups = <GroupsResData>[];
    final seenIds = <int>{};

    for (final group in groups) {
      if (group.isSafeKid != true || group.isCreator != false) {
        continue;
      }

      final groupId = int.tryParse('${group.id}');

      if (groupId == null || groupId <= 0 || !seenIds.add(groupId)) {
        continue;
      }

      validGroups.add(group);
    }

    final previousGroupId = selectedChildGroupId.value;

    childGroups.assignAll(validGroups);

    if (!hasValidChildGroup) {
      selectedChildGroupId.value = null;

      if (previousGroupId != null &&
          (sharingEnabled.value ||
              sharingUpdating.value ||
              hasActiveOrPendingSession)) {
        _sharingGeneration++;

        sharingEnabled.value = false;
        sharingId.value = null;
        _sharingParentId = null;

        unawaited(
          _handleInvalidGroupContext(
            previousGroupId,
          ),
        );

        return;
      }
    }

    if (validGroups.length == 1 &&
        !hasActiveOrPendingSession &&
        _cleanupFuture == null &&
        !sharingEnabled.value &&
        !sharingUpdating.value) {
      selectedChildGroupId.value = int.tryParse('${validGroups.first.id}');
    }
  }

  bool selectChildGroup(int groupId) {
    if (_shuttingDown ||
        sharingUpdating.value ||
        sharingEnabled.value ||
        hasActiveOrPendingSession ||
        _cleanupFuture != null ||
        groupId <= 0) {
      return false;
    }

    final exists = childGroups.any(
          (group) => int.tryParse('${group.id}') == groupId,
    );

    if (!exists) return false;

    selectedChildGroupId.value = groupId;

    return true;
  }

  Future<void> _handleInvalidGroupContext(
      int groupId,
      ) async {
    sharingUpdating.value = true;

    try {
      await clearLocalSession();

      if (isConnected && !_shuttingDown) {
        await repository.stopSharing(
          groupId: groupId,
        );
      }
    } catch (_) {
      log(
        '[SURROUNDING AUDIO] Invalid group cleanup failed',
      );
    } finally {
      sharingUpdating.value = false;
    }

    if (_shuttingDown) return;

    errorMessage.value = 'Selected Safe Kids group is no longer available';

    sessionState.value = SurroundingAudioState.unavailable;
  }

  void _resetChildGroupContext() {
    selectedChildGroupId.value = null;
    childGroups.clear();
  }

  Future<void> initialize() async {
    if (_shuttingDown) return;

    if (isInitialized.value && isConnected) {
      return;
    }

    final pending = _initializing;

    if (pending != null) {
      await pending;
      return;
    }

    final operation = _initializeInternal();

    _initializing = operation;

    try {
      await operation;
    } finally {
      if (identical(_initializing, operation)) {
        _initializing = null;
      }
    }
  }

  Future<void> _initializeInternal() async {
    try {
      SurroundingAudioForegroundService.registerStopHandler(
        _handleNativeStopRequest,
      );

      errorMessage.value = '';

      socketService.initialize();

      _registerSocketListeners();

      await repository.initialize();

      if (_shuttingDown) return;

      isInitialized.value = isConnected;
      socketConnected.value = isConnected;

      if (!hasActiveOrPendingSession && _cleanupFuture == null) {
        sessionState.value = SurroundingAudioState.idle;
      }

      log('[SURROUNDING AUDIO] Manager initialized');
    } catch (_) {
      if (_shuttingDown) return;

      isInitialized.value = false;
      socketConnected.value = false;

      sessionState.value = SurroundingAudioState.error;

      errorMessage.value = 'Unable to connect to Surrounding Audio';
    }
  }

  void _registerSocketListeners() {
    if (_listenersRegistered) return;

    _listenersRegistered = true;

    _addListener(
      'connect',
      _onSocketConnected,
    );

    _addListener(
      'disconnect',
      _onSocketDisconnected,
    );

    _addListener(
      SurroundingAudioEvents.sharingChanged,
      _onSharingChanged,
    );

    _addListener(
      SurroundingAudioEvents.sessionRequested,
      _onSessionRequested,
    );

    _addListener(
      SurroundingAudioEvents.sessionStarted,
      _onSessionRequested,
    );

    _addListener(
      SurroundingAudioEvents.sessionAccepted,
      _onSessionAccepted,
    );

    _addListener(
      SurroundingAudioEvents.sessionHandled,
      _onSessionHandled,
    );

    _addListener(
      SurroundingAudioEvents.sessionEnded,
      _onSessionEnded,
    );

    _addListener(
      _offerEvent,
          (data) => _onSignal(_offerEvent, data),
    );

    _addListener(
      _answerEvent,
          (data) => _onSignal(_answerEvent, data),
    );

    _addListener(
      _iceEvent,
          (data) => _onSignal(_iceEvent, data),
    );
  }

  void _addListener(
      String event,
      void Function(dynamic) callback,
      ) {
    if (_listeners.containsKey(event)) return;

    repository.onEvent(event, callback);

    _listeners[event] = callback;
  }

  void _removeSocketListeners() {
    for (final entry in _listeners.entries) {
      repository.offEvent(
        entry.key,
        entry.value,
      );
    }

    _listeners.clear();

    _listenersRegistered = false;
  }

  void _onSocketConnected(dynamic _) {
    if (_shuttingDown) return;

    _connectionGeneration++;

    socketConnected.value = true;
    isInitialized.value = true;
    errorMessage.value = '';

    availabilityRevision.value++;

    if (!hasActiveOrPendingSession && _cleanupFuture == null) {
      sessionState.value = SurroundingAudioState.idle;
    }

    log('[SURROUNDING AUDIO] Socket connected');
  }

  void _onSocketDisconnected(dynamic _) {
    if (_shuttingDown) return;

    _connectionGeneration++;
    _sharingGeneration++;
    _sessionGeneration++;

    sharingUpdating.value = false;

    socketConnected.value = false;
    isInitialized.value = false;

    sharingEnabled.value = false;
    sharingId.value = null;
    _sharingParentId = null;

    permissionService.dismissAllConsentDialogs();

    availabilityRevision.value++;

    unawaited(_handleDisconnection());
  }

  Future<void> _handleDisconnection() async {
    final generation = _connectionGeneration;

    try {
      await clearLocalSession();
    } catch (_) {
      log(
        '[SURROUNDING AUDIO] Disconnect cleanup failed',
      );
    }

    if (_shuttingDown || generation != _connectionGeneration) {
      return;
    }

    terminationReason.value = 'disconnected';

    sessionState.value = SurroundingAudioState.disconnected;

    errorMessage.value = 'Audio connection lost';
  }

  SurroundingAudioSession? _parseSession(
      dynamic data,
      ) {
    if (data is! Map) return null;

    try {
      return SurroundingAudioSession.fromJson(
        Map<String, dynamic>.from(data),
      );
    } catch (_) {
      return null;
    }
  }

  bool _matchesSession(
      SurroundingAudioSession first,
      SurroundingAudioSession second,
      ) {
    return first.sessionId == second.sessionId &&
        first.groupId == second.groupId &&
        first.parentId == second.parentId &&
        first.childId == second.childId;
  }

  Future<bool> enableSharing() async {
    if (_shuttingDown ||
        sharingUpdating.value ||
        _cleanupFuture != null ||
        hasActiveOrPendingSession ||
        !hasValidChildGroup ||
        !permissionService.isAppVisible ||
        resourceCoordinator.isCallReserved) {
      return false;
    }

    if (sharingEnabled.value && sharingId.value != null && isConnected) {
      return true;
    }

    final groupId = selectedChildGroupId.value!;
    final userId = _authenticatedUserId;
    final generation = ++_sharingGeneration;

    sharingUpdating.value = true;
    errorMessage.value = '';

    try {
      await initialize();

      if (_shuttingDown ||
          generation != _sharingGeneration ||
          !isConnected ||
          !hasValidChildGroup ||
          selectedChildGroupId.value != groupId ||
          _authenticatedUserId != userId) {
        return false;
      }

      final connectionGeneration = _connectionGeneration;

      final response = await repository.startSharing(
        groupId: groupId,
      );

      final childId = response['childId'];

      if (_shuttingDown ||
          generation != _sharingGeneration ||
          connectionGeneration != _connectionGeneration ||
          !isConnected ||
          selectedChildGroupId.value != groupId ||
          childId is! int ||
          childId <= 0 ||
          (userId != null && childId != userId)) {
        return false;
      }

      _authenticatedUserId = childId;

      _sharingParentId = response['parentId'] as int;

      sharingId.value = response['sharingId'] as String;

      sharingEnabled.value = true;

      availabilityRevision.value++;

      return true;
    } catch (_) {
      if (generation == _sharingGeneration) {
        sharingEnabled.value = false;
        sharingId.value = null;
        _sharingParentId = null;

        errorMessage.value = 'Unable to enable audio sharing';
      }

      return false;
    } finally {
      if (generation == _sharingGeneration) {
        sharingUpdating.value = false;
      }
    }
  }

  Future<bool> disableSharing() async {
    final groupId = selectedChildGroupId.value;
    final generation = ++_sharingGeneration;

    sharingUpdating.value = true;
    sharingEnabled.value = false;
    sharingId.value = null;
    _sharingParentId = null;

    errorMessage.value = '';

    bool localCleanupSucceeded = true;

    try {
      await clearLocalSession();
    } catch (_) {
      localCleanupSucceeded = false;
    }

    try {
      if (groupId == null || !isConnected) {
        errorMessage.value =
        'Sharing disabled locally. Backend stop not confirmed.';

        return false;
      }

      final response = await repository.stopSharing(
        groupId: groupId,
      );

      if (generation != _sharingGeneration) {
        return false;
      }

      final stopped =
          response['stopped'] == true && response['enabled'] == false;

      if (stopped) {
        availabilityRevision.value++;
      }

      return stopped && localCleanupSucceeded;
    } catch (_) {
      if (generation == _sharingGeneration) {
        errorMessage.value = 'Unable to confirm backend sharing stopped';
      }

      return false;
    } finally {
      if (generation == _sharingGeneration) {
        sharingUpdating.value = false;
      }
    }
  }

  void _onSharingChanged(dynamic data) {
    if (_shuttingDown || data is! Map) return;

    final groupId = data['groupId'];
    final childId = data['childId'];
    final parentId = data['parentId'];
    final eventSharingId = data['sharingId'];
    final enabled = data['enabled'];

    if (groupId is! int ||
        groupId <= 0 ||
        childId is! int ||
        childId <= 0 ||
        parentId is! int ||
        (_authenticatedUserId != null && parentId != _authenticatedUserId) ||
        eventSharingId is! String ||
        eventSharingId.trim().isEmpty ||
        enabled is! bool) {
      return;
    }

    availabilityRevision.value++;
  }

  Future<bool> requestSession({
    required int groupId,
    required int childId,
    String? sharingId,
  }) async {
    final userId = _authenticatedUserId;

    if (_shuttingDown ||
        userId == childId ||
        hasActiveOrPendingSession ||
        sharingEnabled.value ||
        _cleanupFuture != null ||
        groupId <= 0 ||
        childId <= 0) {
      return false;
    }

    _requestInProgress = true;
    _signals.clear();

    final generation = ++_sessionGeneration;

    errorMessage.value = '';
    terminationReason.value = null;

    sessionState.value = SurroundingAudioState.requesting;

    try {
      await initialize();

      if (_shuttingDown || generation != _sessionGeneration || !isConnected) {
        return false;
      }

      final connectionGeneration = _connectionGeneration;

      final response = await repository.requestSession(
        groupId: groupId,
        childId: childId,
        sharingId: sharingId,
      );

      final session = _parseSession(response);

      if (session == null ||
          (userId != null && session.parentId != userId) ||
          session.childId != childId ||
          session.groupId != groupId ||
          (session.sharingId != null &&
              sharingId != null &&
              session.sharingId != sharingId)) {
        throw StateError(
          'Invalid session identity',
        );
      }

      if (_shuttingDown ||
          generation != _sessionGeneration ||
          connectionGeneration != _connectionGeneration ||
          !isConnected) {
        if (isConnected) {
          unawaited(_stopBackendSession(session.sessionId));
        }

        return false;
      }

      _authenticatedUserId = session.parentId;

      pendingSessionId.value = session.sessionId;

      pendingSession.value = session;

      sessionState.value = SurroundingAudioState.waitingForApproval;

      _startApprovalTimer(session.sessionId);

      _drainSignals();

      return true;
    } catch (_) {
      if (generation == _sessionGeneration) {
        _clearPendingSession();

        sessionState.value = SurroundingAudioState.error;

        errorMessage.value = 'Unable to request audio session';
      }

      return false;
    } finally {
      _requestInProgress = false;
    }
  }

  void _onSessionRequested(dynamic data) {
    if (_shuttingDown ||
        resourceCoordinator.isCallReserved ||
        !isConnected ||
        _cleanupFuture != null ||
        hasActiveOrPendingSession ||
        !hasValidChildGroup) {
      return;
    }

    final session = _parseSession(data);

    if (session == null ||
        session.childId != _authenticatedUserId ||
        session.groupId != selectedChildGroupId.value ||
        (!session.isPending && !session.isAccepted)) {
      return;
    }

    if (session.isAccepted &&
        (!sharingEnabled.value ||
            session.sharingId == null ||
            session.sharingId != sharingId.value ||
            session.parentId != _sharingParentId)) {
      return;
    }

    if (!permissionService.isAppVisible) {
      return;
    }

    _sessionGeneration++;
    _signals.clear();

    pendingSessionId.value = session.sessionId;

    terminationReason.value = null;
    errorMessage.value = '';

    sessionState.value = SurroundingAudioState.waitingForApproval;

    pendingSession.value = session;

    _startApprovalTimer(session.sessionId);

    unawaited(_requestSessionApproval(session.sessionId));
  }

  bool _isPendingSessionValid(
      SurroundingAudioSession session,
      int generation,
      ) {
    final pending = pendingSession.value;

    return !_shuttingDown &&
        !resourceCoordinator.isCallReserved &&
        generation == _sessionGeneration &&
        isConnected &&
        pending != null &&
        pendingSessionId.value == session.sessionId &&
        _matchesSession(pending, session) &&
        pending.childId == _authenticatedUserId &&
        pending.groupId == selectedChildGroupId.value &&
        hasValidChildGroup &&
        !pending.isApprovalExpired &&
        permissionService.isAppVisible;
  }

  Future<bool> _ensureCapturePermissions() async {
    final microphone = await Permission.microphone.request();

    if (!microphone.isGranted) return false;

    final notification = await Permission.notification.request();

    for (var attempt = 0;
    attempt < 20 && !permissionService.isAppVisible;
    attempt++) {
      await Future<void>.delayed(
        const Duration(milliseconds: 100),
      );
    }

    return notification.isGranted &&
        await SurroundingAudioForegroundService.areNotificationsReady();
  }

  Future<void> _requestSessionApproval(String sessionId) async {
    final session = pendingSession.value;
    final generation = _sessionGeneration;

    if (session == null ||
        session.sessionId != sessionId ||
        consentProcessing.value ||
        !_isPendingSessionValid(
          session,
          generation,
        )) {
      return;
    }

    consentProcessing.value = true;

    var streamGeneration = generation;

    try {
      final approvedAt = DateTime.now();

      final permitted = await _ensureCapturePermissions();

      if (!_isPendingSessionValid(
        session,
        generation,
      )) {
        return;
      }

      if (!permitted) {
        await declinePendingSession(
          sessionId: session.sessionId,
        );

        errorMessage.value =
        'Microphone and notification permission are required';

        return;
      }

      var acceptedSession = pendingSession.value!;

      if (acceptedSession.isPending) {
        final response = await repository.acceptSession(
          sessionId: session.sessionId,
          locallyApproved: true,
        );

        final accepted = _parseSession(response);

        if (accepted == null ||
            !accepted.isAccepted ||
            !_matchesSession(session, accepted)) {
          throw StateError(
            'Invalid accepted session',
          );
        }

        if (!_isPendingSessionValid(
          session,
          generation,
        )) {
          return;
        }

        acceptedSession = acceptedSession.copyWith(
          backendStatus: 'ACCEPTED',
          acceptedAt: DateTime.now(),
        );
      }

      if (!_isPendingSessionValid(
        session,
        generation,
      )) {
        return;
      }

      final approvedSession = acceptedSession.copyWith(
        acceptedAt: acceptedSession.acceptedAt ?? DateTime.now(),
        locallyApproved: true,
        locallyApprovedAt: approvedAt,
      );

      currentSession.value = approvedSession;

      _clearPendingSession();

      sessionState.value = SurroundingAudioState.connecting;

      _startSessionTimeout(approvedSession);

      streamGeneration = _sessionGeneration;

      await _startStreaming(
        approvedSession,
        streamGeneration,
      );

      return;
    } catch (error) {
      log(
        '[SURROUNDING AUDIO] Approval failed',
        error: error,
      );

      if (streamGeneration == _sessionGeneration) {
        await _failSession(
          'Unable to start audio session',
        );
      }

      return;
    } finally {
      consentProcessing.value = false;
    }
  }

  Future<void> _startStreaming(
      SurroundingAudioSession session,
      int generation,
      ) async {
    final sessionId = session.sessionId;

    bool stale() =>
        generation != _sessionGeneration ||
            resourceCoordinator.isCallReserved;

    if (stale() || !session.locallyApproved) return;

    _captureSessionId = sessionId;

    final status = await resourceCoordinator.acquire(
      owner: ForegroundResourceOwner.surroundingAudio,
      sessionId: sessionId,
    );

    if (status != SurroundingAudioResourceStatus.available) {
      throw StateError(
        resourceCoordinator.getMessage(status),
      );
    }

    if (stale()) {
      await _releaseCapture(sessionId);
      return;
    }

    final canStart = await resourceCoordinator.canStartService(
      owner: ForegroundResourceOwner.surroundingAudio,
      sessionId: sessionId,
    );

    if (!canStart ||
        stale() ||
        !await SurroundingAudioForegroundService.startService(
          sessionId: sessionId,
        )) {
      await _releaseCapture(sessionId);

      if (stale()) return;

      throw StateError(
        'Unable to start microphone service',
      );
    }

    if (stale()) {
      await _releaseCapture(sessionId);
      return;
    }

    final ready = await Permission.microphone.isGranted &&
        await SurroundingAudioForegroundService.areNotificationsReady() &&
        await SurroundingAudioForegroundService.isSessionRunning(
          sessionId: sessionId,
        ) &&
        !await resourceCoordinator.hasConflictingService(
          sessionId: sessionId,
        );

    if (stale()) return;

    if (!ready) {
      throw StateError(
        'Microphone service is not ready',
      );
    }

    _peerSessionId = null;
    _descriptionSent = false;

    await webRtcService.initializeSender(
      sessionId: sessionId,
      configuration: iceConfiguration,
      onLocalTrack: (_) async =>
      !stale() &&
          await SurroundingAudioForegroundService.isSessionRunning(
            sessionId: sessionId,
          ),
      onIceCandidate: (candidate) =>
          _onLocalCandidate(sessionId, generation, candidate),
      onConnectionState: (state) => _onPeerState(generation, state),
    );

    if (stale()) return;

    if (!await SurroundingAudioForegroundService.markActive(
      sessionId: sessionId,
    )) {
      throw StateError(
        'Unable to show the active notification',
      );
    }

    if (stale()) return;

    _peerSessionId = sessionId;

    _armConnectionTimer(
      const Duration(seconds: 30),
      generation,
    );

    final offer = await webRtcService.createOffer(
      sessionId: sessionId,
    );

    if (stale()) return;

    await repository.sendOffer(
      sessionId: sessionId,
      sdp: offer.sdp!,
      locallyApproved: session.locallyApproved,
    );

    if (stale()) return;

    _flushLocalCandidates(sessionId);
    _drainSignals();
  }

  Future<void> _releaseCapture(String sessionId) {
    final operation = _releaseChain.then(
          (_) => _releaseCaptureInternal(sessionId),
    );

    _releaseChain = operation.catchError((Object _) {});

    return operation;
  }

  Future<void> _releaseCaptureInternal(String sessionId) async {
    final stopped = await SurroundingAudioForegroundService.stopService(
      sessionId: sessionId,
    );

    if (!stopped) {
      throw StateError(
        'Unable to stop microphone service',
      );
    }

    if (resourceCoordinator.isOwnedBy(
      ForegroundResourceOwner.surroundingAudio,
      sessionId: sessionId,
    )) {
      final released = await resourceCoordinator.release(
        owner: ForegroundResourceOwner.surroundingAudio,
        sessionId: sessionId,
      );

      if (!released) {
        throw StateError('Unable to release audio resource');
      }
    }

    if (_captureSessionId == sessionId) {
      _captureSessionId = null;
    }
  }

  void _onSignal(String type, dynamic data) {
    if (_shuttingDown || data is! Map) return;

    final sessionId = data['sessionId'];
    final senderId = data['senderId'];
    final signal = data['signal'];

    if (sessionId is! String ||
        senderId is! int ||
        signal is! Map ||
        _signals.length >= 300) {
      return;
    }

    final knownSessionId =
        currentSession.value?.sessionId ?? pendingSessionId.value;

    if (!_requestInProgress && sessionId != knownSessionId) {
      return;
    }

    _signals.add((
    type: type,
    sessionId: sessionId,
    senderId: senderId,
    signal: Map<String, dynamic>.from(signal),
    ));

    _drainSignals();
  }

  void _drainSignals() {
    final generation = _sessionGeneration;

    _signalChain = _signalChain
        .then((_) => _processSignals(generation))
        .catchError((Object error) {
      log(
        '[SURROUNDING AUDIO] Signaling failed',
        error: error,
      );

      if (generation == _sessionGeneration) {
        unawaited(
          _failSession(
            'Unable to establish audio connection',
          ),
        );
      }
    });
  }

  Future<void> _processSignals(int generation) async {
    if (generation != _sessionGeneration) return;

    await _promoteParentSession(generation);

    if (generation != _sessionGeneration) return;

    final session = currentSession.value;

    if (session == null || _peerSessionId != session.sessionId) {
      return;
    }

    final peerId = session.childId == _authenticatedUserId
        ? session.parentId
        : session.childId;

    while (generation == _sessionGeneration) {
      final index = _signals.indexWhere(
            (item) =>
        item.sessionId == session.sessionId && item.senderId == peerId,
      );

      if (index < 0) return;

      final item = _signals.removeAt(index);
      final sdp = item.signal['sdp'];

      if (item.type == _offerEvent) {
        if (webRtcService.isSender ||
            webRtcService.hasRemoteDescription ||
            sdp is! String) {
          continue;
        }

        await webRtcService.setRemoteOffer(
          sessionId: session.sessionId,
          sdp: sdp,
        );

        final answer = await webRtcService.createAnswer(
          sessionId: session.sessionId,
        );

        if (generation != _sessionGeneration) return;

        await repository.sendAnswer(
          sessionId: session.sessionId,
          sdp: answer.sdp!,
        );

        if (generation != _sessionGeneration) return;

        _flushLocalCandidates(session.sessionId);
      } else if (item.type == _answerEvent) {
        if (!webRtcService.isSender ||
            webRtcService.hasRemoteDescription ||
            sdp is! String) {
          continue;
        }

        await webRtcService.setRemoteAnswer(
          sessionId: session.sessionId,
          sdp: sdp,
        );
      } else {
        final candidate = item.signal['candidate'];
        final sdpMid = item.signal['sdpMid'];
        final lineIndex = item.signal['sdpMLineIndex'];

        if (candidate is! String) continue;

        try {
          await webRtcService.addRemoteIceCandidate(
            sessionId: session.sessionId,
            candidate: candidate,
            sdpMid: sdpMid is String ? sdpMid : null,
            sdpMLineIndex: lineIndex is int ? lineIndex : null,
          );
        } catch (error) {
          log(
            '[SURROUNDING AUDIO] ICE candidate rejected',
            error: error,
          );
        }
      }
    }
  }

  Future<void> _promoteParentSession(int generation) async {
    final pending = pendingSession.value;

    if (pending == null ||
        currentSession.value != null ||
        pending.parentId != _authenticatedUserId) {
      return;
    }

    final hasOffer = _signals.any(
          (item) =>
      item.type == _offerEvent &&
          item.sessionId == pending.sessionId &&
          item.senderId == pending.childId,
    );

    if (!hasOffer) return;

    final session = pending.copyWith(
      backendStatus: 'ACCEPTED',
      acceptedAt: pending.acceptedAt ?? DateTime.now(),
    );

    currentSession.value = session;

    _clearPendingSession();

    sessionState.value = SurroundingAudioState.connecting;

    _startSessionTimeout(session);

    _armConnectionTimer(
      const Duration(seconds: 30),
      generation,
    );

    _descriptionSent = false;

    await webRtcService.initializeReceiver(
      sessionId: session.sessionId,
      configuration: iceConfiguration,
      onIceCandidate: (candidate) => _onLocalCandidate(
        session.sessionId,
        generation,
        candidate,
      ),
      onConnectionState: (state) => _onPeerState(generation, state),
    );

    if (generation != _sessionGeneration) return;

    await webRtcService.setVolume(parentVolume.value);

    _peerSessionId = session.sessionId;
  }

  void _onLocalCandidate(
      String sessionId,
      int generation,
      RTCIceCandidate candidate,
      ) {
    if (generation != _sessionGeneration) return;

    if (!_descriptionSent) {
      _localCandidates.add(candidate);
      return;
    }

    unawaited(_sendCandidate(sessionId, candidate));
  }

  void _flushLocalCandidates(String sessionId) {
    _descriptionSent = true;

    for (final candidate in _localCandidates) {
      unawaited(_sendCandidate(sessionId, candidate));
    }

    _localCandidates.clear();
  }

  Future<void> _sendCandidate(
      String sessionId,
      RTCIceCandidate candidate,
      ) async {
    try {
      await repository.sendIceCandidate(
        sessionId: sessionId,
        candidate: candidate.candidate!,
        sdpMid: candidate.sdpMid,
        sdpMLineIndex: candidate.sdpMLineIndex,
      );
    } catch (error) {
      log(
        '[SURROUNDING AUDIO] ICE candidate not sent',
        error: error,
      );
    }
  }

  void _armConnectionTimer(
      Duration duration,
      int generation,
      ) {
    _connectionTimer?.cancel();

    _connectionTimer = Timer(duration, () {
      if (generation == _sessionGeneration) {
        unawaited(
          _failSession('Audio connection failed'),
        );
      }
    });
  }

  void _onPeerState(
      int generation,
      RTCPeerConnectionState state,
      ) {
    if (generation != _sessionGeneration) return;

    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _connectionTimer?.cancel();
        _connectionTimer = null;

        errorMessage.value = '';
        sessionState.value = SurroundingAudioState.listening;

        _startTickTimer(generation);

        if (!webRtcService.isSender) {
          unawaited(
            Helper.setSpeakerphoneOn(true).catchError((_) {}),
          );
        }
        break;

      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        _armConnectionTimer(
          const Duration(seconds: 10),
          generation,
        );
        break;

      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
      case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
        unawaited(
          _failSession('Audio connection failed'),
        );
        break;

      default:
        break;
    }
  }

  void _startTickTimer(int generation) {
    if (_tickTimer != null) return;

    _tickTimer = Timer.periodic(
      const Duration(seconds: 1),
          (_) {
        if (generation != _sessionGeneration) return;

        elapsedSeconds.value++;

        if (webRtcService.isSender && elapsedSeconds.value % 3 == 0) {
          unawaited(_verifyCapture(generation));
        }
      },
    );
  }

  Future<void> _verifyCapture(int generation) async {
    final sessionId = _captureSessionId;

    if (sessionId == null) return;

    final valid = await Permission.microphone.isGranted &&
        await SurroundingAudioForegroundService.areNotificationsReady() &&
        await SurroundingAudioForegroundService.isSessionRunning(
          sessionId: sessionId,
        ) &&
        !await resourceCoordinator.hasConflictingService(
          sessionId: sessionId,
        );

    if (!valid && generation == _sessionGeneration) {
      await _failSession('Microphone sharing stopped');
    }
  }

  Future<void> _failSession(String message) async {
    await stopCurrentSession();

    if (_shuttingDown ||
        currentSession.value != null ||
        pendingSessionId.value != null) {
      return;
    }

    sessionState.value = SurroundingAudioState.error;

    errorMessage.value = message;
  }

  Future<bool> declinePendingSession({
    required String sessionId,
  }) async {
    final session = pendingSession.value;

    if (session == null ||
        session.sessionId != sessionId ||
        session.childId != _authenticatedUserId) {
      return false;
    }

    final connectionGeneration = _connectionGeneration;

    await clearLocalSession();

    if (_shuttingDown ||
        !isConnected ||
        connectionGeneration != _connectionGeneration) {
      return false;
    }

    try {
      if (session.isAccepted) {
        await repository.stopSession(
          sessionId: sessionId,
        );
      } else {
        await repository.rejectSession(
          sessionId: sessionId,
        );
      }

      if (!hasActiveOrPendingSession) {
        terminationReason.value = 'child_rejected';

        sessionState.value = SurroundingAudioState.rejected;
      }

      return true;
    } catch (_) {
      errorMessage.value =
      'Request declined locally. Backend confirmation unavailable.';

      return false;
    }
  }

  void _onSessionAccepted(dynamic data) {
    if (_shuttingDown) return;

    final incoming = _parseSession(data);
    final pending = pendingSession.value;

    if (incoming == null ||
        pending == null ||
        !incoming.isAccepted ||
        pending.parentId != _authenticatedUserId ||
        !_matchesSession(pending, incoming)) {
      return;
    }

    pendingSession.value = pending.copyWith(
      backendStatus: 'ACCEPTED',
      acceptedAt: pending.acceptedAt ?? DateTime.now(),
    );

    sessionState.value = SurroundingAudioState.waitingForApproval;

    _drainSignals();
  }

  void _onSessionHandled(dynamic data) {
    if (_shuttingDown || consentProcessing.value) return;

    final incoming = _parseSession(data);
    final pending = pendingSession.value;

    if (incoming == null ||
        pending == null ||
        !incoming.isAccepted ||
        pending.childId != _authenticatedUserId ||
        !_matchesSession(pending, incoming)) {
      return;
    }

    _sessionGeneration++;

    _clearPendingSession();

    if (currentSession.value == null) {
      sessionState.value = SurroundingAudioState.idle;
    }
  }

  void _onSessionEnded(dynamic data) {
    if (_shuttingDown || data is! Map) {
      return;
    }

    final incoming = _parseSession(data);

    final session = currentSession.value ?? pendingSession.value;

    if (incoming == null ||
        session == null ||
        !incoming.isEnded ||
        !_matchesSession(session, incoming)) {
      return;
    }

    final reason = data['reason'] is String ? data['reason'] as String : null;

    unawaited(
      _handleSessionEnded(reason),
    );
  }

  Future<void> _handleSessionEnded(
      String? reason,
      ) async {
    final connectionGeneration = _connectionGeneration;

    try {
      await clearLocalSession();

      if (_shuttingDown ||
          connectionGeneration != _connectionGeneration ||
          hasActiveOrPendingSession) {
        return;
      }

      terminationReason.value = reason;

      sessionState.value = reason == 'child_rejected'
          ? SurroundingAudioState.rejected
          : SurroundingAudioState.ended;

      errorMessage.value = _getTerminationMessage(reason);
    } catch (_) {
      errorMessage.value = 'Audio session cleanup failed';
    }
  }

  void _startApprovalTimer(String sessionId) {
    _approvalTimer?.cancel();

    _approvalTimer = Timer(
      const Duration(seconds: 60),
          () {
        if (_shuttingDown || pendingSessionId.value != sessionId) {
          return;
        }

        unawaited(
          _expireApproval(sessionId),
        );
      },
    );
  }

  Future<void> _expireApproval(
      String sessionId,
      ) async {
    final session = pendingSession.value;

    if (session == null || session.sessionId != sessionId) {
      return;
    }

    if (session.childId == _authenticatedUserId && session.isPending) {
      await clearLocalSession();
    } else {
      await stopCurrentSession();
    }

    if (!_shuttingDown && !hasActiveOrPendingSession) {
      terminationReason.value = 'request_timeout';

      sessionState.value = SurroundingAudioState.ended;

      errorMessage.value = 'Audio request expired';
    }
  }

  void _clearPendingSession() {
    _approvalTimer?.cancel();
    _approvalTimer = null;

    final sessionId = pendingSessionId.value;

    if (sessionId != null) {
      permissionService.dismissSessionConsent(
        sessionId: sessionId,
      );
    }

    pendingSession.value = null;
    pendingSessionId.value = null;
  }

  void _startSessionTimeout(
      SurroundingAudioSession session,
      ) {
    _sessionTimer?.cancel();

    final acceptedAt = session.acceptedAt;

    if (acceptedAt == null) {
      unawaited(stopCurrentSession());
      return;
    }

    final remaining =
        const Duration(minutes: 30) - DateTime.now().difference(acceptedAt);

    if (remaining <= Duration.zero) {
      unawaited(stopCurrentSession());
      return;
    }

    _sessionTimer = Timer(
      remaining,
          () {
        if (currentSession.value?.sessionId == session.sessionId) {
          unawaited(_expireSession());
        }
      },
    );
  }

  Future<void> _expireSession() async {
    await stopCurrentSession();

    if (_shuttingDown || hasActiveOrPendingSession) return;

    terminationReason.value = 'session_timeout';

    sessionState.value = SurroundingAudioState.ended;

    errorMessage.value = _getTerminationMessage('session_timeout');
  }

  Future<bool> _handleNativeStopRequest(
      String sessionId,
      ) async {
    final session = currentSession.value;

    if (session != null && session.sessionId != sessionId) {
      return false;
    }

    if (session == null &&
        _captureSessionId == null &&
        _cleanupFuture == null &&
        webRtcService.isCleanupComplete) {
      return true;
    }

    try {
      await clearLocalSession();
    } catch (_) {
      return false;
    }

    if (session != null) {
      terminationReason.value = 'user_stopped';

      sessionState.value = SurroundingAudioState.ended;

      if (isConnected) {
        unawaited(_stopBackendSession(sessionId));
      }
    }

    return webRtcService.isCleanupComplete;
  }

  Future<bool> _stopBackendSession(String sessionId) async {
    try {
      await repository.stopSession(
        sessionId: sessionId,
      );

      return true;
    } catch (_) {
      errorMessage.value = 'Unable to confirm backend session stopped';

      return false;
    }
  }

  Future<bool> stopForIncomingCall() async {
    try {
      final pending = pendingSession.value;

      if (pending != null &&
          pending.childId == _authenticatedUserId &&
          currentSession.value == null) {
        await declinePendingSession(
          sessionId: pending.sessionId,
        );
      } else if (hasActiveOrPendingSession ||
          _captureSessionId != null) {
        await stopCurrentSession();
      }

      return webRtcService.isCleanupComplete &&
          _captureSessionId == null &&
          currentSession.value == null &&
          pendingSessionId.value == null &&
          _cleanupFuture == null &&
          !consentProcessing.value &&
          !resourceCoordinator.isOwnedBy(
            ForegroundResourceOwner.surroundingAudio,
          ) &&
          !await SurroundingAudioForegroundService.ownsRunningService();
    } catch (error) {
      log(
        '[SURROUNDING AUDIO] Call priority cleanup failed',
        error: error,
      );
      return false;
    }
  }



  Future<bool> stopCurrentSession() async {
    final sessionId = currentSession.value?.sessionId ?? pendingSessionId.value;

    final connectionGeneration = _connectionGeneration;

    try {
      await clearLocalSession();
    } catch (_) {
      errorMessage.value = 'Unable to complete local audio cleanup';

      return false;
    }

    if (sessionId == null) return true;

    if (_shuttingDown ||
        !isConnected ||
        connectionGeneration != _connectionGeneration) {
      errorMessage.value =
      'Session stopped locally. Backend stop not confirmed.';

      return false;
    }

    return await _stopBackendSession(sessionId);
  }

  String _getTerminationMessage(
      String? reason,
      ) {
    switch (reason) {
      case 'child_rejected':
        return 'Request rejected by child';

      case 'user_stopped':
        return '';

      case 'child_stopped_sharing':
        return 'Child stopped audio sharing';

      case 'child_disconnected':
        return 'Child device disconnected';

      case 'disconnected':
        return 'Audio connection lost';

      case 'request_timeout':
        return 'Audio request expired';

      case 'session_timeout':
        return 'Audio session expired';

      case 'authorization_or_connection_lost':
        return 'Authorization or connection lost';

      case 'sharing_unavailable':
        return 'Audio sharing is unavailable';

      default:
        return '';
    }
  }

  Future<void> setParentVolume(
      double value,
      ) async {
    final volume = value.clamp(0.0, 1.0).toDouble();

    parentVolume.value = volume;

    await webRtcService.setVolume(volume);
  }

  void _stopSessionTimer() {
    _sessionTimer?.cancel();
    _sessionTimer = null;

    _connectionTimer?.cancel();
    _connectionTimer = null;

    _tickTimer?.cancel();
    _tickTimer = null;

    elapsedSeconds.value = 0;
  }

  Future<void> clearLocalSession() {
    final pending = _cleanupFuture;

    if (pending != null) return pending;

    _sessionGeneration++;

    late final Future<void> operation;

    operation = _clearLocalSessionInternal().whenComplete(
          () {
        if (identical(
          _cleanupFuture,
          operation,
        )) {
          _cleanupFuture = null;
        }
      },
    );

    _cleanupFuture = operation;

    return operation;
  }

  Future<void> _clearLocalSessionInternal() async {
    sessionState.value = SurroundingAudioState.stopping;

    permissionService.dismissAllConsentDialogs();

    _stopSessionTimer();
    _clearPendingSession();

    _signals.clear();
    _localCandidates.clear();
    _peerSessionId = null;
    _descriptionSent = false;

    final captureSessionId = _captureSessionId;

    try {
      await webRtcService.close();

      if (!webRtcService.isCleanupComplete) {
        throw StateError(
          'Audio cleanup could not be confirmed',
        );
      }

      if (captureSessionId != null) {
        await _releaseCapture(captureSessionId);
      }

      currentSession.value = null;
      elapsedSeconds.value = 0;

      sessionState.value = isConnected
          ? SurroundingAudioState.idle
          : SurroundingAudioState.disconnected;
    } catch (error) {
      errorMessage.value = 'Unable to complete audio cleanup';

      sessionState.value = SurroundingAudioState.error;

      log(
        '[SURROUNDING AUDIO] Local cleanup failed',
        error: error,
      );

      rethrow;
    }
  }

  Future<void> shutdown() {
    final pending = _shutdownFuture;

    if (pending != null) return pending;

    late final Future<void> operation;

    operation = _shutdownInternal().whenComplete(
          () {
        _shuttingDown = false;
        _shutdownFuture = null;
      },
    );

    _shutdownFuture = operation;

    return operation;
  }

  Future<void> _shutdownInternal() async {
    _shuttingDown = true;

    _connectionGeneration++;
    _sharingGeneration++;
    _sessionGeneration++;

    sharingUpdating.value = false;

    permissionService.dismissAllConsentDialogs();

    try {
      await _initializing;
    } catch (_) {}

    _removeSocketListeners();

    try {
      await clearLocalSession();
    } finally {
      SurroundingAudioForegroundService.unregisterStopHandler();

      repository.dispose();
      permissionService.dispose();

      _stopSessionTimer();
      _clearPendingSession();

      currentSession.value = null;

      isInitialized.value = false;
      socketConnected.value = false;

      sharingEnabled.value = false;
      sharingId.value = null;

      consentProcessing.value = false;

      _sharingParentId = null;
      _authenticatedUserId = null;

      _resetChildGroupContext();

      errorMessage.value = '';
      parentVolume.value = 0.75;

      availabilityRevision.value = 0;
      terminationReason.value = null;

      sessionState.value = SurroundingAudioState.idle;

      log('[SURROUNDING AUDIO] Manager shutdown');
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);

    unawaited(shutdown());

    super.onClose();
  }
}