import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/deep_Link/uniservices.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/call_kit_handlers.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_permissions.dart';
import 'package:fgtracker/app/modules/mediaStream/Widget/call_permission_sheet.dart';
import 'package:socket_io_client/socket_io_client.dart' show Socket;
import 'package:fgtracker/app/Data/Services/chat_message_cache.dart';
import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/app/Data/Services/app_cache.dart';
import 'package:fgtracker/app/Data/Services/scheduled_message_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/Data/Services/Socket/status_socket_service.dart';
import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/app/Data/Services/screen_share_service.dart';
import 'package:fgtracker/app/modules/status/binding/status_binding.dart';
import 'package:fgtracker/features/language/fallback_localizations_delegate.dart';
import 'package:fgtracker/features/language/language_controller.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart' hide Transition;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
import 'package:fgtracker/app/modules/home/Views/service_coach_mark_overlay.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app/Core/values/Context_Utility.dart';
import 'app/Core/values/global.dart';
import 'app/Core/values/logoutuser.dart';
import 'app/Data/Services/GroupCountService.dart';
import 'app/Data/Services/notification_marker_service.dart';
import 'app/Data/Services/NotificationServices.dart';
import 'app/Data/Services/chat_notification_manager.dart';
import 'app/Data/Services/contact_name_resolver.dart';
import 'app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Message_Services.dart';
import 'app/modules/Notification/Controller/cubit/notification_count_cubit.dart';
import 'app/routes/app_pages.dart';
import 'app/modules/Track/Controller/SocketServices.dart';
import 'app/modules/Track/Controller/GroupTrackController.dart';
import 'app/modules/Track/Controller/LocationService.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fgtracker/l10n/l10n.dart';

