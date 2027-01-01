import 'package:fgtracker/l10n/l10n.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:math' hide log;

import 'package:fgtracker/app/Core/values/Context_Utility.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Core/util/chat_navigation.dart';
import 'package:fgtracker/app/Model/call_model.dart';
import 'package:fgtracker/app/modules/Notification/Controller/Notification_Controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/main.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../../modules/mediaStream/Controller/calling_controller.dart';
import '../../modules/mediaStream/Controller/group_calling_controller.dart';
import 'CallStateTracker.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/logoutuser.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_invite_dialog.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Controller/walkieController.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Services/walkie_notification_manager.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Services/walkie_live_activity_service.dart';
import 'package:fgtracker/app/Core/constant/notification_holder.dart';
import 'package:walkie_custom_notification/walkie_custom_notification.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Services/active_chat_tracker.dart';
import 'package:fgtracker/app/Data/Services/chat_notification_manager.dart';
import 'package:fgtracker/app/Data/Services/group_call_service.dart';
import 'package:fgtracker/app/modules/call/widget/group_call_parity_sheets.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
import 'package:fgtracker/app/modules/Group/controller/MemberController.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_history_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_trial_details_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/view_attendance_sheet.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_notification_card.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
void notificationTapBackground(
    NotificationResponse notificationResponse) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (await ChatNotificationManager.handleActionResponse(
      notificationResponse)) {
    return;
  }
  final action = (notificationResponse.actionId ?? '').toUpperCase();
  if (action.startsWith('SAFE_')) {
    final plugin = FlutterLocalNotificationsPlugin();
    if (notificationResponse.id != null) {
      await plugin.cancel(notificationResponse.id!);
    }
    if (action == 'SAFE_DISMISS') return;
    if (action == 'SAFE_ACCEPT' || action == 'SAFE_REJECT') {
      try {
        final rawPayload = notificationResponse.payload ?? '';
        if (rawPayload.isEmpty) return;
        final data = Map<String, dynamic>.from(jsonDecode(rawPayload));
        final refId =
            int.tryParse((data['referenceId'] ?? '0').toString()) ?? 0;
        if (refId <= 0) return;
        final isZone =
            (data['category'] ?? data['alertCategory'] ?? 'safe_zone')
                    .toString() !=
                'safe_route';
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload();
        final token =
            prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY)?.trim() ?? '';
        if (token.isEmpty) return;
        final endpoint = isZone
            ? '${ConstRes.aBaseUrl}safe-zones/$refId/respond'
            : '${ConstRes.aBaseUrl}safe-routes/$refId/respond';
        final resp = action == 'SAFE_ACCEPT' ? 'accept' : 'reject';
        await http
            .post(
              Uri.parse(endpoint),
              headers: <String, String>{
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode(<String, dynamic>{'action': resp}),
            )
            .timeout(const Duration(seconds: 10));
      } catch (_) {}
    }
    return;
  }
  if (action == firebaseNotificationServices.walkieCancelActionId ||
      action == firebaseNotificationServices.walkieDeclineActionId ||
      action.contains('CANCEL') ||
      action.contains('DECLINE') ||
      action.contains('REJECT')) {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.cancel(notificationResponse.id ?? 502);
    await plugin.cancel(502);
    try {
      if (notificationResponse.payload != null &&
          notificationResponse.payload!.isNotEmpty) {
        final data = jsonDecode(notificationResponse.payload!);
        final groupId = (data['groupId'] ?? data['group_id'] ?? '')?.toString();
        if (groupId != null && groupId.isNotEmpty) {
          GroupWalkieService.instance.socket?.emit('decline_walkie_invite', {
            'groupId': groupId,
          });
          GroupWalkieService.instance.socket?.emit('walkie_invite_declined', {
            'groupId': groupId,
          });
        }
      }
    } catch (_) {}
  }
}

/// Unwraps nested `data['data']` (JSON string or Map) into top-level keys
/// without overwriting existing top-level keys, so APNs/FCM payloads with nested
/// `data` always resolve `screen_name`, `module`, `type`, and IDs properly.
Map<String, dynamic> normalizeNotificationData(Map<String, dynamic> raw) {
  final out = Map<String, dynamic>.from(raw);
  final nested = out['data'];
  if (nested is Map) {
    nested.forEach((k, v) {
      out.putIfAbsent(k.toString(), () => v);
    });
  } else if (nested is String && nested.trim().startsWith('{')) {
    try {
      final decoded = jsonDecode(nested);
      if (decoded is Map) {
        decoded.forEach((k, v) {
          out.putIfAbsent(k.toString(), () => v);
        });
      }
    } catch (_) {}
  }
  return out;
}

bool _isBootOrAuthRoute(String route) {
  return route.isEmpty ||
      route == Routes.Splash ||
      route == Routes.Intro ||
      route == Routes.Login ||
      route == Routes.Register ||
      route == Routes.OTPScreen ||
      route == Routes.languageSelect ||
      route == Routes.permissionSetup ||
      route == Routes.permissionGate;
}

/// Resolves the canonical module name for any push notification payload.
/// Checks the explicit `module` field first; falls back to legacy keys only
/// when `module` is absent.
String resolveNotificationModule(dynamic data) {
  if (data is! Map) return 'general';
  final explicit = data['module']?.toString().trim().toLowerCase() ?? '';
  if (explicit.isNotEmpty) {
    switch (explicit) {
      case 'private_chat':
      case 'privatechat':
      case 'one_to_one_chat':
      case '1on1_chat':
      case 'direct_chat':
      case 'chat':
        return 'chat';
      case 'groupchat':
      case 'group_messages':
      case 'group_chat':
        return 'group_chat';
      case 'safe_zone':
      case 'safe_route':
      case 'safezone':
      case 'saferoute':
      case 'safety':
      case 'safe':
        return 'safe';
      case 'walkie_talkie':
      case 'walkietalkie':
      case 'group_walkie':
      case 'walkie':
        return 'walkie';
      case 'missed_call':
      case 'missedcall':
      case 'calling':
      case 'calls':
      case 'call':
        return 'call';
      case 'sos_alert':
      case 'sos':
        return 'sos';
      case 'location_tracking':
      case 'live_tracking':
      case 'tracking':
        return 'tracking';
      case 'groups':
      case 'member':
      case 'group':
        return 'group';
      case 'attendance':
        return 'attendance';
      case 'auth':
        return 'auth';
      default:
        break;
    }
  }

  final screen = (data['screen_name'] ??
          data['screenName'] ??
          data['screen'] ??
          data['parameter_screen_name'] ??
          '')
      .toString()
      .trim();
  final type = (data['type'] ?? '').toString().trim().toUpperCase();
  final chatType = (data['chatType'] ?? '').toString().trim().toLowerCase();
  final messageType =
      (data['messageType'] ?? '').toString().trim().toLowerCase();

  if (type == 'FORCE_LOGOUT' || screen == 'force_logout') {
    return 'auth';
  }
  if (screen == 'incomingCall' ||
      screen == 'incomingGroupCall' ||
      screen == 'groupCallNotify' ||
      screen == 'group_call' ||
      screen == 'callEnded' ||
      screen == 'groupCallEnded' ||
      screen == 'callCancelled' ||
      screen == 'missedCall' ||
      screen == 'missedGroupCall' ||
      screen == 'scheduledCallReminder' ||
      type == 'MISSED_CALL' ||
      type == 'MISSED_GROUP_CALL' ||
      type.contains('MISSED_CALL') ||
      type.contains('CALL')) {
    return 'call';
  }
  if (screen == 'group_walkie' ||
      screen == 'groupWalkie' ||
      screen == 'walkie' ||
      type == 'WALKIE_INVITE' ||
      type == 'WALKIE_ADMIN_ALERT' ||
      type.contains('WALKIE')) {
    return 'walkie';
  }
  final safeCat = (data['category'] ?? data['alertCategory'] ?? '')
      .toString()
      .trim()
      .toLowerCase();
  if (screen == 'safetyDashboard' ||
      type.startsWith('SAFE_') ||
      type.startsWith('SAFE-') ||
      type.contains('SAFE_ZONE') ||
      type.contains('SAFE_ROUTE') ||
      safeCat == 'safe_zone' ||
      safeCat == 'safe_route') {
    return 'safe';
  }
  if (type == 'ATTENDANCE' ||
      type.contains('ATTENDANCE') ||
      messageType == 'attendance' ||
      screen.toLowerCase().contains('attendance')) {
    return 'attendance';
  }
  if (screen == 'groupChatScreen' ||
      (type == 'CHAT_MESSAGE' && chatType == 'group') ||
      chatType == 'group') {
    return 'group_chat';
  }
  if (screen == 'chatScreen' ||
      type == 'CHAT_MESSAGE' ||
      type.contains('CHAT') ||
      chatType == 'private') {
    return 'chat';
  }
  if (screen == 'MemberPage' ||
      screen == 'memberScreen' ||
      type.contains('GROUP') ||
      type.contains('MEMBER')) {
    return 'group';
  }
  if (screen == 'LocationTracking' ||
      screen == 'trackingScreen' ||
      type.contains('TRACK') ||
      type.contains('LOCATION')) {
    return 'tracking';
  }
  if (screen == 'SOSScreen' ||
      screen == 'sos' ||
      type == 'SOS_ALERT' ||
      type.contains('SOS')) {
    return 'sos';
  }
  return 'general';
}

/// True ONLY for a Walkie-Talkie notification payload.
/// Never falls back to `groupId` alone so group chat / group event payloads
/// can never accidentally open the Walkie-Talkie screen.
bool isWalkieNotificationPayload(dynamic data) {
  return resolveNotificationModule(data) == 'walkie';
}

class firebaseNotificationServices {
  FirebaseMessaging messaging = FirebaseMessaging.instance;
  NotificationController get notificationCtr =>
      Get.isRegistered<NotificationController>()
          ? Get.find<NotificationController>()
          : Get.put(NotificationController(), permanent: true);
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static String fcmToken = "";
  static RemoteMessage? pendingInitialMessage;
  static bool _localPluginInitialized = false;

  static const String walkieAcceptActionId = 'WALKIE_ACCEPT';
  static const String walkieDeclineActionId = 'WALKIE_DECLINE';
  static const String walkieCancelActionId = 'WALKIE_CANCEL';
  static const String walkieCategoryIdentifier = 'walkie_invite_category';

  static final Map<String, int> _recentWalkieEvents = <String, int>{};
  static bool isDuplicateWalkieEvent(String eventKey,
      {int debounceSeconds = 3}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _recentWalkieEvents.removeWhere((_, time) => now - time > 15000);
    if (_recentWalkieEvents.containsKey(eventKey)) {
      final prevTime = _recentWalkieEvents[eventKey]!;
      if (now - prevTime < (debounceSeconds * 1000)) {
        return true;
      }
    }
    _recentWalkieEvents[eventKey] = now;
    return false;
  }

