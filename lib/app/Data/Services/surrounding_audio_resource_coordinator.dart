
import 'dart:io';

import 'package:fgtracker/app/Data/Services/surrounding_audio_foreground_task.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';

enum SurroundingAudioResourceStatus {
  available,
  appNotVisible,
  foregroundServiceBusy,
  notificationPermissionDenied,
  unsupportedPlatform,
  error,
}

enum ForegroundResourceOwner {
  safeKidCamera,
  surroundingAudio,
  calling,
  callScreenSharing,
  walkieTalkie,
  screenSharing,
}

class SurroundingAudioResourceCoordinator {
  SurroundingAudioResourceCoordinator._();

  String? _pendingCallId;

  bool get isCallReserved => _pendingCallId != null;

  bool reserveCall(String callId) {
    if (callId.trim().isEmpty) return false;

    if (_pendingCallId != null) {
      return _pendingCallId == callId;
    }

    _pendingCallId = callId;
    _generation++;

    return true;
  }

  void releaseCallReservation(String callId) {
    if (_pendingCallId != callId) return;

    _pendingCallId = null;
    _generation++;
  }

  static final SurroundingAudioResourceCoordinator instance =
  SurroundingAudioResourceCoordinator._();

  ForegroundResourceOwner? _currentOwner;

  String? _ownerSessionId;

  bool _operationInProgress = false;

  int _generation = 0;

  ForegroundResourceOwner? get currentOwner => _currentOwner;

  String? get ownerSessionId => _ownerSessionId;

  bool get isResourceOccupied =>
      _currentOwner != null ||
          _operationInProgress ||
          isCallReserved;

  bool get isOperationInProgress => _operationInProgress;

  bool get isAppVisible =>
      WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.resumed;

  bool get isSupported => Platform.isAndroid;

  bool isOccupiedByOther(ForegroundResourceOwner owner) {
    return _operationInProgress ||
        (isCallReserved &&
            owner != ForegroundResourceOwner.calling) ||
        (_currentOwner != null && _currentOwner != owner);
  }

  bool isOwnedBy(
      ForegroundResourceOwner owner, {
        String? sessionId,
      }) {
    if (_currentOwner != owner) {
      return false;
    }

    if (sessionId != null &&
        _ownerSessionId != sessionId) {
      return false;
    }

    return true;
  }

  bool canManageService({
    required ForegroundResourceOwner owner,
    required String sessionId,
  }) {
    return isSupported &&
        !_operationInProgress &&
        sessionId.trim().isNotEmpty &&
        isOwnedBy(
          owner,
          sessionId: sessionId,
        );
  }

  Future<bool> _isSharedServiceRunning() async {
    return await FlutterForegroundTask.isRunningService;
  }

  Future<bool> _isAnyServiceRunning() async {
    return await _isSharedServiceRunning();
  }

  Future<bool> _isOwnerServiceRunning(
      ForegroundResourceOwner owner,
      ) async {
    return await _isSharedServiceRunning();
  }

  Future<SurroundingAudioResourceStatus>
  checkAvailability() async {
    if (!isSupported) {
      return SurroundingAudioResourceStatus
          .unsupportedPlatform;
    }

    if (!isAppVisible) {
      return SurroundingAudioResourceStatus
          .appNotVisible;
    }

    if (isResourceOccupied) {
      return SurroundingAudioResourceStatus
          .foregroundServiceBusy;
    }

    try {
      final generation = _generation;

      final isRunning =
      await _isAnyServiceRunning();

      if (isRunning ||
          isResourceOccupied ||
          generation != _generation) {
        return SurroundingAudioResourceStatus
            .foregroundServiceBusy;
      }

      final permission =
      await FlutterForegroundTask
          .checkNotificationPermission();

      if (permission !=
          NotificationPermission.granted) {
        return SurroundingAudioResourceStatus
            .notificationPermissionDenied;
      }

      final serviceRunning =
      await _isAnyServiceRunning();

      if (!isAppVisible) {
        return SurroundingAudioResourceStatus
            .appNotVisible;
      }

      if (serviceRunning ||
          isResourceOccupied ||
          generation != _generation) {
        return SurroundingAudioResourceStatus
            .foregroundServiceBusy;
      }

      return SurroundingAudioResourceStatus.available;
    } catch (_) {
      return SurroundingAudioResourceStatus.error;
    }
  }