// Always the CURRENT call socket (it is re-created on login, BUG-CALL-02).
// Used by NotificationServices for the foreground "Ringing" status.
Socket? get socket => SignallingService.instance.socket;
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  log("====Background-Bg===${message.data}");

  final d = message.data;

  // Load persisted contact-name cache for background/terminated resolution.
  await ContactNameResolver.instance.ensureLoadedForBackground();

  if (d['type'] == 'FORCE_LOGOUT' || d['screen_name'] == 'force_logout') {
    try {
      log("FORCE_LOGOUT received in background handler. Clearing credentials...");
      final shared = await SharedPreferences.getInstance();
      final introDone = shared.getBool(PrefConst.introStatus) ?? true;
      final isDark = shared.getBool(PrefConst.isDarkMode);
      final appLanguage = shared.getString(PrefConst.appLanguage);
      await shared.clear();
      await shared.setBool(PrefConst.introStatus, introDone);
      if (isDark != null) {
        await shared.setBool(PrefConst.isDarkMode, isDark);
      }
      if (appLanguage != null) {
        await shared.setString(PrefConst.appLanguage, appLanguage);
      }
      await flutterLocalNotificationsPlugin.cancelAll();
      try {
        await AwesomeNotifications().cancelAll();
      } catch (_) {}
    } catch (e) {
      log("Error clearing storage on background FORCE_LOGOUT: $e");
    }
    return;
  }

  final handled = await CallKitService.handlePush(d);
  if (handled) {
    final screen = d['screen_name'];
    if (Platform.isAndroid &&
        (screen == 'incomingCall' || screen == 'incomingGroupCall')) {
      try {
        final cd = CallKitService.decodeCallData(d['callData']);
        await CallRepo.updateCallingStatus(
          callId: cd['callId'].toString(),
          callingStatus: 'Ringing',
          remoteUserId: int.tryParse(cd['callerId'].toString()) ?? 0,
        );
      } catch (e) {
        log('ringing status error: $e');
      }
    }
    return;
  }

  if (isWalkieNotificationPayload(d)) {
    try {
      await flutterLocalNotificationsPlugin.cancel(502);
    } catch (_) {}

    final rawJoinedCount = d['joinedMemberCount'] ??
        d['joinedCount'] ??
        d['activeMemberCount'] ??
        d['totalJoinedMembers'] ??
        d['membersJoined'];
    final int? joinedCount =
        rawJoinedCount != null ? int.tryParse(rawJoinedCount.toString()) : null;

    final groupId = (d['groupId'] ?? d['group_id'] ?? d['id'] ?? '').toString();
    final groupName =
        (d['groupName'] ?? d['group_name'] ?? d['title'] ?? 'Walkie-Talkie')
            .toString();
    final speakerName =
        (d['speakerName'] ?? d['speaker_name'] ?? d['name'] ?? 'Someone')
            .toString();
    final speakerImage =
        (d['speakerImage'] ?? d['speaker_image'] ?? '').toString();

    try {
      await firebaseNotificationServices.showWalkieNotification(
        groupId: groupId,
        groupName: groupName,
        speakerName: speakerName,
        speakerImage: speakerImage,
        joinedCount: joinedCount,
        extraData: Map<String, dynamic>.from(d),
      );
    } catch (e, st) {
      log("Error calling showWalkieNotification: $e\n$st");
    }
    return;
  }

  // Safe Zone & Safe Route alerts/assignments in background / terminated state on Android
  final bgModule = resolveNotificationModule(d);
  if (Platform.isAndroid && bgModule == 'safe') {
    try {
      await firebaseNotificationServices.showSafeModuleNotification(
        message,
        message.notification?.title ?? d['title']?.toString() ?? 'Safe Alert',
        message.notification?.body ?? d['body']?.toString() ?? '',
        isBackgroundIsolate: true,
      );
    } catch (e) {
      log("Error calling showSafeModuleNotification: $e");
    }
    return;
  }

  // Background / terminated private chat delivery acknowledgement (Android & iOS)
  if (ChatNotificationManager.isChatPayload(d)) {
    final chatType = d['chatType']?.toString().toLowerCase();
    final msgId = int.tryParse((d['messageId'] ?? d['id'] ?? '').toString());
    if (msgId != null && msgId > 0 && (chatType == 'private' || d['module'] == 'private_chat' || d['screen_name'] == 'chatScreen')) {
      try {
        final shared = await SharedPreferences.getInstance();
        final token = shared.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
        if (token != null && token.isNotEmpty) {
          final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
          final uri = Uri.parse('${ConstRes.aBaseUrl}private-chat/ack-delivered');
          final req = await client.postUrl(uri);
          req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
          req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
          req.write(jsonEncode({'messageIds': [msgId]}));
          await req.close().timeout(const Duration(seconds: 4));
          client.close();
        }
      } catch (e) {
        log("Background delivery ack error: $e");
      }
    }
  }

  // WhatsApp-style background / terminated chat notifications on Android
  if (Platform.isAndroid && ChatNotificationManager.isChatPayload(d)) {
    await ChatNotificationManager.handleIncomingPush(
      Map<String, dynamic>.from(d),
      fallbackTitle: message.notification?.title ?? d['title']?.toString(),
      fallbackBody: message.notification?.body ?? d['body']?.toString(),
      isBackgroundIsolate: true,
    );
  }
}

