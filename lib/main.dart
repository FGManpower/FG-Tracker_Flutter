import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Repositories/call_repo.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/call_kit_handlers.dart';
import 'package:fgtracker/app/modules/mediaStream/Services/call_permissions.dart';
import 'package:fgtracker/app/modules/mediaStream/Widget/call_permission_sheet.dart';
import 'package:fgtracker/app/modules/safe-kids/services/ShareUsageActivity.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:socket_io_client/socket_io_client.dart' show Socket;
import 'package:fgtracker/app/Data/Services/chat_message_cache.dart';
import 'package:fgtracker/app/Data/Services/app_cache.dart';
import 'package:fgtracker/app/Data/Services/scheduled_message_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Dashboard_Service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Group_Calling.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/app/Data/Services/screen_share_service.dart';
import 'package:fgtracker/app/modules/status/binding/status_binding.dart';
import 'package:fgtracker/features/language/fallback_localizations_delegate.dart';
import 'package:fgtracker/features/language/language_controller.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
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
import 'app/Data/Services/Socket/Socket_SignallingService.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Message_Services.dart';
import 'app/Data/Services/safe_kid_camera_manager.dart';
import 'app/modules/Notification/Controller/cubit/notification_count_cubit.dart';
import 'app/routes/app_pages.dart';
import 'app/modules/Track/Controller/SocketServices.dart';
import 'app/modules/Track/Controller/GroupTrackController.dart';
import 'app/modules/Track/Controller/LocationService.dart';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:fgtracker/l10n/l10n.dart';

Socket? get socket => SignallingService.instance.socket;
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  log("====Background-Bg===${message.data}");

  final d = message.data;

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
      await firebaseNotificationServices.cancelNotificationsExceptCamera();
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

  if (d['screen_name'] == "group_walkie" ||
      d['screenName'] == "group_walkie" ||
      d['screen_name'] == "groupWalkie" ||
      d['screen'] == "group_walkie" ||
      d['screen'] == "walkie") {
    try {
      await flutterLocalNotificationsPlugin.cancelAll();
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

  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
    FlutterError.onError = (FlutterErrorDetails details) {};
    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      return true;
    };
  }

  await Firebase.initializeApp();
  await Global.init();
  unawaited(ChatMessageCache.warmUp());
  unawaited(AppCache.warmUp());
  Get.put(ScheduledMessageService(), permanent: true);
  await Get.put(LanguageController(), permanent: true).load();
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  await firebaseNotificationServices().initialized();

  Get.put<PermissionGateService>(
    PermissionGateService(
      onNotificationGranted: () async {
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
  Get.put<NotificationMarkerService>(NotificationMarkerService(),
      permanent: true);
  FacebookAppEvents().setAutoLogAppEventsEnabled(true);
  await FacebookAppEvents().setAdvertiserIdCollectionEnabled(true);
  final shared = await SharedPreferences.getInstance();

  var userId = shared.get(PrefConst.userId);

  setupCallKitHandlers();
  CallPermissionUi.instance = const GetCallPermissionUi();

  if (userId != null) {
    SignallingService.instance.init(
      websocketUrl: ConstRes.socketUrl,
      selfCallerID: userId.toString(),
    );
    groupWalkieInitialize(userId);
    Socket_GroupCallService.instance.init(userId.toString());
    SocketDashboardService.instance.init();

    StatusBinding().dependencies();
  }
  ScreenShareForegroundService.init();

  FirebaseMessaging.onMessage.listen((m) {
    if (m.data['type'] == 'FORCE_LOGOUT' ||
        m.data['screen_name'] == 'force_logout') {
      LogoutUser().handleForceLogout(
        message: m.notification?.body ??
            "Session expired. You logged in on another device.",
      );
      return;
    }
    CallKitService.handlePush(m.data);
  });

  await CallKitService.instance.init();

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

Future<void> initializeUsageActivity() async {
  try {
    final timezone = await FlutterTimezone.getLocalTimezone();
    final packageInfo = await PackageInfo.fromPlatform();

    final String actualDeviceTimezone = timezone.identifier;
    final String actualAppVersion = packageInfo.version;

    await Shareusageactivity().initializeUsageData(
      deviceIanaTimezone: actualDeviceTimezone,
      fcmToken: Global.storageServices.get(PrefConst.DEVICE_ID).toString(),
      appVersion: actualAppVersion,
      groupIdOf: (group) {
        return int.tryParse('${group.id}');
      },
      isSharingEnabled: () async {
        return true;
      },
    );
  } catch (e) {
    debugPrint('initializeUsageActivity error: $e');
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

    WidgetsBinding.instance.addPostFrameCallback((_) {
      CallKitService.instance.markAppReady();
      AppShareService.instance.initIntake();
    });
    var userId = Global.storageServices.get(PrefConst.userId);
    if (Utility.isNotNullEmptyOrFalse(userId)) {
      initializeUsageActivity();
      print("initializeUsageActivity called");
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (Get.isRegistered<SafeKidCameraManager>()) {
      SafeKidCameraManager.instance.updateAppLifecycle(state);
    }

    if (state == AppLifecycleState.resumed) {
      CallKitService.instance.restoreActiveCalls();

      CallKitService.instance.markAppReady();

      if (Platform.isIOS) {
        AppShareService.instance.checkPendingOnResume();
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      try {
        if (Get.isRegistered<SocketMessageService>()) {
          SocketMessageService.instance.disconnectPrivateChatSocket();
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
              debugShowCheckedModeBanner: false,
              title: "FG Tracker",
              initialRoute: Routes.Splash,
              getPages: AppPages.routes,
              theme: ThemeData(
                appBarTheme: const AppBarTheme(
                  centerTitle: true,
                  backgroundColor: Colors.white,
                  iconTheme: IconThemeData(color: Colors.black),
                  actionsIconTheme: IconThemeData(color: Colors.black),
                  elevation: 0,
                ),
              ),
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