  Future<SurroundingAudioResourceStatus> acquire({
    required ForegroundResourceOwner owner,
    required String sessionId,
  }) async {
    if (!isSupported) {
      return SurroundingAudioResourceStatus
          .unsupportedPlatform;
    }

    if (!isAppVisible) {
      return SurroundingAudioResourceStatus
          .appNotVisible;
    }

    if (sessionId.trim().isEmpty) {
      return SurroundingAudioResourceStatus.error;
    }

    if (_operationInProgress ||
        _currentOwner != null ||
        (isCallReserved &&
            (owner != ForegroundResourceOwner.calling ||
                _pendingCallId != sessionId))) {
      return SurroundingAudioResourceStatus
          .foregroundServiceBusy;
    }

    _operationInProgress = true;

    final generation = ++_generation;

    try {
      final isRunning =
      await _isAnyServiceRunning();

      if (isRunning ||
          generation != _generation) {
        return SurroundingAudioResourceStatus
            .foregroundServiceBusy;
      }

      final permission =
      await FlutterForegroundTask
          .checkNotificationPermission();

      if (permission !=
          NotificationPermission.granted) {
        return SurroundingAudioResourceStatus
            .notificationPermissionDenied;
      }

      if (!isAppVisible) {
        return SurroundingAudioResourceStatus
            .appNotVisible;
      }

      final serviceRunning =
      await _isAnyServiceRunning();

      if (serviceRunning ||
          generation != _generation ||
          _currentOwner != null) {
        return SurroundingAudioResourceStatus
            .foregroundServiceBusy;
      }

      if (!isAppVisible) {
        return SurroundingAudioResourceStatus
            .appNotVisible;
      }

      _currentOwner = owner;
      _ownerSessionId = sessionId;

      return SurroundingAudioResourceStatus.available;
    } catch (_) {
      return SurroundingAudioResourceStatus.error;
    } finally {
      _operationInProgress = false;
    }
  }

  Future<bool> isOwnedServiceRunning({
    required ForegroundResourceOwner owner,
    required String sessionId,
  }) async {
    if (!isSupported ||
        !isOwnedBy(
          owner,
          sessionId: sessionId,
        )) {
      return false;
    }

    final generation = _generation;

    try {
      final running =
      owner == ForegroundResourceOwner.surroundingAudio
          ? await SurroundingAudioForegroundService
          .isSessionRunning(
        sessionId: sessionId,
      )
          : await _isOwnerServiceRunning(owner);

      return running &&
          generation == _generation &&
          isOwnedBy(
            owner,
            sessionId: sessionId,
          );
    } catch (_) {
      return false;
    }
  }

  Future<bool> release({
    required ForegroundResourceOwner owner,
    required String sessionId,
  }) async {
    if (_operationInProgress ||
        !isOwnedBy(
          owner,
          sessionId: sessionId,
        )) {
      return false;
    }

    _operationInProgress = true;

    final generation = _generation;

    try {
      final running =
      await _isOwnerServiceRunning(owner);

      if (running ||
          !isOwnedBy(
            owner,
            sessionId: sessionId,
          ) ||
          (owner != ForegroundResourceOwner.surroundingAudio &&
              generation != _generation)) {
        return false;
      }

      _currentOwner = null;
      _ownerSessionId = null;

      _generation++;

      return true;
    } catch (_) {
      return false;
    } finally {
      _operationInProgress = false;
    }
  }

  Future<bool> canStartService({
    required ForegroundResourceOwner owner,
    required String sessionId,
  }) async {
    if (!isSupported ||
        !isAppVisible ||
        _operationInProgress ||
        (isCallReserved &&
            (owner != ForegroundResourceOwner.calling ||
                _pendingCallId != sessionId)) ||
        !isOwnedBy(
          owner,
          sessionId: sessionId,
        )) {
      return false;
    }

    final generation = _generation;

    try {
      final running =
      await _isAnyServiceRunning();

      if (running) {
        return false;
      }

      final permission =
      await FlutterForegroundTask
          .checkNotificationPermission();

      if (permission !=
          NotificationPermission.granted) {
        return false;
      }

      final serviceRunning =
      await _isAnyServiceRunning();

      return !serviceRunning &&
          isAppVisible &&
          !_operationInProgress &&
          generation == _generation &&
          isOwnedBy(
            owner,
            sessionId: sessionId,
          );
    } catch (_) {
      return false;
    }
  }

  Future<bool> hasConflictingService({
    required String sessionId,
  }) async {
    if (!isSupported ||
        !isOwnedBy(
          ForegroundResourceOwner.surroundingAudio,
          sessionId: sessionId,
        )) {
      return true;
    }

    final generation = _generation;

    try {
      final running =
          await _isSharedServiceRunning() &&
              !await SurroundingAudioForegroundService
                  .isSessionRunning(
                sessionId: sessionId,
              );

      return running ||
          generation != _generation ||
          !isOwnedBy(
            ForegroundResourceOwner.surroundingAudio,
            sessionId: sessionId,
          );
    } catch (_) {
      return true;
    }
  }

  String getMessage(
      SurroundingAudioResourceStatus status,
      ) {
    switch (status) {
      case SurroundingAudioResourceStatus.available:
        return 'Available';

      case SurroundingAudioResourceStatus.appNotVisible:
        return 'Please open the app to approve the audio session';

      case SurroundingAudioResourceStatus.foregroundServiceBusy:
        return 'Another service is currently active';

      case SurroundingAudioResourceStatus.notificationPermissionDenied:
        return 'Notification permission is required';

      case SurroundingAudioResourceStatus.unsupportedPlatform:
        return 'Surrounding Audio is not supported on this platform';

      case SurroundingAudioResourceStatus.error:
        return 'Unable to check resource availability';
    }
  }
}