@pragma('vm:entry-point')
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // In production (Release mode), silence all debugPrint outputs for maximum performance and security
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
    FlutterError.onError = (FlutterErrorDetails details) {
      // Discard verbose stack traces in release mode
    };
  }
  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    if (kReleaseMode) return true;
    // socket_io_client can throw WebSocketConnectionClosed asynchronously on teardown.
    if (error.toString().contains('WebSocketConnectionClosed')) {
      return true;
    }
    return false;
  };

  await Firebase.initializeApp();
  await Global.init();
  // Chat screen cache: open it now (background) so the first chat after a
  // cold start shows its saved messages at once (doc 01 §12).
  unawaited(ChatMessageCache.warmUp());
  // Same for the other cached screens (doc 07).
  unawaited(AppCache.warmUp());
  unawaited(AppDataSettings.load());
  // Single-chat scheduled messages: resume timers / send due messages on open.
  Get.put(ScheduledMessageService(), permanent: true);
  // App language saved on this phone ("app_language"); applied by
  // GetMaterialApp below and changed via Get.updateLocale.
  await Get.put(LanguageController(), permanent: true).load();
  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  await firebaseNotificationServices().initialized();

  // Compulsory permissions gate (Location Always + Notification). Flags are
  // prefetched from Remote Config while the splash animates.
  Get.put<PermissionGateService>(
    PermissionGateService(
      onNotificationGranted: () async {
        // Token is unchanged by the permission, but refresh the cached copy
        // (and APNs on iOS) so it is ready the moment notifications work.
        await firebaseNotificationServices.getDeviceTokenToSendNotification();
        if (GetPlatform.isIOS) {
          await FirebaseMessaging.instance.getAPNSToken();
        }
      },
    ),
    permanent: true,
  );
  unawaited(PermissionGateService.to.loadFlags());

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  Get.put<GroupTrackingController>(GroupTrackingController());
  Get.put<LocationService>(LocationService());
  Get.put<SocketService>(SocketService());
  Get.put<GroupCountService>(GroupCountService(), permanent: true);
  Get.put<NotificationMarkerService>(NotificationMarkerService(), permanent: true);
  if (!kIsWeb) {
    FacebookAppEvents().setAutoLogAppEventsEnabled(true);
    await FacebookAppEvents().setAdvertiserIdCollectionEnabled(true);
  }
  final shared = await SharedPreferences.getInstance();
  await shared.setString(
    'native_api_base_url',
    ConstRes.aBaseUrl.replaceAll(RegExp(r'/+$'), ''),
  );

  var userId = shared.get(PrefConst.userId);

  if (!kIsWeb) {
    setupCallKitHandlers();
  }
  // Permission sheets for calls (doc 02, Phase 2).
  CallPermissionUi.instance = const GetCallPermissionUi();

  if (userId != null) {
    SignallingService.instance.init(
      websocketUrl: ConstRes.socketUrl,
      selfCallerID: userId.toString(),
    );
    groupWalkieInitialize(userId);
    Socket_GroupCallService.instance.init(userId.toString());
    SocketDashboardService.instance.init();
    SocketMessageService.instance.initPrivateChatListSocket(
      ConstRes.socketUrl,
      userId: userId.toString(),
    );

    StatusBinding().dependencies();
    unawaited(ContactNameResolver.instance.init());
  }
  if (!kIsWeb) {
    ScreenShareForegroundService.init();
  }

  FirebaseMessaging.onMessage.listen((m) {
    if (m.data['type'] == 'FORCE_LOGOUT' ||
        m.data['screen_name'] == 'force_logout') {
      LogoutUser().handleForceLogout(
        message: m.notification?.body ??
            "Session expired. You logged in on another device.",
      );
      return;
    }
    if (!kIsWeb) {
      CallKitService.handlePush(m.data);
    }
  });

  if (!kIsWeb) {
    await CallKitService.instance.init();
  }

  runApp(const MyApp());
}

