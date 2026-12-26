import 'dart:developer';
import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

import 'surrounding_audio_resource_coordinator.dart';

@pragma('vm:entry-point')
void safeKidCameraTaskCallback() {
  FlutterForegroundTask.setTaskHandler(
    _SafeKidCameraTaskHandler(),
  );
}

class _SafeKidCameraTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(
      DateTime timestamp,
      TaskStarter starter,
      ) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(
      DateTime timestamp,
      bool isTimeout,
      ) async {}
}

class SafeKidCameraForegroundService {
  static const String _channelId =
      'safe_kid_camera_active_v1';

  static final SurroundingAudioResourceCoordinator
  _coordinator =
      SurroundingAudioResourceCoordinator.instance;

  static const ForegroundResourceOwner _owner =
      ForegroundResourceOwner.safeKidCamera;

  static String? _sessionId;

  static bool _starting = false;
  static bool _stopping = false;

  static bool get isSupported => Platform.isAndroid;

  static bool get _hasOwnership {
    final sessionId = _sessionId;

    return sessionId != null &&
        _coordinator.canManageService(
          owner: _owner,
          sessionId: sessionId,
        );
  }

  static void init() {
    if (!Platform.isAndroid) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: _channelId,
        channelName: 'Safe Kid Camera',
        channelDescription:
        'Active camera sharing notifications',
        channelImportance:
        NotificationChannelImportance.HIGH,
        priority: NotificationPriority.HIGH,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions:
      const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );
  }

  static Future<bool> ensurePermissions() async {
    if (!Platform.isAndroid) return false;

    final notifPermission =
    await FlutterForegroundTask
        .checkNotificationPermission();

    if (notifPermission != NotificationPermission.granted) {
      final result =
      await FlutterForegroundTask
          .requestNotificationPermission();

      if (result != NotificationPermission.granted) {
        return false;
      }
    }

    return true;
  }

  static Future<bool> isRunning() async {
    if (!Platform.isAndroid || !_hasOwnership) {
      return false;
    }

    final running =
    await FlutterForegroundTask.isRunningService;

    return running && _hasOwnership;
  }

  static Future<void> start({
    required String title,
    required String text,
  }) async {
    if (!Platform.isAndroid) return;

    if (_starting || _stopping) {
      throw StateError(
        'Camera foreground service operation in progress',
      );
    }

    _starting = true;

    try {
      if (_coordinator.isOccupiedByOther(_owner)) {
        throw StateError(
          'Another media service is currently active',
        );
      }

      final running =
      await FlutterForegroundTask.isRunningService;

      if (running) {
        if (!_hasOwnership) {
          throw StateError(
            'Another foreground service is currently active',
          );
        }

        final result =
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: text,
        );

        if (result is! ServiceRequestSuccess) {
          throw StateError(
            'Unable to update camera notification',
          );
        }

        return;
      }

      if (_sessionId != null && _hasOwnership) {
        final released = await _coordinator.release(
          owner: _owner,
          sessionId: _sessionId!,
        );

        if (!released) {
          throw StateError(
            'Unable to release previous camera service',
          );
        }

        _sessionId = null;
      }

      final sessionId =
          'safe_kid_camera_${DateTime.now().microsecondsSinceEpoch}';

      final status = await _coordinator.acquire(
        owner: _owner,
        sessionId: sessionId,
      );

      if (status != SurroundingAudioResourceStatus.available) {
        throw StateError(
          _coordinator.getMessage(status),
        );
      }

      _sessionId = sessionId;

      final canStart =
      await _coordinator.canStartService(
        owner: _owner,
        sessionId: sessionId,
      );

      if (!canStart || !_hasOwnership) {
        throw StateError(
          'Camera foreground service is unavailable',
        );
      }

      init();

      final result =
      await FlutterForegroundTask.startService(
        serviceId: 71001,
        notificationTitle: title,
        notificationText: text,
        callback: safeKidCameraTaskCallback,
        serviceTypes: const [
          ForegroundServiceTypes.camera,
        ],
      );

      if (result is! ServiceRequestSuccess) {
        throw StateError(
          'Unable to start camera foreground service',
        );
      }
    } catch (error) {
      final sessionId = _sessionId;

      if (sessionId != null && _hasOwnership) {
        try {
          final running =
          await FlutterForegroundTask.isRunningService;

          if (!running) {
            final released =
            await _coordinator.release(
              owner: _owner,
              sessionId: sessionId,
            );

            if (released) {
              _sessionId = null;
            }
          }
        } catch (cleanupError) {
          log(
            '[SafeKidCameraForegroundService] cleanup failed: $cleanupError',
          );
        }
      }

      log(
        '[SafeKidCameraForegroundService] start failed: $error',
      );

      rethrow;
    } finally {
      _starting = false;
    }
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;

    if (_starting || _stopping || !_hasOwnership) {
      return;
    }

    final sessionId = _sessionId;

    if (sessionId == null) return;

    _stopping = true;

    try {
      final running =
      await FlutterForegroundTask.isRunningService;

      if (running) {
        if (!_hasOwnership) return;

        final result =
        await FlutterForegroundTask.stopService();

        if (result is! ServiceRequestSuccess) {
          throw StateError(
            'Unable to stop camera foreground service',
          );
        }
      }

      final released =
      await _coordinator.release(
        owner: _owner,
        sessionId: sessionId,
      );

      if (released) {
        _sessionId = null;
      } else {
        log(
          '[SafeKidCameraForegroundService] resource release failed',
        );
      }
    } catch (error) {
      log(
        '[SafeKidCameraForegroundService] stop failed: $error',
      );
    } finally {
      _stopping = false;
    }
  }
}