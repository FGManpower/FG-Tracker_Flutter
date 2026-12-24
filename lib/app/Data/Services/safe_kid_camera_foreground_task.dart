import 'dart:developer';
import 'dart:io';

import 'package:flutter_foreground_task/flutter_foreground_task.dart';

@pragma('vm:entry-point')
void safeKidCameraTaskCallback() {
  FlutterForegroundTask.setTaskHandler(_SafeKidCameraTaskHandler());
}

class _SafeKidCameraTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {}

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {}
}
class SafeKidCameraForegroundService {
  static const String _channelId = 'safe_kid_camera_active_v1';
  static bool _initialized = false;

  static bool get isSupported => Platform.isAndroid;

  static void init() {
    if (!Platform.isAndroid || _initialized) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: _channelId,
        channelName: 'Safe Kid Camera',
        channelDescription: 'Active camera sharing notifications',
        channelImportance: NotificationChannelImportance.HIGH,
        priority: NotificationPriority.HIGH,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.nothing(),
        autoRunOnBoot: false,
        allowWakeLock: true,
        allowWifiLock: false,
      ),
    );

    _initialized = true;
  }

  static Future<bool> ensurePermissions() async {
    if (!Platform.isAndroid) return false;

    final notifPermission =
    await FlutterForegroundTask.checkNotificationPermission();
    if (notifPermission != NotificationPermission.granted) {
      final result = await FlutterForegroundTask.requestNotificationPermission();
      if (result != NotificationPermission.granted) return false;
    }

    return true;
  }

  static Future<bool> isRunning() async {
    if (!Platform.isAndroid) return false;
    return FlutterForegroundTask.isRunningService;
  }

  static Future<void> start({
    required String title,
    required String text,
  }) async {
    if (!Platform.isAndroid) return;

    init();

    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.updateService(
          notificationTitle: title,
          notificationText: text,
        );
        return;
      }

      await FlutterForegroundTask.startService(
        serviceId: 71001,
        notificationTitle: title,
        notificationText: text,
        callback: safeKidCameraTaskCallback,
        serviceTypes: const [ForegroundServiceTypes.camera],
      );
    } catch (error) {
      log('[SafeKidCameraForegroundService] start failed: $error');
      rethrow;
    }
  }

  static Future<void> stop() async {
    if (!Platform.isAndroid) return;

    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (error) {
      log('[SafeKidCameraForegroundService] stop failed: $error');
    }
  }
}