groupWalkieInitialize(userId) async {
  if (userId != null) {
    await GroupWalkieService.instance.init(
      websocketUrl: ConstRes.socketUrl,
      selfUserId: userId,
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    if (!kIsWeb && CallKitService.instance.pendingAccept != null) {
      // Run right after GetMaterialApp mounts its Navigator (works even when
      // iPhone is locked and addPostFrameCallback is delayed).
      Future<void>.microtask(() {
        if (mounted) CallKitService.instance.markAppReady();
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!kIsWeb) {
        CallKitService.instance.markAppReady();
        AppShareService.instance.initIntake();
        UniServices.init();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (kIsWeb) return;
    if (state == AppLifecycleState.resumed) {
      // Drop ringing UIs whose call already ended while we were suspended.
      CallKitService.instance.restoreActiveCalls();

      // Also consume pending accept if app comes back to foreground after
      // user accepted from notification while app was backgrounded.
      CallKitService.instance.markAppReady();

      if (Platform.isIOS) {
        AppShareService.instance.checkPendingOnResume();
      }

      // Reconnect non-essential sockets that were suspended in background.
      try {
        final uid = Global.storageServices.get(PrefConst.userId);
        if (uid != null && uid.toString().isNotEmpty && uid.toString() != 'null') {
          if (Get.isRegistered<StatusSocketService>()) {
            final statusSock = Get.find<StatusSocketService>();
            if (!statusSock.isConnected.value) {
              statusSock.connect();
            }
          }
          final walkie = GroupWalkieService.instance;
          if (walkie.socket != null && walkie.socket!.disconnected) {
            walkie.socket!.connect();
          }
          SocketMessageService.instance.initPrivateChatListSocket(
            ConstRes.socketUrl,
            userId: uid.toString(),
          );
          unawaited(
            ContactNameResolver.instance.refresh(
              force: true,
              requestPermission: false,
            ),
          );
        }
      } catch (_) {}
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // User is no longer actively using the mobile device - disconnect chat socket so peers see offline/last-seen
      try {
        if (Get.isRegistered<SocketMessageService>()) {
          SocketMessageService.instance.disconnectPrivateChatSocket();
          SocketMessageService.instance.disconnectPrivateChatListSocket();
        }
      } catch (_) {}
      // Suspend idle dashboard, status, and walkie sockets to save battery & radio wakeups.
      try {
        if (Get.isRegistered<SocketDashboardService>()) {
          SocketDashboardService.instance.disconnect();
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<StatusSocketService>()) {
          Get.find<StatusSocketService>().disconnect();
        }
      } catch (_) {}
      try {
        final walkie = GroupWalkieService.instance;
        if (walkie.currentGroupId == null && walkie.socket?.connected == true) {
          walkie.socket?.disconnect();
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<NotificationCountCubit>(
          create: (context) => NotificationCountCubit(),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.0)),
          child: Obx(
            () => GetMaterialApp(
              navigatorKey: ContextUtility.navigatorkey,
              navigatorObservers: [appRouteObserver],
              debugShowCheckedModeBanner: false,
              title: "FG Tracker",
              initialRoute: Routes.Splash,
              getPages: AppPages.routes,
              defaultTransition: Transition.cupertino,
              transitionDuration: const Duration(milliseconds: 320),
              onInit: () {
                // Keep route curves linear so CupertinoPageTransition uses its
                // native Curves.fastEaseInToSlowEaseOut / linearToEaseOut
                // easing without double-curving.
                Get.rootController.defaultTransitionCurve = Curves.linear;
              },
              theme: ThemeData(
                pageTransitionsTheme: const PageTransitionsTheme(
                  builders: <TargetPlatform, PageTransitionsBuilder>{
                    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
                    TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
                  },
                ),
                appBarTheme: const AppBarTheme(
                  centerTitle: true,
                  backgroundColor: Colors.white,
                  iconTheme: IconThemeData(color: Colors.black),
                  actionsIconTheme: IconThemeData(color: Colors.black),
                  elevation: 0,
                ),
              ),
              // The saved language always wins over the phone's language.
              // Null until the user picks one, so behaviour is unchanged.
              locale: LanguageController.to.appLocale,
              fallbackLocale: const Locale('en'),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                RtlWidgetsLocalizationsDelegate(),
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                FallbackMaterialLocalizationsDelegate(),
                FallbackCupertinoLocalizationsDelegate(),
              ],
              supportedLocales: [
                ...kAppLanguages.map((o) => o.locale),
                // Kept from before so existing behaviour does not change.
                const Locale('en', 'US'),
                const Locale('hi', 'IN'),
                const Locale('ur', 'PK'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