  static DarwinInitializationSettings createDarwinSettings(
      [AppLocalizations? l10n]) {
    final l = l10n ?? appL10n;
    final darwinNotificationCategories = <DarwinNotificationCategory>[
      DarwinNotificationCategory(
        'WALKIE_INVITE',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            walkieAcceptActionId,
            l.notif_accept,
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            walkieCancelActionId,
            l.common_cancel,
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
            },
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
      DarwinNotificationCategory(
        walkieCategoryIdentifier,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            walkieAcceptActionId,
            l.notif_accept,
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            walkieCancelActionId,
            l.common_cancel,
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
            },
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
      DarwinNotificationCategory(
        'SAFE_ASSIGNMENT',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            'SAFE_ACCEPT',
            'Accept',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            'SAFE_REJECT',
            'Reject',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.destructive,
            },
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
      DarwinNotificationCategory(
        'SAFE_ALERT',
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.plain(
            'SAFE_VIEW_MAP',
            'View Live Map',
            options: <DarwinNotificationActionOption>{
              DarwinNotificationActionOption.foreground,
            },
          ),
          DarwinNotificationAction.plain(
            'SAFE_DISMISS',
            'Dismiss',
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
      DarwinNotificationCategory(
        ChatNotificationManager.privateCategoryId,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.text(
            ChatNotificationManager.replyActionId,
            'Reply',
            buttonTitle: 'Send',
            placeholder: 'Type a reply...',
          ),
          DarwinNotificationAction.plain(
            ChatNotificationManager.markReadActionId,
            'Mark as Read',
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
      DarwinNotificationCategory(
        ChatNotificationManager.groupCategoryId,
        actions: <DarwinNotificationAction>[
          DarwinNotificationAction.text(
            ChatNotificationManager.replyActionId,
            'Reply',
            buttonTitle: 'Send',
            placeholder: 'Type a reply...',
          ),
          DarwinNotificationAction.plain(
            ChatNotificationManager.markReadActionId,
            'Mark as Read',
          ),
        ],
        options: <DarwinNotificationCategoryOption>{
          DarwinNotificationCategoryOption.hiddenPreviewShowTitle,
        },
      ),
    ];

    return DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: darwinNotificationCategories,
    );
  }

  static void onNotificationResponse(NotificationResponse payload) async {
    AppLog.d(
        "🔔 [NOTIF_CLICK][onNotificationResponse] id=${payload.id}, actionId=${payload.actionId}, payload=${payload.payload}");
    if (await ChatNotificationManager.handleActionResponse(payload)) {
      return;
    }
    final action = (payload.actionId ?? '').toUpperCase();
    if (action.startsWith('SAFE_')) {
      final plugin = FlutterLocalNotificationsPlugin();
      if (payload.id != null) {
        await plugin.cancel(payload.id!);
      }
      if (action == 'SAFE_DISMISS') return;
      try {
        if (payload.payload != null && payload.payload!.isNotEmpty) {
          final data = Map<String, dynamic>.from(jsonDecode(payload.payload!));
          final refId =
              int.tryParse((data['referenceId'] ?? '0').toString()) ?? 0;
          final isZone =
              (data['category'] ?? data['alertCategory'] ?? 'safe_zone')
                      .toString() ==
                  'safe_zone';
          if ((action == 'SAFE_ACCEPT' || action == 'SAFE_REJECT') &&
              refId > 0) {
            final resp = action == 'SAFE_ACCEPT' ? 'accept' : 'reject';
            if (isZone) {
              await SafeModuleRepo.respondToSafeZone(refId, resp);
            } else {
              await SafeModuleRepo.respondToSafeRoute(refId, resp);
            }
            if (action == 'SAFE_ACCEPT') {
              SafeNotificationOverlay.openSafeScreenFromTap(data);
            }
            return;
          }
          if (action == 'SAFE_VIEW_MAP') {
            SafeNotificationOverlay.openSafeScreenFromTap(data);
            return;
          }
        }
      } catch (_) {}
      return;
    }

    if (action == walkieCancelActionId ||
        action == walkieDeclineActionId ||
        action.contains('CANCEL') ||
        action.contains('DECLINE') ||
        action.contains('REJECT')) {
      final plugin = FlutterLocalNotificationsPlugin();
      await plugin.cancel(payload.id ?? 502);
      await plugin.cancel(502);
      try {
        if (payload.payload != null && payload.payload!.isNotEmpty) {
          final data = jsonDecode(payload.payload!);
          final groupId =
              (data['groupId'] ?? data['group_id'] ?? '')?.toString();
          if (groupId != null && groupId.isNotEmpty) {
            final myId = GroupWalkieService.instance.selfUserId ??
                Global.storageServices.get(PrefConst.userId)?.toString() ??
                '';
            final myName =
                Global.storageServices.get(PrefConst.userName)?.toString() ??
                    'A member';
            GroupWalkieService.instance.socket?.emit('decline_walkie_invite', {
              'groupId': groupId,
              'userId': myId,
              'userName': myName,
              'name': myName,
            });
            GroupWalkieService.instance.socket?.emit('walkie_invite_declined', {
              'groupId': groupId,
              'userId': myId,
              'userName': myName,
              'name': myName,
            });
          }
        }
      } catch (_) {}
      return;
    }

    if (payload.payload != null && payload.payload!.isNotEmpty) {
      try {
        final data = jsonDecode(payload.payload!);
        final isWalkie = isWalkieNotificationPayload(data);

        if (isWalkie) {
          final plugin = FlutterLocalNotificationsPlugin();
          await plugin.cancel(payload.id ?? 502);
          await plugin.cancel(502);

          final groupId =
              (data['groupId'] ?? data['group_id'] ?? '')?.toString() ?? '';
          final groupName =
              (data['groupName'] ?? data['group_name'] ?? 'Walkie-Talkie')
                      ?.toString() ??
                  'Walkie-Talkie';
          final speakerName = (data['speakerName'] ??
                      data['speaker_name'] ??
                      appL10n.walkie_someone)
                  ?.toString() ??
              appL10n.walkie_someone;
          final speakerImage =
              (data['speakerImage'] ?? data['speaker_image'] ?? '')
                      ?.toString() ??
                  '';

          if (groupId.isNotEmpty) {
            WalkieLaunchTracker.fromWalkieCall = true;
            log("🔔 [onNotificationResponse] Walkie notification tapped -> navigating directly to walkie screen: groupId=$groupId");
            Future.delayed(const Duration(milliseconds: 300), () {
              navigateToWalkieScreen(
                groupId: groupId,
                groupName: groupName,
                speakerName: speakerName,
                speakerImage: speakerImage,
              );
            });
            return;
          }
        }

        final ctx =
            ContextUtility.navigatorkey.currentState?.context ?? Get.context;
        final route = Get.currentRoute;
        final normalized =
            normalizeNotificationData(Map<String, dynamic>.from(data));
        AppLog.d(
            "🔔 [NOTIF_CLICK][onNotificationResponse] route=$route, hasCtx=${ctx != null}, data=$normalized");
        if (ctx != null && !_isBootOrAuthRoute(route)) {
          firebaseNotificationServices().handleMessage(
            ctx,
            RemoteMessage(data: normalized),
            type: "frombackground",
          );
        } else {
          AppLog.d(
              "⏳ [NOTIF_CLICK][onNotificationResponse] Queued into pendingInitialMessage (route=$route)");
          pendingInitialMessage = RemoteMessage(data: normalized);
          _launchMessageHandled = false;
        }
        return;
      } catch (e) {
        final raw = payload.payload ?? '';
        if (raw.contains('|')) {
          WalkieNotificationManager.instance.onNotificationTap(payload);
          return;
        }
        if (raw.startsWith('/') || raw.startsWith('file://')) {
          await OpenFile.open(raw.replaceFirst('file://', ''));
          return;
        }
        AppLog.d("Notification payload parse error: $e");
      }
    }
  }

  void inItLocalNotification(
      BuildContext context, RemoteMessage message) async {
    const androidinitializeSetting =
        AndroidInitializationSettings("@mipmap/ic_launcher");
    final iosinitializeSetting = createDarwinSettings();
    final initializationSetting = InitializationSettings(
      android: androidinitializeSetting,
      iOS: iosinitializeSetting,
    );
    await flutterLocalNotificationsPlugin.initialize(
      initializationSetting,
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );
  }

  static String? _lastWalkieNavGroupId;
  static int _lastWalkieNavMs = 0;

  static Future<void> navigateToWalkieScreen({
    required String groupId,
    required String groupName,
    required String speakerName,
    String? speakerImage,
  }) async {
    if (groupId.isEmpty) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_lastWalkieNavGroupId == groupId && nowMs - _lastWalkieNavMs < 2000) {
      return;
    }
    for (int i = 0; i < 20; i++) {
      if (ContextUtility.navigatorkey.currentState != null ||
          Get.key.currentState != null) {
        break;
      }
      await Future.delayed(const Duration(milliseconds: 150));
    }
    _lastWalkieNavGroupId = groupId;
    _lastWalkieNavMs = DateTime.now().millisecondsSinceEpoch;
    WalkieLaunchTracker.fromWalkieCall = true;

    final args = {
      "groupId": groupId,
      "groupName": groupName,
      "speakerName": speakerName,
      "speakerImage": speakerImage ?? '',
      "autoOpened": true,
    };

    if (Get.currentRoute == Routes.groupWalkieScreen ||
        WalkieNotificationManager.instance.isWalkieScreenActive.value) {
      if (Get.isRegistered<GroupWalkieController>()) {
        final wc = Get.find<GroupWalkieController>();
        if (wc.onSwitchGroupRequested != null) {
          wc.onSwitchGroupRequested!(args);
          return;
        }
      }
      if (GroupWalkieService.instance.currentGroupId != null &&
          GroupWalkieService.instance.currentGroupId != groupId) {
        await GroupWalkieService.instance.leaveGroup();
        Get.offNamed(Routes.groupWalkieScreen, arguments: args);
      } else {
        await GroupWalkieService.instance.joinGroup(groupId);
      }
    } else {
      if (GroupWalkieService.instance.currentGroupId != null &&
          GroupWalkieService.instance.currentGroupId != groupId) {
        await GroupWalkieService.instance.leaveGroup();
      }
      Get.toNamed(
        Routes.groupWalkieScreen,
        arguments: args,
      );
    }
  }

  static Future<void> showWalkieNotification({
    required String groupId,
    required String groupName,
    required String speakerName,
    String? speakerImage,
    int? joinedCount,
    Map<String, dynamic>? extraData,
  }) async {
    log("🔔 [showWalkieNotification] Started: group=$groupName, speaker=$speakerName, joined=$joinedCount");
    try {
      WidgetsFlutterBinding.ensureInitialized();
    } catch (_) {}

    final eventKey =
        extraData?['eventId']?.toString() ?? "${groupId}_$speakerName";
    if (isDuplicateWalkieEvent(eventKey)) {
      log("🔔 [showWalkieNotification] Skipping duplicate walkie event: $eventKey");
      return;
    }

    final currentGid = GroupWalkieService.instance.currentGroupId ??
        (Get.isRegistered<GroupWalkieController>()
            ? Get.find<GroupWalkieController>().currentGroupId
            : null);
    final bool isUserInThisChannel =
        ActiveChatTracker.isViewingWalkie(groupId) ||
            (currentGid != null &&
                currentGid.toString() == groupId.toString() &&
                (Get.currentRoute == Routes.groupWalkieScreen ||
                    WalkieNotificationManager
                        .instance.isWalkieScreenActive.value));

    if (isUserInThisChannel) {
      log("🔔 [showWalkieNotification] User is actively in Walkie channel $groupId. Suppressing notification.");
      return;
    }

    bool isForeground = false;
    try {
      isForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    } catch (_) {
      isForeground = false;
    }

    if (isForeground) {
      log("🔔 [showWalkieNotification] App is in foreground, displaying WalkieInviteDialog");
      final String? notifTitle = extraData?['title']?.toString();
      final String? notifSubtitle =
          (extraData?['type'] == 'WALKIE_ADMIN_ALERT' ||
                  extraData?['alertType'] == 'admin_nudge')
              ? (extraData?['subtitle']?.toString() ??
                  extraData?['message']?.toString() ??
                  "$speakerName (Admin) is calling you into the channel.")
              : extraData?['subtitle']?.toString();

      WalkieInviteDialog.show(
        groupId: groupId,
        groupName: groupName,
        speakerName: speakerName,
        speakerImage: speakerImage ?? '',
        title: notifTitle,
        subtitle: notifSubtitle,
        joinedCount: joinedCount,
      );
      return;
    }

    log("🔔 [showWalkieNotification] App is background/terminated, displaying notification");

    // Android: Use Native Custom RemoteViews Notification
    if (Platform.isAndroid) {
      log("🔔 [showWalkieNotification] Android: Calling native WalkieCustomNotification.show");
      try {
        final isAdminAlert = extraData?['type'] == 'WALKIE_ADMIN_ALERT' ||
            extraData?['alertType'] == 'admin_nudge';
        final customText = isAdminAlert
            ? (extraData?['subtitle']?.toString() ??
                extraData?['message']?.toString() ??
                "$speakerName (Admin) is calling you into the channel.")
            : null;
        final success = await showLocalizedWalkieCustomNotification(
          groupId: groupId,
          groupName: groupName,
          speakerName: speakerName,
          speakerImage: speakerImage,
          joinedCount: joinedCount,
          customText: customText,
        );
        log("✅ [showWalkieNotification] WalkieCustomNotification.show result: $success");
      } catch (e, st) {
        log("❌ [showWalkieNotification] Error calling WalkieCustomNotification.show: $e\n$st");
      }
      return;
    }

    // iOS: Use Native UserNotifications + Apple Live Activities (ActivityKit for Zomato / Domino's style UI)
    if (Platform.isIOS) {
      log("🔔 [showWalkieNotification] iOS: Displaying native notification & Live Activity");
      try {
        // Start Apple Live Activity (ActivityKit) for Zomato / Domino's Lock Screen & Dynamic Island card
        WalkieLiveActivityService.instance.start(
          groupId: groupId,
          groupName: groupName,
          speakerName: speakerName,
          speakerImage: speakerImage,
          joinedCount: joinedCount,
        );

        // May run in the FCM background isolate: read the language from prefs.
        final l10n = await loadAppL10nFromPrefs();
        final title = (groupName.trim().isNotEmpty)
            ? groupName.trim()
            : l10n.notif_walkieActiveTitle;
        final joinedText = (joinedCount != null && joinedCount > 0)
            ? " • ${l10n.walkie_joinedCount(joinedCount)}"
            : "";
        final isAdminAlert = extraData?['type'] == 'WALKIE_ADMIN_ALERT' ||
            extraData?['alertType'] == 'admin_nudge';
        final body = isAdminAlert
            ? (extraData?['subtitle']?.toString() ??
                extraData?['message']?.toString() ??
                "$speakerName (Admin) is calling you into the channel.")
            : (speakerName.trim().isNotEmpty
                ? "${l10n.walkie_isSpeaking(speakerName)}$joinedText"
                : "${l10n.notif_walkieActiveConversation}$joinedText");

        final localNotifications = FlutterLocalNotificationsPlugin();
        final iosinitializeSetting = createDarwinSettings(l10n);
        final initializationSetting = InitializationSettings(
          iOS: iosinitializeSetting,
        );
        try {
          await localNotifications.initialize(
            initializationSetting,
            onDidReceiveNotificationResponse: onNotificationResponse,
            onDidReceiveBackgroundNotificationResponse:
                notificationTapBackground,
          );
        } catch (_) {}

        final DarwinNotificationDetails darwinNotificationDetails =
            DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          sound: 'walkie-talkie-ringtone.caf',
          categoryIdentifier: 'WALKIE_INVITE',
          threadIdentifier: 'walkie_$groupId',
        );

        final NotificationDetails notificationDetails = NotificationDetails(
          iOS: darwinNotificationDetails,
        );

        final payloadMap = <String, dynamic>{
          'screen_name': 'group_walkie',
          'groupId': groupId,
          'groupName': groupName,
          'speakerName': speakerName,
          'speakerImage': speakerImage ?? '',
          'joinedMemberCount': joinedCount?.toString() ?? '0',
          if (extraData != null) ...extraData,
        };

        final int notificationId = 5000 + (groupId.hashCode.abs() % 1000);
        log("🔔 [showWalkieNotification] Invoking localNotifications.show($notificationId) on iOS (group: $groupId)...");
        try {
          await localNotifications.cancel(notificationId);
          await localNotifications.cancel(502);
        } catch (_) {}
        await localNotifications.show(
          notificationId,
          title,
          body,
          notificationDetails,
          payload: jsonEncode(payloadMap),
        );
        log("✅ [showWalkieNotification] iOS notification shown successfully!");
      } catch (e, st) {
        log("❌ [showWalkieNotification] iOS error showing notification: $e\n$st");
      }
    }
  }

  /// Backend v2.8.0 §14.2: no banner for a chat message I sent, or for the
  /// chat open on screen (the message is already shown live).
  static bool _isChatNotificationForOpenChatOrSelf(Map<String, dynamic> data) {
    final screen = (data['screen_name'] ?? data['screenName'])?.toString();
    final isChatType = data['type']?.toString().toUpperCase() == 'CHAT_MESSAGE';
    if (screen != 'chatScreen' && screen != 'groupChatScreen' && !isChatType) {
      return false;
    }
    final myId = Global.storageServices.get(PrefConst.userId)?.toString();
    String? senderId = data['senderId']?.toString();
    if (senderId == null || senderId.isEmpty || senderId == 'null') {
      try {
        final raw = data['memberData'];
        final m = raw is String ? jsonDecode(raw) : raw;
        if (m is Map) senderId = (m['userId'] ?? m['id'])?.toString();
      } catch (_) {}
    }
    if (myId != null && myId.isNotEmpty && senderId == myId) return true;
    final isGroup = screen == 'groupChatScreen' ||
        data['chatType']?.toString().toLowerCase() == 'group';
    if (isGroup) {
      return ActiveChatTracker.isViewing(
          isGroup: true,
          groupId: data['groupId'] ?? data['chatId'] ?? data['conversationId']);
    }
    return ActiveChatTracker.isViewing(
        chatId: data['chatId'] ?? data['conversationId'], peerUserId: senderId);
  }

  static final Map<String, int> _recentSafeNotif = {};

  static Future<void> showSafeModuleNotification(
    RemoteMessage message,
    String title,
    String body, {
    bool isBackgroundIsolate = false,
  }) async {
    final data = message.data;
    final category =
        (data['category'] ?? data['alertCategory'] ?? 'safe_zone').toString();
    final refId = int.tryParse((data['referenceId'] ?? '0').toString()) ?? 0;
    final targetUserId = (data['targetUserId'] ?? '').toString();
    final eventType = (data['type'] ?? '').toString();
    final dedupeKey = '${category}_${refId}_${targetUserId}_$eventType';

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final prev = _recentSafeNotif[dedupeKey];
    if (prev != null && nowMs - prev < 4000) return;
    _recentSafeNotif[dedupeKey] = nowMs;

    final isAssignment = data['isAssignment'] == 'true' ||
        eventType == 'safe-zone-assigned' ||
        eventType == 'safe-route-assigned';
    final alertTypeStr = (data['alertType'] ?? '').toString();
    final isSos = data['isSos'] == 'true' ||
        alertTypeStr == 'sos' ||
        eventType == 'safe_sos';
    final isManualAlert = data['isManualAlert'] == 'true' ||
        data['isManualAlert'] == true ||
        eventType == 'safe_manual_ping';
    final isOutOfZone = !isSos &&
        (alertTypeStr == 'zone_exit' ||
            eventType == 'safe_zone_exit' ||
            alertTypeStr == 'route_deviation' ||
            eventType == 'safe_route_deviation' ||
            isManualAlert);

    bool isSilent = data['silentNotification'] == 'true';
    if (!isSilent && category == 'safe_zone' && refId > 0) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.reload();
        final silentList =
            prefs.getStringList('safe_zone_silent_ids_v1') ?? const <String>[];
        isSilent = silentList.contains(refId.toString());
      } catch (_) {}
    }

