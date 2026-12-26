import 'dart:developer';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/global/launchedFromCall.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Data/Services/GroupCountService.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Message_Services.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/Data/Services/Socket/status_socket_service.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import 'package:fgtracker/app/Data/Services/chat_message_cache.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_manager.dart';
import 'package:fgtracker/app/Model/group_count_detail.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Data/Services/safe_kid_camera_manager.dart';
import 'global.dart';

class LogoutUser {
  static bool _isLoggingOut = false;
  static DateTime? _lastLoginTime;

  static void recordLoginSuccess() {
    _lastLoginTime = DateTime.now();

    log('[LogoutUser] Login recorded at: $_lastLoginTime');
  }

  // ─────────────────────────────────────────
  // NORMAL LOGOUT
  // ─────────────────────────────────────────

  Future<void> logout() async {
    await clearSessionAndSockets();

    Get.offAllNamed(Routes.Login);
  }

  // ─────────────────────────────────────────
  // FORCE LOGOUT
  // ─────────────────────────────────────────

  Future<void> handleForceLogout({
    String? message,
  }) async {
    if (_isLoggingOut) return;

    final token =
    Global.storageServices.getaccesstoken();

    if (token == null || token.trim().isEmpty) {
      log(
        '[LogoutUser] Ignored handleForceLogout: '
            'No active session/token.',
      );

      return;
    }

    final currentRoute = Get.currentRoute;

    final authRoutes = [
      Routes.Login,
      Routes.OTPScreen,
      Routes.Register,
      Routes.Splash,
      Routes.Intro,
    ];

    if (authRoutes.contains(currentRoute)) {
      log(
        '[LogoutUser] Ignored handleForceLogout: '
            'User is in auth flow ($currentRoute).',
      );

      return;
    }

    if (_lastLoginTime != null) {
      final elapsed =
      DateTime.now().difference(_lastLoginTime!);

      if (elapsed < const Duration(seconds: 15)) {
        log(
          '[LogoutUser] Ignored handleForceLogout: '
              'New device login grace period active '
              '(${elapsed.inSeconds}s ago).',
        );

        return;
      }
    }

    _isLoggingOut = true;

    try {
      log('[LogoutUser] Performing force logout...');

      await clearSessionAndSockets();

      final routeAfter = Get.currentRoute;

      if (!authRoutes.contains(routeAfter)) {
        Get.offAllNamed(Routes.Login);
      }

      final alertText =
      (message != null && message.trim().isNotEmpty)
          ? message.trim()
          : 'Session expired. You logged in on another device.';

      Future.delayed(
        const Duration(milliseconds: 350),
            () {
          CommonDialog.sessionExpiredDialog(alertText);
        },
      );
    } catch (e) {
      log('[LogoutUser] Error during force logout: $e');
    } finally {
      _isLoggingOut = false;
    }
  }

  // ─────────────────────────────────────────
  // GLOBAL SESSION & SOCKET CLEANUP
  // ─────────────────────────────────────────

  Future<void> clearSessionAndSockets() async {

    // ───────────────────────────────────────
    // SURROUNDING AUDIO CLEANUP
    // Must run before clearing JWT and user data.
    // ───────────────────────────────────────

    try {
      if (Get.isRegistered<SurroundingAudioManager>()) {
        log(
          '[LogoutUser] Shutting down Surrounding Audio...',
        );

        await SurroundingAudioManager.instance.shutdown();

        log(
          '[LogoutUser] Surrounding Audio shutdown completed',
        );
      }
    } catch (e) {
      log(
        '[LogoutUser] Surrounding Audio shutdown failed: $e',
      );
    }


    try {
      if (Get.isRegistered<SafeKidCameraManager>()) {
        await SafeKidCameraManager.instance.shutdown();
      }
    } catch (e) {
      log('[LogoutUser] Camera shutdown failed: $e');
    }


    try {
      log(
        '[LogoutUser] Destroying all stored '
            'user preferences and local data...',
      );

      await Global.storageServices.clearAllUserData();

      final prefs =
      await SharedPreferences.getInstance();

      await prefs.reload();

      final introDone =
          prefs.getBool(PrefConst.introStatus) ?? true;

      final isDark =
      prefs.getBool(PrefConst.isDarkMode);

      final appLanguage =
      prefs.getString(PrefConst.appLanguage);

      await prefs.clear();

      await prefs.setBool(
        PrefConst.introStatus,
        introDone,
      );

      if (isDark != null) {
        await prefs.setBool(
          PrefConst.isDarkMode,
          isDark,
        );
      }

      if (appLanguage != null) {
        await prefs.setString(
          PrefConst.appLanguage,
          appLanguage,
        );
      }

      await prefs.reload();

      await Global.storageServices.reload();

    } catch (e) {
      log('[LogoutUser] Error clearing storage: $e');
    }


    try {
      await ChatMessageCache.clearAll();
    } catch (e) {
      log('[LogoutUser] Chat cache cleanup failed: $e');
    }


    try {
      HttpUtil()
          .api
          .sendRequest
          .options
          .headers
          .remove('authorization');
    } catch (_) {}


    try {
      if (await FlutterForegroundTask.isRunningService) {
        await FlutterForegroundTask.stopService();
      }
    } catch (_) {}

    try {
      await GroupWalkieService.instance.dispose();
    } catch (_) {}


    try {
      SignallingService.instance.disconnect();
    } catch (_) {}

    try {
      if (Get.isRegistered<SocketDashboardService>()) {
        SocketDashboardService.instance.disconnect();
      }
    } catch (_) {}


    try {
      if (Get.isRegistered<SocketService>()) {
        SocketService.instance.disconnect();
      }
    } catch (_) {}


    try {
      await Socket_GroupCallService.instance.dispose();
    } catch (_) {}

    try {
      if (Get.isRegistered<SocketMessageService>()) {
        SocketMessageService.instance.disconnectAll();
      }
    } catch (_) {}


    try {
      if (Get.isRegistered<StatusSocketService>()) {
        Get.find<StatusSocketService>().disconnect();
      }
    } catch (_) {}

    try {
      await CallKitService.dismissAll();

      CallSessionState.reset();
    } catch (_) {}


    try {
      final plugin = FlutterLocalNotificationsPlugin();

      await plugin.cancelAll();
    } catch (_) {}


    try {
      await AwesomeNotifications().cancelAll();
    } catch (_) {}


    try {
      if (Get.isRegistered<GroupCountService>()) {
        GroupCountService.instance.groupCount.value =
        const GroupCountDetail();
      }
    } catch (_) {}

    try {
      if (Get.isRegistered<NotificationMarkerService>()) {
        NotificationMarkerService.instance.clearAll();
      }
    } catch (_) {}


    try {
      Get.deleteAll(force: false);
    } catch (e) {
      log('[LogoutUser] Error in Get.deleteAll: $e');
    }
  }
}