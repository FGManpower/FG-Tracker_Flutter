import 'dart:developer';
import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/l10n/l10n.dart';

@pragma('vm:entry-point')
void startScreenShareTaskHandler() {
  FlutterForegroundTask.setTaskHandler(ScreenShareTaskHandler());
}

class ScreenShareTaskHandler extends TaskHandler {
  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    log('[ScreenShareTaskHandler] Background Task Started');
  }

  @override
  void onRepeatEvent(DateTime timestamp) {}

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    log('[ScreenShareTaskHandler] Background Task Destroyed');
  }

  @override
  void onNotificationButtonPressed(String id) {
    log('[ScreenShareTaskHandler] Notification Button Pressed: $id');
    if (id == 'btn_stop_sharing') {
      if (Get.isRegistered<GroupCallingController>()) {
        final ctrl = Get.find<GroupCallingController>();
        if (ctrl.isScreenSharing.value) {
          ctrl.toggleScreenShare();
        }
      }
      FlutterForegroundTask.launchApp();
      _redirectToCallingScreen();
    } else if (id == 'btn_open_call') {
      FlutterForegroundTask.launchApp();
      _redirectToCallingScreen();
    }
  }

  @override
  void onNotificationPressed() {
    log('[ScreenShareTaskHandler] Notification Tapped');
    FlutterForegroundTask.launchApp();
    _redirectToCallingScreen();
  }

  void _redirectToCallingScreen() {
    if (Get.currentRoute != Routes.groupCallingScreen) {
      if (Get.isRegistered<GroupCallingController>()) {
        final ctrl = Get.find<GroupCallingController>();
        if (ctrl.isMinimized.value) {
          ctrl.isMinimized.value = false;
        }
        Get.toNamed(
          Routes.groupCallingScreen,
          arguments: ScreenShareForegroundService.lastCallArgs ??
              {
                'groupId': ctrl.groupId,
                'groupName': ctrl.groupName,
                'callId': ctrl.callId,
                'isVideo': ctrl.isVideo,
                'callType': 'ongoing',
              },
        );
      } else if (ScreenShareForegroundService.lastCallArgs != null) {
        Get.toNamed(
          Routes.groupCallingScreen,
          arguments: ScreenShareForegroundService.lastCallArgs,
        );
      }
    }
  }
}

class ScreenShareForegroundService {
  static Map<String, dynamic>? lastCallArgs;
  static void init() {
    if (GetPlatform.isAndroid) {
      FlutterForegroundTask.init(
        androidNotificationOptions: AndroidNotificationOptions(
          channelId: 'screen_share_channel_v2',
          channelName: appL10n.call_screenShareChannelName,
          channelDescription: appL10n.call_screenShareChannelDescription,
          channelImportance: NotificationChannelImportance.LOW,
          priority: NotificationPriority.LOW,
          enableVibration: false,
          playSound: false,
        ),
        iosNotificationOptions: const IOSNotificationOptions(
          showNotification: true,
          playSound: false,
        ),
        foregroundTaskOptions: ForegroundTaskOptions(
          eventAction: ForegroundTaskEventAction.nothing(),
          autoRunOnBoot: false,
          allowWakeLock: true,
          allowWifiLock: true,
        ),
      );
    }
  }

  /// 1. Call service during normal calls (Microphone ONLY - no permission crash)
  static Future<bool> startCallService({required String groupName}) async {
    if (!GetPlatform.isAndroid) return true;
    init();

    try {
      final notificationPermission =
      await FlutterForegroundTask.checkNotificationPermission();
      if (notificationPermission != NotificationPermission.granted) {
        await FlutterForegroundTask.requestNotificationPermission();
      }

      await FlutterForegroundTask.startService(
        serviceId: 256,
        notificationTitle: appL10n.call_inCallWithGroup(groupName),
        notificationText: appL10n.call_micActive,
        notificationIcon: const NotificationIcon(
          metaDataName: 'com.fg.fgtracker',
        ),
        serviceTypes: const [
          ForegroundServiceTypes.microphone,
        ],
        callback: startScreenShareTaskHandler,
      );
      return true;
    } catch (e) {
      log('Call Service Start Error: $e');
      return false;
    }
  }

  /// 2. Screen share service (Microphone + MediaProjection AFTER getDisplayMedia)
  static Future<bool> startScreenShareService({required String groupName}) async {
    if (!GetPlatform.isAndroid) return true;
    init();

    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
      await FlutterForegroundTask.startService(
        serviceId: 256,
        notificationTitle: appL10n.call_sharingYourScreen,
        notificationText: appL10n.call_sharingInGroupTapReturn(groupName),
        notificationIcon: const NotificationIcon(
          metaDataName: 'com.fg.fgtracker',
        ),
        notificationButtons: [
          NotificationButton(
            id: 'btn_open_call',
            text: appL10n.call_returnToCall,
            textColor: Color(0xFF6E5CA4),
          ),
          NotificationButton(
            id: 'btn_stop_sharing',
            text: appL10n.call_stopSharing,
            textColor: Color(0xFFFF3B30),
          ),
        ],
        serviceTypes: const [
          ForegroundServiceTypes.microphone,
          ForegroundServiceTypes.mediaProjection,
        ],
        callback: startScreenShareTaskHandler,
      );
      return true;
    } catch (e) {
      log('Screen Share Service Start Error: $e');
      return false;
    }
  }

  static Future<void> stop() async {
    if (!GetPlatform.isAndroid) return;
    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
        log('Foreground Service Stopped');
      }
    } catch (e) {
      log('Foreground Service Stop Error: $e');
    }
  }
}