    final notifId = 60000 +
        ('${category}_${refId}_$targetUserId'.hashCode.abs() % 10000);

    final plugin = FlutterLocalNotificationsPlugin();
    if (isBackgroundIsolate) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await plugin
          .initialize(const InitializationSettings(android: androidInit));
      final androidPlugin = plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'safe_zone_alerts_channel_v2',
          'Safe Zone & Safe Route Alerts',
          description:
              'Real-time Safe Zone and Safe Route alerts & assignments',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound('recieve_notification'),
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'safe_zone_alerts_silent_channel_v2',
          'Safe Zone Silent Alerts',
          description: 'Safe Zone alerts with sound turned off',
          importance: Importance.defaultImportance,
          playSound: false,
          enableVibration: true,
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'safe_out_of_zone_channel_v2',
          'Safe Zone Out-of-Zone Alerts',
          description: 'Custom alert sound when member steps outside Safe Zone',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound('out_of_zone'),
        ),
      );
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          'safe_sos_alert_channel_v2',
          'Safe SOS Emergency Alerts',
          description: 'Custom emergency sound when member triggers SOS',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
          sound: RawResourceAndroidNotificationSound('sos_alert'),
        ),
      );
    }

    final resolvedChannelId = isSilent
        ? 'safe_zone_alerts_silent_channel_v2'
        : isSos
            ? 'safe_sos_alert_channel_v2'
            : isOutOfZone
                ? 'safe_out_of_zone_channel_v2'
                : 'safe_zone_alerts_channel_v2';
    final resolvedChannelName = isSilent
        ? 'Safe Zone Silent Alerts'
        : isSos
            ? 'Safe SOS Emergency Alerts'
            : isOutOfZone
                ? 'Safe Zone Out-of-Zone Alerts'
                : 'Safe Zone & Safe Route Alerts';
    final resolvedAndroidSound = isSilent
        ? null
        : isSos
            ? const RawResourceAndroidNotificationSound('sos_alert')
            : isOutOfZone
                ? const RawResourceAndroidNotificationSound('out_of_zone')
                : const RawResourceAndroidNotificationSound(
                    'recieve_notification');
    final resolvedIosSound = isSilent
        ? null
        : isSos
            ? 'sos_alert.wav'
            : isOutOfZone
                ? 'out_of_zone.wav'
                : 'recieve_notification.mp3';

    final androidDetails = AndroidNotificationDetails(
      resolvedChannelId,
      resolvedChannelName,
      channelDescription: isSilent
          ? 'Safe Zone alerts with sound turned off'
          : 'Real-time Safe Zone and Safe Route alerts & assignments',
      importance: isSilent ? Importance.defaultImportance : Importance.max,
      priority: isSilent ? Priority.defaultPriority : Priority.max,
      playSound: !isSilent,
      silent: isSilent,
      sound: resolvedAndroidSound,
      enableVibration: true,
      color: const Color(0xFF5B4CF5),
      styleInformation: BigTextStyleInformation(
        body,
        contentTitle: title,
        summaryText: category == 'safe_route' ? 'Safe Route' : 'Safe Zone',
      ),
      actions: isAssignment
          ? const <AndroidNotificationAction>[
              AndroidNotificationAction(
                'SAFE_REJECT',
                'Reject',
                showsUserInterface: false,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                'SAFE_ACCEPT',
                'Accept',
                showsUserInterface: true,
                cancelNotification: true,
              ),
            ]
          : const <AndroidNotificationAction>[
              AndroidNotificationAction(
                'SAFE_DISMISS',
                'Dismiss',
                showsUserInterface: false,
                cancelNotification: true,
              ),
              AndroidNotificationAction(
                'SAFE_VIEW_MAP',
                'View Live Map',
                showsUserInterface: true,
                cancelNotification: true,
              ),
            ],
    );

    final darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: !isSilent,
      sound: resolvedIosSound,
      categoryIdentifier: isAssignment ? 'SAFE_ASSIGNMENT' : 'SAFE_ALERT',
      threadIdentifier: 'safe_${category}_$refId',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    await plugin.show(
      notifId,
      title,
      body,
      NotificationDetails(android: androidDetails, iOS: darwinDetails),
      payload: jsonEncode(data),
    );
  }

  Future<void> showNotification(RemoteMessage message) async {
    final module = resolveNotificationModule(message.data);
    if (module == 'walkie') {
      final targetGid = (message.data['groupId'] ??
              message.data['group_id'] ??
              message.data['id'] ??
              '')
          .toString();
      final currentGid = GroupWalkieService.instance.currentGroupId ??
          (Get.isRegistered<GroupWalkieController>()
              ? Get.find<GroupWalkieController>().currentGroupId
              : null);
      if (ActiveChatTracker.isViewingWalkie(targetGid) ||
          (currentGid != null &&
              currentGid.toString() == targetGid &&
              (Get.currentRoute == Routes.groupWalkieScreen ||
                  WalkieNotificationManager
                      .instance.isWalkieScreenActive.value))) {
        log("🔔 [showNotification] User is actively in Walkie channel $targetGid. Suppressing local notification.");
        return;
      }

      final isForeground =
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
      if (isForeground) {
        return;
      }
      final rawJoined = message.data['joinedMemberCount'] ??
          message.data['joinedCount'] ??
          message.data['activeMemberCount'] ??
          message.data['totalJoinedMembers'] ??
          message.data['membersJoined'];
      final int? joinedCount =
          rawJoined != null ? int.tryParse(rawJoined.toString()) : null;
      final speakerId = message.data['speakerId']?.toString();
      final myId = GroupWalkieService.instance.selfUserId ??
          Global.storageServices.get(PrefConst.userId)?.toString();
      if (speakerId != null && myId != null && speakerId == myId) {
        return;
      }
      await showWalkieNotification(
        groupId: (message.data['groupId'] ??
                message.data['group_id'] ??
                message.data['id'] ??
                '')
            .toString(),
        groupName: (message.data['groupName'] ??
                message.data['group_name'] ??
                message.data['title'] ??
                'Walkie-Talkie')
            .toString(),
        speakerName: (message.data['speakerName'] ??
                message.data['speaker_name'] ??
                message.data['name'] ??
                appL10n.walkie_someone)
            .toString(),
        speakerImage: (message.data['speakerImage'] ??
                message.data['speaker_image'] ??
                '')
            .toString(),
        joinedCount: joinedCount,
        extraData: Map<String, dynamic>.from(message.data),
      );
      return;
    }

    var title =
        message.notification?.title ?? message.data['title']?.toString();
    var body = message.notification?.body ?? message.data['body']?.toString();
    final screen = message.data['screen_name']?.toString() ??
        message.data['screenName']?.toString() ??
        '';
    // WhatsApp calling model: CallKit / IncomingCallKit handles ringing screens & lifecycle.
    // Suppress redundant static local notification banners for incoming / live call events.
    if (module == 'call' &&
        (screen == "incomingGroupCall" ||
            screen == "incomingCall" ||
            screen == "callEnded" ||
            screen == "groupCallEnded" ||
            screen == "callCancelled")) {
      return;
    }
    if (module == 'safe') {
      await showSafeModuleNotification(
        message,
        title ?? 'Safe Alert',
        body ?? '',
      );
      return;
    }
    if (module == 'chat' ||
        module == 'group_chat' ||
        ChatNotificationManager.isChatPayload(message.data)) {
      await ChatNotificationManager.handleIncomingPush(
        Map<String, dynamic>.from(message.data),
        fallbackTitle: title,
        fallbackBody: body,
        isBackgroundIsolate: false,
      );
      return;
    }
    if ((title == null || title.trim().isEmpty) &&
        (body == null || body.trim().isEmpty)) {
      AppLog.d("⏭️ Skipping local notification: message has no title/body");
      return;
    }

    await ChatNotificationManager.ensureChannels(
        flutterLocalNotificationsPlugin);

    final AndroidNotificationDetails androidNotificationDetails =
        AndroidNotificationDetails(
            ChatNotificationManager.highImportanceChannelId,
            appL10n.notif_channelHighImportanceName,
            channelDescription: appL10n.notif_channelHighImportanceDesc,
            importance: Importance.max,
            priority: Priority.high,
            ticker: "ticker",
            sound: const RawResourceAndroidNotificationSound(
                'recieve_notification'),
            enableVibration: true);

    const DarwinNotificationDetails darwinNotificationDetails =
        DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
            sound: "recieve_notification.mp3");

    NotificationDetails notificationDetails = NotificationDetails(
      android: androidNotificationDetails,
      iOS: darwinNotificationDetails,
    );

    final int notifId = ChatNotificationManager.stableNotifId(
      '${screen}_${message.messageId ?? title ?? ''}_${DateTime.now().millisecondsSinceEpoch ~/ 1000}',
    );

    Future.delayed(Duration.zero, () {
      flutterLocalNotificationsPlugin.show(
        notifId,
        title,
        body,
        notificationDetails,
        payload: jsonEncode(message.data),
      );
    });
  }

  Future<String> getDiviceToken() async {
    String? token = await messaging.getToken();
    return token ?? '';
  }

  /// The launch notification is handled once per app run, even if the home
  /// screen (which calls [setupInteractMessage]) is built again.
  static bool _launchMessageHandled = false;

  Future<void> setupInteractMessage(BuildContext context) async {
    AppLog.d(
        "🔔 [NOTIF_CLICK][setupInteractMessage] handled=$_launchMessageHandled, hasPending=${pendingInitialMessage != null}, route=${Get.currentRoute}");
    if (_launchMessageHandled && pendingInitialMessage == null) return;

    RemoteMessage? initialMessage = pendingInitialMessage ??
        await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null && Get.isRegistered<PermissionGateService>()) {
      final gateRes = PermissionGateService.to.result.value;
      if (gateRes != null && !gateRes.allowsAccess) {
        AppLog.d(
            "⏳ [NOTIF_CLICK][setupInteractMessage] Blocked by PermissionGate, keeping pendingInitialMessage");
        pendingInitialMessage = initialMessage;
        _launchMessageHandled = false;
        return;
      }
    }
    pendingInitialMessage = null;
    _launchMessageHandled = true;

    if (initialMessage != null) {
      AppLog.d(
          "🔔 [NOTIF_CLICK][setupInteractMessage] Dispatching initialMessage data=${initialMessage.data}");
      await handleMessage(context, initialMessage, type: "frombackground");
    }

    // onMessageOpenedApp is registered once in initialized(). Registering it
    // here too made every background tap open the screen twice (and once
    // more each time the home screen was rebuilt).
  }

  /// Consumes a queued notification tap if the app returned to HomeScreen
  /// (e.g., after PermissionGate or Splash).
  Future<void> consumePendingNotificationIfReady(BuildContext context) async {
    if (pendingInitialMessage == null) return;
    if (Get.isRegistered<PermissionGateService>()) {
      final gateRes = PermissionGateService.to.result.value;
      if (gateRes != null && !gateRes.allowsAccess) return;
    }
    final msg = pendingInitialMessage;
    pendingInitialMessage = null;
    _launchMessageHandled = true;
    if (msg != null) {
      await handleMessage(context, msg, type: "frombackground");
    }
  }

  Future<bool> askPermission() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }

      if (Platform.isAndroid) {
        var status = await Permission.notification.status;

        if (status.isGranted) {
          return true;
        }

        if (status.isPermanentlyDenied || status.isRestricted) {
          return false;
        }

        status = await Permission.notification.request();

        return status.isGranted;
      }

      if (Platform.isIOS) {
        final settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          announcement: true,
          carPlay: true,
          criticalAlert: true,
          provisional: true,
        );

        return settings.authorizationStatus == AuthorizationStatus.authorized ||
            settings.authorizationStatus == AuthorizationStatus.provisional;
      }

      return false;
    } catch (e) {
      AppLog.d('Notification permission error: $e');
      return false;
    }
  }

  static AndroidNotificationChannel _walkieLiveChannel(AppLocalizations l) =>
      AndroidNotificationChannel(
        'walkie_talkie_live_channel_v3',
        l.notif_channelWalkieLiveName,
        description: l.notif_channelWalkieLiveDesc,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        sound:
            const RawResourceAndroidNotificationSound('recieve_notification'),
      );

  static AndroidNotificationChannel _highImportanceChannel(
          AppLocalizations l) =>
      AndroidNotificationChannel(
        'high_importance_channel',
        l.notif_channelHighImportanceName,
        description: l.notif_channelHighImportanceDesc,
        importance: Importance.max,
        sound:
            const RawResourceAndroidNotificationSound('recieve_notification'),
      );

  /// Re-creates the app's existing Android notification channels with the
  /// same ids and the names/descriptions in the current app language, so the
  /// names in system settings follow the language. Android keeps the user's
  /// channel settings (importance, sound) and only updates name/description.
  /// Only channels that already exist are touched. Call after a language
  /// change. No-op on iOS.
  static Future<void> refreshChannelNames() async {
    if (!Platform.isAndroid) return;
    try {
      final l = appL10n;
      final androidPlugin = FlutterLocalNotificationsPlugin()
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return;
      final existing = await androidPlugin.getNotificationChannels() ??
          const <AndroidNotificationChannel>[];
      final existingIds = existing.map((c) => c.id).toSet();
      final channels = <AndroidNotificationChannel>[
        _walkieLiveChannel(l),
        _highImportanceChannel(l),
        AndroidNotificationChannel(
          'call_channel',
          'Call Notifications',
          description: 'Incoming and missed call notifications',
          importance: Importance.max,
        ),
        AndroidNotificationChannel(
          'walkie_call_channel',
          l.notif_channelWalkieCallsName,
          description: l.notif_channelWalkieCallsDesc,
          importance: Importance.max,
        ),
        AndroidNotificationChannel(
          'walkie_talkie_live_channel',
          l.notif_channelWalkieAudioName,
          description: l.notif_channelWalkieAudioDesc,
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
        AndroidNotificationChannel(
          'group_walkie_channel',
          l.notif_channelWalkieName,
          description: l.notif_channelWalkieDesc,
          importance: Importance.high,
        ),
      ];
      for (final c in channels) {
        if (existingIds.contains(c.id)) {
          await androidPlugin.createNotificationChannel(c);
        }
      }
    } catch (e) {
      AppLog.d('refreshChannelNames failed: $e');
    }
  }

  Future<void> initialized() async {
    getDeviceTokenToSendNotification();

    const androidinitializeSetting =
        AndroidInitializationSettings("@mipmap/ic_launcher");
    final iosinitializeSetting = createDarwinSettings();
    final initializationSetting = InitializationSettings(
      android: androidinitializeSetting,
      iOS: iosinitializeSetting,
    );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSetting,
      onDidReceiveNotificationResponse: onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final AndroidNotificationChannel walkieChannel =
        _walkieLiveChannel(appL10n);

    final AndroidNotificationChannel highImportanceChannel =
        _highImportanceChannel(appL10n);

    final androidPlugin =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(walkieChannel);
    await androidPlugin?.createNotificationChannel(highImportanceChannel);
    await ChatNotificationManager.ensureChannels(
        flutterLocalNotificationsPlugin);
    _localPluginInitialized = true;

    const AndroidNotificationChannel walkieHeadsUpChannel =
        AndroidNotificationChannel(
      'fg_tracker_walkie_heads_up_channel_v7',
      'Walkie-Talkie Active Channels',
      description: 'Walkie Talkie Active Speaker Notifications',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      sound: RawResourceAndroidNotificationSound('walkie_talkie_ringtone'),
    );
    await androidPlugin?.createNotificationChannel(walkieHeadsUpChannel);

    const AndroidNotificationChannel safeZoneAlertsChannel =
        AndroidNotificationChannel(
      'safe_zone_alerts_channel_v2',
      'Safe Zone & Safe Route Alerts',
      description: 'Real-time Safe Zone and Safe Route alerts & assignments',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      sound: RawResourceAndroidNotificationSound('recieve_notification'),
    );
    await androidPlugin?.createNotificationChannel(safeZoneAlertsChannel);
    const AndroidNotificationChannel safeOutOfZoneChannel =
        AndroidNotificationChannel(
      'safe_out_of_zone_channel_v2',
      'Safe Zone Out-of-Zone Alerts',
      description: 'Custom alert sound when member steps outside Safe Zone',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      sound: RawResourceAndroidNotificationSound('out_of_zone'),
    );
    await androidPlugin?.createNotificationChannel(safeOutOfZoneChannel);
    const AndroidNotificationChannel safeSosAlertChannel =
        AndroidNotificationChannel(
      'safe_sos_alert_channel_v2',
      'Safe SOS Emergency Alerts',
      description: 'Custom emergency sound when member triggers SOS',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      sound: RawResourceAndroidNotificationSound('sos_alert'),
    );
    await androidPlugin?.createNotificationChannel(safeSosAlertChannel);
    const AndroidNotificationChannel safeZoneSilentChannel =
        AndroidNotificationChannel(
      'safe_zone_alerts_silent_channel_v2',
      'Safe Zone Silent Alerts',
      description: 'Safe Zone alerts with sound turned off',
      importance: Importance.defaultImportance,
      playSound: false,
      enableVibration: true,
    );
    await androidPlugin?.createNotificationChannel(safeZoneSilentChannel);
    try {
      await androidPlugin
          ?.deleteNotificationChannel('fg_tracker_walkie_heads_up_channel_v6');
      await androidPlugin?.deleteNotificationChannel('walkie_call_channel');
      await androidPlugin?.deleteNotificationChannel('walkie_talkie_channel');
    } catch (_) {}

    final launchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      final response = launchDetails?.notificationResponse;
      final action = (response?.actionId ?? '').toUpperCase();
      if (response != null &&
          (action == walkieCancelActionId ||
              action == walkieDeclineActionId ||
              action.contains('CANCEL') ||
              action.contains('DECLINE') ||
              action.contains('REJECT'))) {
        // User cancelled from terminated state; skip opening
      } else if (response?.payload != null && response!.payload!.isNotEmpty) {
        try {
          final data = jsonDecode(response.payload!);
          final isWalkie = isWalkieNotificationPayload(data);

          if (isWalkie) {
            final normalizedWalkie = normalizeNotificationData(
                Map<String, dynamic>.from(data as Map));
            WalkieLaunchTracker.fromWalkieCall = true;
            log("🔔 [initNotificationServices] App launched from Walkie notification -> queueing for HomeScreen");
            pendingInitialMessage = RemoteMessage(data: normalizedWalkie);
            _launchMessageHandled = false;
          } else {
            pendingInitialMessage = RemoteMessage(
              data: normalizeNotificationData(
                  Map<String, dynamic>.from(data as Map)),
            );
            _launchMessageHandled = false;
          }
        } catch (_) {}
      }
    }

    final initMsg = await FirebaseMessaging.instance.getInitialMessage();
    if (initMsg != null) {
      AppLog.d(
          "🔔 [NOTIF_CLICK][getInitialMessage] Terminated FCM launch data=${initMsg.data}");
      pendingInitialMessage = initMsg;
    }

    if (Platform.isIOS) {
      WalkieLiveActivityService.instance.init();
      String? lastIosTapKey;
      int lastIosTapMs = 0;
      const tapChannel = MethodChannel('fgtracker/notification_tap');
      Future<void> handleIosTapMap(Map<String, dynamic> raw) async {
        final iosAction = raw['_iosAction']?.toString().toUpperCase() ?? '';
        if (iosAction == 'SAFE_ACCEPT' || iosAction == 'SAFE_REJECT') {
          final refId =
              int.tryParse((raw['referenceId'] ?? '0').toString()) ?? 0;
          final isZone =
              (raw['category'] ?? raw['alertCategory'] ?? 'safe_zone')
                      .toString() !=
                  'safe_route';
          if (refId > 0) {
            final resp = iosAction == 'SAFE_ACCEPT' ? 'accept' : 'reject';
            try {
              if (isZone) {
                await SafeModuleRepo.respondToSafeZone(refId, resp);
              } else {
                await SafeModuleRepo.respondToSafeRoute(refId, resp);
              }
            } catch (_) {}
          }
          if (iosAction == 'SAFE_REJECT') return;
        }

        final tapKey =
            '${raw['screen_name'] ?? raw['module'] ?? ''}_${raw['chatId'] ?? raw['groupId'] ?? raw['referenceId'] ?? raw['notificationId'] ?? ''}';
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (lastIosTapKey == tapKey && nowMs - lastIosTapMs < 2000) {
          return;
        }
        lastIosTapKey = tapKey;
        lastIosTapMs = nowMs;

        final route = Get.currentRoute;
        final normalized = normalizeNotificationData(raw);
        final isWalkie = isWalkieNotificationPayload(normalized);
        AppLog.d(
            "🔔 [NOTIF_CLICK][handleIosTapMap] route=$route, isWalkie=$isWalkie, data=$normalized");
        if (!isWalkie && _isBootOrAuthRoute(route)) {
          pendingInitialMessage = RemoteMessage(data: normalized);
          _launchMessageHandled = false;
          return;
        }
        final ctx =
            ContextUtility.navigatorkey.currentState?.context ?? Get.context;
        if (ctx != null) {
          await handleMessage(
            ctx,
            RemoteMessage(data: normalized),
            type: "frombackground",
          );
        } else {
          pendingInitialMessage = RemoteMessage(data: normalized);
          _launchMessageHandled = false;
        }
      }

      tapChannel.setMethodCallHandler((call) async {
        if (call.method == 'onIosNotificationTap' && call.arguments is Map) {
          final raw = Map<String, dynamic>.from(
            (call.arguments as Map).map(
              (k, v) => MapEntry(k.toString(), v),
            ),
          );
          await handleIosTapMap(raw);
        }
      });

      // Consume any cold-start tap captured before Flutter finished booting
      tapChannel
          .invokeMethod<dynamic>('getInitialNotificationTap')
          .then((res) async {
        if (res is Map) {
          final raw = Map<String, dynamic>.from(
            res.map((k, v) => MapEntry(k.toString(), v)),
          );
          await handleIosTapMap(raw);
        }
      }).catchError((_) {});
    }

    WalkieCustomNotification.initialize();
    WalkieCustomNotification.setActionListener((data) {
      log("🔔 [WalkieCustomNotification] Action received: $data");
      final action = data['action']?.toString();
      final groupId = data['groupId']?.toString() ?? '';
      final groupName = data['groupName']?.toString() ?? 'Walkie-Talkie';
      final speakerName =
          data['speakerName']?.toString() ?? appL10n.walkie_someone;

      if (action == 'accept' && groupId.isNotEmpty) {
        navigateToWalkieScreen(
          groupId: groupId,
          groupName: groupName,
          speakerName: speakerName,
        );
      } else if (action == 'cancel' && groupId.isNotEmpty) {
        if (Platform.isIOS) {
          WalkieLiveActivityService.instance.stop(groupId);
        }
        final myId = GroupWalkieService.instance.selfUserId ??
            Global.storageServices.get(PrefConst.userId)?.toString() ??
            '';
        final myName =
            Global.storageServices.get(PrefConst.userName)?.toString() ??
                'A member';
        GroupWalkieService.instance.socket?.emit('decline_walkie_invite', {
          'groupId': groupId,
          'userId': myId,
          'userName': myName,
          'name': myName,
        });
        GroupWalkieService.instance.socket?.emit('walkie_invite_declined', {
          'groupId': groupId,
          'userId': myId,
          'userName': myName,
          'name': myName,
        });
      }
    });

    WalkieCustomNotification.getInitialAction().then((data) {
      if (data != null) {
        log("🔔 [WalkieCustomNotification] Initial action: $data");
        final action = data['action']?.toString();
        final groupId = data['groupId']?.toString() ?? '';
        final groupName = data['groupName']?.toString() ?? 'Walkie-Talkie';
        final speakerName =
            data['speakerName']?.toString() ?? appL10n.walkie_someone;

        if (action == 'accept' && groupId.isNotEmpty) {
          WalkieLaunchTracker.fromWalkieCall = true;
          final walkieData = <String, dynamic>{
            'screen_name': 'group_walkie',
            'module': 'walkie',
            'groupId': groupId,
            'groupName': groupName,
            'speakerName': speakerName,
          };
          if (_isBootOrAuthRoute(Get.currentRoute)) {
            pendingInitialMessage = RemoteMessage(data: walkieData);
            _launchMessageHandled = false;
          } else {
            navigateToWalkieScreen(
              groupId: groupId,
              groupName: groupName,
              speakerName: speakerName,
            );
          }
        }
      }
    });

    FirebaseMessaging.onMessage.listen((message) async {
      final data = message.data;
      if (data['type'] == 'FORCE_LOGOUT' ||
          data['screen_name'] == 'force_logout') {
        LogoutUser().handleForceLogout(
          message: message.notification?.body ??
              "Session expired. You logged in on another device.",
        );
        return;
      }

      final context =
          ContextUtility.navigatorkey.currentState?.overlay?.context;

      if (context == null) {
        AppLog.d("Context not ready, skipping UI actions");
        return;
      }

      if (Platform.isAndroid) {
        if (!_localPluginInitialized) {
          inItLocalNotification(context, message);
          _localPluginInitialized = true;
        }
        if (!_isChatNotificationForOpenChatOrSelf(data)) {
          showNotification(message);
        }
        handleMessage(context, message);
      } else {
        handleMessage(context, message);
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((event) async {
      final route = Get.currentRoute;
      final normalized =
          normalizeNotificationData(Map<String, dynamic>.from(event.data));
      final isWalkie = isWalkieNotificationPayload(normalized);
      AppLog.d(
          "🔔 [NOTIF_CLICK][onMessageOpenedApp] route=$route, isWalkie=$isWalkie, data=$normalized");
      if (!isWalkie && _isBootOrAuthRoute(route)) {
        AppLog.d(
            "⏳ [NOTIF_CLICK][onMessageOpenedApp] Queued into pendingInitialMessage (route=$route)");
        pendingInitialMessage = RemoteMessage(data: normalized);
        _launchMessageHandled = false;
        return;
      }
      final ctx =
          ContextUtility.navigatorkey.currentState?.context ?? Get.context;
      if (ctx != null) {
        handleMessage(ctx, RemoteMessage(data: normalized),
            type: "frombackground");
      } else {
        Future.delayed(const Duration(milliseconds: 300), () {
          final retryCtx =
              ContextUtility.navigatorkey.currentState?.context ?? Get.context;
          if (retryCtx != null) {
            handleMessage(retryCtx, RemoteMessage(data: normalized),
                type: "frombackground");
          } else {
            pendingInitialMessage = RemoteMessage(data: normalized);
            _launchMessageHandled = false;
          }
        });
      }
    });

    FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true, badge: true, sound: true);
  }

  static Future<String> getDeviceTokenToSendNotification() async {
    try {
      fcmToken =
          (await FirebaseMessaging.instance.getToken())?.toString() ?? "";
      return fcmToken;
    } catch (e) {
      AppLog.d("FCM token retrieval skipped/failed: $e");
      return "";
    }
  }

  Future<void> handleMessage(BuildContext context, RemoteMessage message,
      {String? type}) async {
    final data =
        normalizeNotificationData(Map<String, dynamic>.from(message.data));
    final module = resolveNotificationModule(data);
    final screen = (data['screen_name'] ??
            data['screenName'] ??
            data['screen'] ??
            data['parameter_screen_name'] ??
            '')
        .toString();
    final msgType = (data['type'] ?? '').toString();
    final upperType = msgType.toUpperCase();
    final chatType = (data['chatType'] ?? '').toString().toLowerCase();
    AppLog.d(
        "🔔 [NOTIF_CLICK][handleMessage] type=$type, module=$module, screen=$screen, msgType=$msgType, currentRoute=${Get.currentRoute}, data=$data");

    if (module == 'auth' ||
        upperType == 'FORCE_LOGOUT' ||
        screen == 'force_logout') {
      LogoutUser().handleForceLogout(
        message: message.notification?.body ??
            "Session expired. You logged in on another device.",
      );
      return;
    }
    if (type == "frombackground" || type == "recienvedmessage") {
      if (type == "frombackground" &&
          module != 'walkie' &&
          module != 'call' &&
          Get.isRegistered<PermissionGateService>()) {
        final gateRes = PermissionGateService.to.result.value;
        if (gateRes != null && !gateRes.allowsAccess) {
          pendingInitialMessage = message;
          _launchMessageHandled = false;
          Get.toNamed(Routes.permissionGate);
          return;
        }
      }

      if (module == 'group' ||
          screen == "MemberPage" ||
          screen == "memberScreen") {
        final gid =
            (data['groupId'] ?? data['group_id'] ?? '').toString().trim();
        if (gid.isNotEmpty && gid != 'null') {
          final args = {
            "groupId": gid,
            "groupName": data['groupName'] ?? data['group_name'],
            "isCreator": data['isCreator'],
            "isActive": data['isActive'],
          };
          if (Get.currentRoute == Routes.Memberscreen) {
            String? currentGid;
            if (Get.isRegistered<MemberController>()) {
              final mc = Get.find<MemberController>();
              currentGid = mc.arguments?['groupId']?.toString();
            }
            if (currentGid == gid) return;
            await Get.delete<MemberController>(force: true);
            Get.offNamed(
              Routes.Memberscreen,
              arguments: args,
              preventDuplicates: false,
            );
          } else {
            Get.toNamed(Routes.Memberscreen, arguments: args);
          }
        } else if (Get.currentRoute != Routes.GroupsList) {
          Get.toNamed(Routes.GroupsList);
        }
      } else if (module == 'chat' ||
          screen == "chatScreen" ||
          (upperType == "CHAT_MESSAGE" && chatType != "group")) {
        MemberData? memberData;
        try {
          if (data['memberData'] != null) {
            final raw = data['memberData'];
            memberData = MemberData.fromJson(
              raw is String ? jsonDecode(raw) : Map<String, dynamic>.from(raw),
            );
          }
        } catch (e) {
          AppLog.d("Invalid memberData format: $e");
        }
        final myId = Global.storageServices.get(PrefConst.userId)?.toString();
        String? candidatePeerId;
        for (final key in [
          'senderId',
          'otherUserId',
          'fromUserId',
          'peerUserId',
          'peerId',
          'userId',
          'callerId',
        ]) {
          final v = data[key]?.toString().trim();
          if (v != null && v.isNotEmpty && v != 'null' && v != myId) {
            candidatePeerId = v;
            break;
          }
        }
        final rawChatId = data['chatId'] ??
            data['conversationId'] ??
            data['privateChatId'] ??
            data['roomId'];
        if (memberData == null &&
            (candidatePeerId != null || rawChatId != null)) {
          final rawSenderPhone = (data['senderPhone'] ??
                  data['senderMobile'] ??
                  data['mobileNo'] ??
                  data['phone'])
              ?.toString();
          final rawSenderName = (data['senderName'] ??
                  data['otherUserName'] ??
                  data['name'] ??
                  data['title'])
              ?.toString();
          memberData = MemberData(
            userId:
                candidatePeerId != null ? int.tryParse(candidatePeerId) : null,
            name: ContactNameResolver.instance.resolve(
              phone: rawSenderPhone,
              dbName: rawSenderName,
            ),
            mobileNo: rawSenderPhone,
            profileImage: (data['senderAvatar'] ??
                    data['senderImage'] ??
                    data['profileImage'])
                ?.toString(),
            chatId: int.tryParse((rawChatId ?? '').toString()),
          );
        }
        if (memberData != null) {
          memberData.groupId = 0;
          final resolvedChatId = rawChatId ?? memberData.chatId;

          unawaited(ChatNotificationManager.clearForChat(
            isGroup: false,
            chatId: resolvedChatId,
            peerUserId: memberData.userId ?? candidatePeerId,
          ));

          // Works even when another private chat is already open.
          await ChatNavigation.openPrivateChat({
            "userData": memberData,
            "chatId": resolvedChatId,
            "groupName": "",
            "type": "chatScreen",
            "chatType": "private",
          });

          final notificationId =
              int.tryParse(data["notificationId"]?.toString() ?? "");
          if (notificationId != null) {
            unawaited(notificationCtr.markAsRead(notificationId));
          }
        } else if (Get.currentRoute != Routes.notificationScreen) {
          Get.toNamed(Routes.notificationScreen);
        }
      } else if (module == 'group_chat' ||
          screen == "groupChatScreen" ||
          (upperType == "CHAT_MESSAGE" && chatType == "group")) {
        final groupId = int.tryParse((data["groupId"] ??
                data["group_id"] ??
                data["chatId"] ??
                data["conversationId"] ??
                "")
            .toString());
        if (groupId != null && groupId > 0) {
          unawaited(ChatNotificationManager.clearForChat(
            isGroup: true,
            groupId: groupId,
          ));
          await ChatNavigation.openGroupChat({
            "groupId": groupId.toString(),
            "groupName":
                (data["groupName"] ?? data["group_name"] ?? "").toString(),
            "groupImage": (data["groupProfile"] ??
                    data["groupImage"] ??
                    data["group_image"] ??
                    "")
                .toString(),
          });
        } else if (Get.currentRoute != Routes.GroupsList) {
          Get.toNamed(Routes.GroupsList);
        }
        final notificationId =
            int.tryParse(data["notificationId"]?.toString() ?? "");
        if (notificationId != null) {
          unawaited(notificationCtr.markAsRead(notificationId));
        }
      } else if (module == 'attendance') {
        final pollId = int.tryParse((data['pollId'] ??
                data['poll_id'] ??
                data['attendanceId'] ??
                data['attendance_id'] ??
                '0')
            .toString());
        final groupId = int.tryParse(
            (data['groupId'] ?? data['group_id'] ?? '0').toString());
        if (pollId != null && pollId > 0) {
          Get.to(() => ViewAttendanceSheet(pollId: pollId));
        } else if (groupId != null && groupId > 0) {
          Get.to(() => AttendanceHistoryScreen(
                groupId: groupId,
                groupName:
                    (data['groupName'] ?? data['group_name'] ?? '').toString(),
              ));
        } else {
          Get.to(() => const AttendanceTrialDetailsScreen());
        }
        final notificationId =
            int.tryParse(data["notificationId"]?.toString() ?? "");
        if (notificationId != null) {
          await notificationCtr.markAsRead(notificationId);
        }
      } else if (module == 'safe' ||
          screen == 'safetyDashboard' ||
          msgType == 'safe-zone-assigned' ||
          msgType == 'safe-route-assigned') {
        final receiverId = data['receiverId']?.toString();
        final myId = Global.storageServices.get(PrefConst.userId)?.toString();
        if (receiverId != null &&
            receiverId.isNotEmpty &&
            myId != null &&
            myId.isNotEmpty &&
            receiverId != myId) {
          return;
        }
        if (type == "frombackground") {
          SafeNotificationOverlay.openSafeScreenFromTap(
            Map<String, dynamic>.from(data),
          );
          final notificationId =
              int.tryParse(data["notificationId"]?.toString() ?? "");
          if (notificationId != null) {
            await notificationCtr.markAsRead(notificationId);
          }
        } else {
          SafeNotificationOverlay.show(
            data: Map<String, dynamic>.from(data),
            title: message.notification?.title ??
                data['title']?.toString() ??
                'Safe Alert',
            body: message.notification?.body ?? data['body']?.toString() ?? '',
          );
        }
      } else if (screen == 'incomingCall') {
        if (CallStateTracker.isIncomingCallScreenOpen) return;

        // On iOS, native CallKit handles the incoming call screen (prevents double UI)
        if (Platform.isIOS) {
          AppLog.d(
              "⏭️ Suppressed in-app incomingCall screen on iOS (CallKit active)");
          return;
        }

        final dynamic rawCallData = message.data['callData'];
        final Map<String, dynamic> callMap = (rawCallData is String)
            ? (jsonDecode(rawCallData) as Map<String, dynamic>)
            : (rawCallData is Map
                ? Map<String, dynamic>.from(rawCallData)
                : <String, dynamic>{});

        final String notifCallId = (callMap['callId'] ??
                callMap['call_id'] ??
                message.data['callId'] ??
                '')
            .toString()
            .trim();
        final String notifSid = (callMap['sessionId'] ??
                callMap['session_id'] ??
                message.data['sessionId'] ??
                '')
            .toString()
            .trim();

        // If user is already on a live 1:1 call, route to call waiting
        if (Get.isRegistered<CallingController>()) {
          final live = Get.find<CallingController>();
          if (live.isCallLive) {
            AppLog.d("📞 User is already in call, showing call waiting banner");
            live.showWaitingCall(callMap);
            return;
          }
        }

        // Suppress in-app incoming full screen when CallKit already showed this call or on iOS to avoid dual incoming screens
        if (CallKitService.instance.isCallKitActive ||
            CallKitService.hasShownCall(
                sessionId: notifSid, callId: notifCallId) ||
            Platform.isIOS) {
          AppLog.d(
              "⏭️ Suppressed in-app 1:1 IncomingCallScreen (CallKit active or iOS)");
          return;
        }

        // If user is already in active group call, show cross-mode call waiting banner
        if (Get.isRegistered<GroupCallingController>()) {
          final groupLive = Get.find<GroupCallingController>();
          if (!groupLive.isClosed && groupLive.isCallLive) {
            AppLog.d(
                "📞 User is in active group call, showing call waiting banner");
            groupLive.showWaitingCall(callMap);
            return;
          }
        }

        final call = IncomingCallModel.fromMap(callMap);
        CallStateTracker.isIncomingCallScreenOpen = true;

        Get.toNamed(
          Routes.IncomingCallScreen,
          arguments: {"callDetail": call},
        );
      } else if (message.data['screen_name'] == 'groupCallNotify' ||
          message.data['screen_name'] == 'incomingGroupCall' ||
          message.data['screenName'] == 'incomingGroupCall' ||
          message.data['screen_name'] == 'group_call' ||
          message.data['screen'] == 'incomingGroupCall') {
        if (!GroupCallService.canAllowGroupCallScreen(message.data)) {
          AppLog.d(
              "Group calls currently disabled (Coming Soon), ignoring incoming notification");
          return;
        }
        FlutterRingtonePlayer().stop();
        if (CallStateTracker.isIncomingCallScreenOpen) return;
        if (CallKitService.instance.isCallKitActive) {
          AppLog.d(
              "⏭️ Suppressed in-app groupIncomingCall screen (CallKit active)");
          return;
        }

        // On iOS, native CallKit handles group incoming calls
        if (Platform.isIOS) {
          AppLog.d(
              "⏭️ Suppressed in-app groupIncomingCall screen on iOS (CallKit active)");
          return;
        }

        final rawCallData = message.data['callData'];
        Map<dynamic, dynamic> data = message.data;
        if (rawCallData is String && rawCallData.trim().isNotEmpty) {
          try {
            final decoded = jsonDecode(rawCallData);
            if (decoded is Map) data = decoded;
          } catch (_) {}
        } else if (rawCallData is Map) {
          data = rawCallData;
        }
        final String notifCallId =
            (data['callId'] ?? data['call_id'] ?? message.data['callId'] ?? '')
                .toString()
                .trim();
        final String notifSid = (data['sessionId'] ??
                data['session_id'] ??
                message.data['sessionId'] ??
                '')
            .toString()
            .trim();
        if (CallKitService.hasShownCall(
            sessionId: notifSid, callId: notifCallId)) {
          AppLog.d(
              "⏭️ Suppressed in-app groupIncomingCall screen (CallKit already shown)");
          return;
        }

        // If user is already in 1:1 call, show cross-mode waiting call banner
        if (Get.isRegistered<CallingController>()) {
          final live = Get.find<CallingController>();
          if (live.isCallLive) {
            AppLog.d(
                "📞 User in 1:1 call, showing waiting call banner for group call");
            live.showWaitingCall(
                Map<String, dynamic>.from(data)..['isGroup'] = true);
            return;
          }
        }
        if (Get.isRegistered<GroupCallingController>() &&
            Get.find<GroupCallingController>().isCallLive) {
          final gLive = Get.find<GroupCallingController>();
          AppLog.d(
              "📞 User already in group call, showing waiting call banner");
          gLive.showWaitingCall(
              Map<String, dynamic>.from(data)..['isGroup'] = true);
          return;
        }

        final bool isEscalated = GroupCallService.isEscalatedCallData(data) ||
            GroupCallService.isEscalatedCallData(message.data);

        CallStateTracker.isIncomingCallScreenOpen = true;
        Get.toNamed(
          Routes.groupIncomingCallScreen,
          arguments: {
            "callId":
                (data['callId'] ?? message.data['callId'] ?? "").toString(),
            "groupId":
                (data['groupId'] ?? message.data['groupId'] ?? "").toString(),
            "groupName":
                (data['groupName'] ?? message.data['groupName'] ?? "Group Call")
                    .toString(),
            "callerId":
                (data['callerId'] ?? message.data['callerId'] ?? "").toString(),
            "callerName":
                (data['callerName'] ?? message.data['callerName'] ?? "Someone")
                    .toString(),
            "callerPhone": (data['callerPhone'] ??
                    data['caller_phone'] ??
                    data['phone'] ??
                    message.data['callerPhone'] ??
                    "")
                .toString(),
            "groupProfile": data['callerProfileImage'] ??
                data['groupProfile'] ??
                message.data['callerProfileImage'],
            "callerProfileImage": data['callerProfileImage'] ??
                message.data['callerProfileImage'],
            "activeMemberCount": 1,
            "totalMemberCount": int.tryParse(
                  (data['totalGroupMember'] ??
                          data['totalMemberCount'] ??
                          message.data['totalGroupMember'] ??
                          '0')
                      .toString(),
                ) ??
                0,
            "isVideo": data['isVideo'] == true ||
                data['isVideo']?.toString().toLowerCase() == 'true' ||
                message.data['isVideo']?.toString().toLowerCase() == 'true',
            "isEscalated": isEscalated,
            "callType": isEscalated ? "escalated" : "incoming",
          },
        );
        final int? callNotifId = int.tryParse(
            (data['notificationId'] ?? message.data['notificationId'] ?? '')
                .toString());
        if (callNotifId != null) {
          flutterLocalNotificationsPlugin.cancel(callNotifId);
        }
      } else if (screen == "missedCall" ||
          screen == "missedGroupCall" ||
          upperType == "MISSED_CALL" ||
          upperType == "MISSED_GROUP_CALL" ||
          upperType.contains("MISSED") ||
          (module == 'call' &&
              screen != 'incomingCall' &&
              screen != 'incomingGroupCall' &&
              screen != 'groupCallNotify' &&
              screen != 'group_call' &&
              screen != 'scheduledCallReminder' &&
              screen != 'callEnded' &&
              screen != 'groupCallEnded' &&
              screen != 'callCancelled')) {
        if (Get.currentRoute != Routes.notificationScreen) {
          Get.toNamed(Routes.notificationScreen);
        } else if (Get.isRegistered<NotificationController>()) {
          Get.find<NotificationController>().refreshNotifications();
        }
        final notificationId = int.tryParse((data["notificationId"] ??
                data["notification_id"] ??
                message.data["notificationId"] ??
                message.data["notification_id"] ??
                "")
            .toString());
        if (notificationId != null) {
          try {
            await notificationCtr.markAsRead(notificationId);
          } catch (_) {}
        }
      } else if (module == 'sos' ||
          screen == "SOSScreen" ||
          screen == "sos" ||
          upperType == "SOS_ALERT") {
        if (Get.currentRoute != Routes.SOSScreen) {
          Get.toNamed(Routes.SOSScreen);
        }
      } else if (module == 'tracking' ||
          screen == "LocationTracking" ||
          screen == "trackingScreen") {
        final gid = (data['groupId'] ?? data['group_id'] ?? '').toString();
        final targetUserId = (data['targetUserId'] ??
                data['userId'] ??
                data['memberId'] ??
                data['senderId'] ??
                '')
            .toString();
        if (gid.isNotEmpty) {
          final args = {
            "groupId": gid,
            "groupName":
                (data['groupName'] ?? data['group_name'] ?? '').toString(),
            if (targetUserId.isNotEmpty && targetUserId != 'null')
              "targetUserId": targetUserId,
          };
          if (Get.currentRoute == Routes.LocationTracking) {
            Get.offNamed(
              Routes.LocationTracking,
              arguments: args,
              preventDuplicates: false,
            );
          } else {
            Get.toNamed(Routes.LocationTracking, arguments: args);
          }
        } else if (Get.currentRoute != Routes.Home_Screen) {
          Get.toNamed(Routes.Home_Screen);
        }
      } else if (screen == "scheduledCallReminder") {
        final ctx = Get.context ?? context;
        final gid = (message.data['groupId'] ?? '').toString();
        final gName = (message.data['groupName'] ?? '').toString();
        Future.delayed(const Duration(milliseconds: 250), () {
          final targetCtx =
              ContextUtility.navigatorkey.currentState?.context ?? ctx;
          showScheduleCallSheet(
            targetCtx,
            groupId: gid.isNotEmpty ? gid : null,
            groupName: gName.isNotEmpty ? gName : null,
          );
        });
      } else if (module == 'walkie') {
        final groupId = (message.data['groupId'] ??
                    message.data['group_id'] ??
                    message.data['id'])
                ?.toString() ??
            '';
        final groupName = (message.data['groupName'] ??
                    message.data['group_name'] ??
                    message.data['title'])
                ?.toString() ??
            'Walkie-Talkie';
        final speakerName = (message.data['speakerName'] ??
                    message.data['speaker_name'] ??
                    message.data['callerName'] ??
                    message.data['name'])
                ?.toString() ??
            appL10n.walkie_someone;
        final speakerImage = (message.data['speakerImage'] ??
                    message.data['speaker_image'] ??
                    message.data['speakerProfile'] ??
                    message.data['callerProfileImage'])
                ?.toString() ??
            '';
        final speakerId = (message.data['speakerId'] ??
                message.data['speaker_id'] ??
                message.data['adminId'] ??
                message.data['admin_id'] ??
                message.data['callerId'])
            ?.toString();
        final myId = GroupWalkieService.instance.selfUserId ??
            Global.storageServices.get(PrefConst.userId)?.toString();
        if (speakerId != null && myId != null && speakerId == myId) {
          return;
        }

        if (groupId.isNotEmpty) {
          if (type == "frombackground") {
            log("🔔 [handleMessage] Walkie notification opened from background -> navigating to walkie screen directly");
            WalkieLaunchTracker.fromWalkieCall = true;
            Future.delayed(const Duration(milliseconds: 300), () {
              navigateToWalkieScreen(
                groupId: groupId,
                groupName: groupName,
                speakerName: speakerName,
                speakerImage: speakerImage,
              );
            });
            return;
          }

          final currentGid = GroupWalkieService.instance.currentGroupId ??
              (Get.isRegistered<GroupWalkieController>()
                  ? Get.find<GroupWalkieController>().currentGroupId
                  : null);
          if (ActiveChatTracker.isViewingWalkie(groupId) ||
              (currentGid != null &&
                  currentGid.toString() == groupId.toString() &&
                  (Get.currentRoute == Routes.groupWalkieScreen ||
                      WalkieNotificationManager
                          .instance.isWalkieScreenActive.value))) {
            log("🔔 [handleMessage] User is actively in Walkie channel $groupId. Suppressing foreground notification.");
            return;
          }

          final rawJoinedCount = message.data['joinedMemberCount'] ??
              message.data['joinedCount'] ??
              message.data['activeMemberCount'] ??
              message.data['totalJoinedMembers'] ??
              message.data['membersJoined'];
          final int? joinedCount = rawJoinedCount != null
              ? int.tryParse(rawJoinedCount.toString())
              : null;

          final String? notifTitle =
              message.notification?.title ?? message.data['title']?.toString();
          final String? notifSubtitle =
              (message.data['type'] == 'WALKIE_ADMIN_ALERT' ||
                      message.data['alertType'] == 'admin_nudge')
                  ? (message.data['subtitle']?.toString() ??
                      message.data['message']?.toString() ??
                      message.notification?.body ??
                      "$speakerName (Admin) is calling you into the channel.")
                  : (message.notification?.body ??
                      message.data['body']?.toString());

          final dedupeKey =
              'walkie_invite_${groupId}_${speakerId ?? speakerName}';
          if (isDuplicateWalkieEvent(dedupeKey)) {
            log("🔔 [handleMessage] Duplicate Walkie event $dedupeKey suppressed");
            return;
          }

          Future.delayed(const Duration(milliseconds: 300), () {
            WalkieInviteDialog.show(
              groupId: groupId,
              groupName: groupName,
              speakerName: speakerName,
              speakerImage: speakerImage,
              title: notifTitle,
              subtitle: notifSubtitle,
              joinedCount: joinedCount,
            );
          });
        } else if (type == "frombackground") {
          Get.toNamed(Routes.WalkieGroupSelect);
        }
      } else if (type == "frombackground" &&
          screen != "callEnded" &&
          screen != "groupCallEnded" &&
          screen != "callCancelled") {
        Get.toNamed(Routes.notificationScreen);
        final notificationId =
            int.tryParse(data["notificationId"]?.toString() ?? "");
        if (notificationId != null) {
          await notificationCtr.markAsRead(notificationId);
        }
      }
    } else {
      if (screen == 'safetyDashboard' ||
          msgType == 'safe-zone-assigned' ||
          msgType == 'safe-route-assigned') {
        final receiverId = data['receiverId']?.toString();
        final myId = Global.storageServices.get(PrefConst.userId)?.toString();
        if (receiverId != null &&
            receiverId.isNotEmpty &&
            myId != null &&
            myId.isNotEmpty &&
            receiverId != myId) {
          return;
        }
        final isForeground =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
        if (isForeground) {
          SafeNotificationOverlay.show(
            data: Map<String, dynamic>.from(data),
            title: message.notification?.title ??
                data['title']?.toString() ??
                'Safe Alert',
            body: message.notification?.body ?? data['body']?.toString() ?? '',
          );
        }
      }

      if (module == 'walkie') {
        final groupId = (message.data['groupId'] ??
                    message.data['group_id'] ??
                    message.data['id'])
                ?.toString() ??
            '';
        final groupName = (message.data['groupName'] ??
                    message.data['group_name'] ??
                    message.data['title'])
                ?.toString() ??
            'Walkie-Talkie';
        final speakerName = (message.data['speakerName'] ??
                    message.data['speaker_name'] ??
                    message.data['callerName'] ??
                    message.data['name'])
                ?.toString() ??
            appL10n.walkie_someone;
        final speakerImage = (message.data['speakerImage'] ??
                    message.data['speaker_image'] ??
                    message.data['speakerProfile'] ??
                    message.data['callerProfileImage'])
                ?.toString() ??
            '';
        final speakerId = (message.data['speakerId'] ??
                message.data['speaker_id'] ??
                message.data['adminId'] ??
                message.data['admin_id'] ??
                message.data['callerId'])
            ?.toString();
        final myId = GroupWalkieService.instance.selfUserId ??
            Global.storageServices.get(PrefConst.userId)?.toString();
        if (speakerId != null && myId != null && speakerId == myId) {
          return;
        }

        final rawJoinedCount = message.data['joinedMemberCount'] ??
            message.data['joinedCount'] ??
            message.data['activeMemberCount'] ??
            message.data['totalJoinedMembers'] ??
            message.data['membersJoined'];
        final int? joinedCount = rawJoinedCount != null
            ? int.tryParse(rawJoinedCount.toString())
            : null;

        final isForeground =
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
        if (!isForeground) {
          return;
        }

        final currentGid = GroupWalkieService.instance.currentGroupId ??
            (Get.isRegistered<GroupWalkieController>()
                ? Get.find<GroupWalkieController>().currentGroupId
                : null);
        if (ActiveChatTracker.isViewingWalkie(groupId) ||
            (currentGid != null &&
                currentGid.toString() == groupId.toString() &&
                (Get.currentRoute == Routes.groupWalkieScreen ||
                    WalkieNotificationManager
                        .instance.isWalkieScreenActive.value))) {
          log("🔔 [handleMessage] User is actively in Walkie channel $groupId. Suppressing notification.");
          return;
        }

        if (groupId.isNotEmpty &&
            !ActiveChatTracker.isViewingWalkie(groupId) &&
            (currentGid == null ||
                currentGid.toString() != groupId.toString()) &&
            Get.currentRoute != Routes.groupWalkieScreen &&
            !WalkieNotificationManager.instance.isWalkieScreenActive.value) {
          final dedupeKey =
              'walkie_invite_${groupId}_${speakerId ?? speakerName}';
          if (isDuplicateWalkieEvent(dedupeKey)) {
            log("🔔 [handleMessage] Duplicate Walkie event $dedupeKey suppressed");
            return;
          }

          final String? notifTitle =
              message.notification?.title ?? message.data['title']?.toString();
          final String? notifSubtitle =
              (message.data['type'] == 'WALKIE_ADMIN_ALERT' ||
                      message.data['alertType'] == 'admin_nudge')
                  ? (message.data['subtitle']?.toString() ??
                      message.data['message']?.toString() ??
                      message.notification?.body ??
                      "$speakerName (Admin) is calling you into the channel.")
                  : (message.notification?.body ??
                      message.data['body']?.toString());

          WalkieInviteDialog.show(
            groupId: groupId,
            groupName: groupName,
            speakerName: speakerName,
            speakerImage: speakerImage,
            title: notifTitle,
            subtitle: notifSubtitle,
            location: message.data['location']?.toString() ??
                message.data['area']?.toString(),
            joinedCount: joinedCount,
          );
        }
      }

      if (message.data['screen_name'] == 'incomingCall') {
        try {
          final callData = CallKitService.decodeCallData(
            message.data['callData'],
          );

          final callId = callData['callId'].toString();
          final remoteUserId =
              int.tryParse(callData['callerId'].toString()) ?? 0;

          if (socket != null && socket!.connected) {
            socket?.emit('CallingStatus', {
              'callId': callId,
              'remoteUserId': remoteUserId,
              'callingStatus': 'Ringing',
            });
          } else {
            await CallRepo.updateCallingStatus(
              callId: callId,
              callingStatus: 'Ringing',
              remoteUserId: remoteUserId,
            );
          }
        } catch (e) {
          log('Ringing status error: $e');
        }
      }

      if (message.data['screen_name'] == "incomingGroupCall") {
        try {
          final rawData = message.data['callData'];
          final Map<dynamic, dynamic> callData = rawData is String
              ? Map<dynamic, dynamic>.from(jsonDecode(rawData) as Map)
              : (rawData is Map
                  ? Map<dynamic, dynamic>.from(rawData)
                  : Map<dynamic, dynamic>.from(message.data));
          final originalCallId =
              (callData['callId'] ?? callData['call_id'] ?? '').toString();
          final callerUid =
              int.tryParse((callData['callerId'] ?? '').toString()) ?? 0;
          if (socket != null && socket!.connected) {
            socket?.emit("CallingStatus", {
              "callId": originalCallId,
              "remoteUserId": callerUid,
              "callingStatus": "Ringing",
            });
          } else {
            await CallRepo.updateCallingStatus(
              callId: originalCallId,
              callingStatus: 'Ringing',
              remoteUserId: callerUid,
            );
          }
        } catch (e) {
          log('Group calling status error: $e');
        }
      }

      if (screen == "missedCall") {
        try {
          final raw = data['callData'];
          final Map<dynamic, dynamic> callData = raw is String
              ? Map<dynamic, dynamic>.from(jsonDecode(raw) as Map)
              : (raw is Map ? Map<dynamic, dynamic>.from(raw) : data);
          final sessionId = (callData['session_id'] ??
                  callData['sessionId'] ??
                  data['session_id'] ??
                  data['sessionId'] ??
                  '')
              .toString();
          if (sessionId.isNotEmpty && sessionId != 'null') {
            callEnded(sessionId, type: "Notification-services");
          }
        } catch (_) {}
      } else if (screen == "missedGroupCall") {
        try {
          final sessionId =
              (data['session_id'] ?? data['sessionId'] ?? '').toString();
          if (sessionId.isNotEmpty && sessionId != 'null') {
            callEnded(sessionId, type: "Notification-services");
          }
        } catch (_) {}
        CallStateTracker.isIncomingCallScreenOpen = false;
        flutterLocalNotificationsPlugin.cancelAll();
      }
    }
  }
}
