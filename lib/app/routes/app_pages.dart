import 'package:fgtracker/app/modules/Application/splashscreen.dart';
import 'package:fgtracker/app/modules/safe-kids/Bindings/child_binding.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Child/PrivacyConsentScreen.dart';
import 'package:fgtracker/features/language/language_controller.dart';
import 'package:fgtracker/features/language/language_screen.dart';
import 'package:fgtracker/app/modules/Group/Bindings/Member_binding.dart';
import 'package:fgtracker/app/modules/Group/Bindings/QRScan_Binding.dart';
import 'package:fgtracker/app/modules/Group/Views/MemberScreen.dart';
import 'package:fgtracker/app/modules/IntroScreen/IntroScreen.dart';
import 'package:fgtracker/app/modules/Messages/Bindings/Chat_binding.dart';
import 'package:fgtracker/app/modules/Messages/Bindings/video_binding.dart';
import 'package:fgtracker/app/modules/Messages/Views/DocumentViewerScreen.dart';
import 'package:fgtracker/app/modules/Messages/Views/Group/GroupChatScreen.dart';
import 'package:fgtracker/app/modules/Messages/Views/cameraScreen.dart';
import 'package:fgtracker/app/modules/Messages/Views/Group/groups_list_screen.dart';
import 'package:fgtracker/app/modules/Messages/Views/videoPlayerScreen.dart';
import 'package:fgtracker/app/modules/Notification/Views/Notification.dart';
import 'package:fgtracker/app/modules/Track/Bindings/track_binding.dart';
import 'package:fgtracker/app/modules/auth/Bindings/auth_binding.dart';
import 'package:fgtracker/app/modules/auth/Views/Otp_Screen.dart';
import 'package:fgtracker/app/modules/auth/Views/login_Page.dart';
import 'package:fgtracker/app/modules/auth/Views/registration_screen.dart';
import 'package:fgtracker/app/modules/home/Views/AboutUs.dart';
import 'package:fgtracker/app/modules/home/Views/settings_screen.dart';
import 'package:fgtracker/app/modules/Legal/Views/legal_document_screen.dart';
import 'package:fgtracker/app/modules/Legal/Views/legal_screen.dart';
import 'package:fgtracker/app/modules/home/Views/home_screen.dart';
import 'package:fgtracker/app/modules/mediaStream/Bindings/call_binding.dart';
import 'package:fgtracker/app/modules/mediaStream/Views/calling_screen.dart';
import 'package:get/get.dart';
import '../modules/Group/Views/QRScanScreen.dart';
import '../modules/Messages/Bindings/ForwardMessageBinding.dart';
import '../modules/Messages/Views/Chat_Screen.dart';
import '../modules/Messages/Views/ForwardMessageScreen.dart';
import '../modules/Safe_Zone/views/safety_dashboard_view.dart';
// import 'package:fgtracker/features/safety/coming_soon/safety_coming_soon_map_screen.dart';
import '../modules/Track/Views/Tracking_screen.dart';
import '../modules/Walkie-talkie/Views/walkie_group_select_screen.dart';
import '../modules/Walkie-talkie/Views/walkie_talkie_trial_details.dart';
import '../modules/Walkie-talkie/Views/walkie_talkie_plan_details.dart';
import '../modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import '../modules/Walkie-talkie/Views/walkie_order_summary_screen.dart';
import '../modules/Walkie-talkie/Binding/walkie_order_summary_binding.dart';
import '../modules/Track/Views/Search_Members.dart';
import '../modules/Track/Views/GroupTrackLocationScreen.dart';
import '../modules/Walkie-talkie/Views/WalkieTalkieScreen.dart';

import '../Data/Services/PermissionGate/permission_gate_middleware.dart';
import '../modules/PermissionGate/permission_gate_binding.dart';
import '../modules/PermissionGate/permission_gate_screen.dart';
import '../modules/ForceUpdate/Binding/force_update_binding.dart';
import '../modules/ForceUpdate/Views/force_update_screen.dart';
import '../modules/home/Bindings/permission_setup_binding.dart';
import '../modules/home/Views/LiveStatus/components/total_groups.dart';
import '../modules/home/Views/permission_setup_screen.dart';
import '../modules/mediaStream/Bindings/group_call_binding.dart';
import '../modules/mediaStream/Bindings/group_incoming_call_binding.dart';
import '../modules/mediaStream/Views/Group/group_calling_screen.dart';
import '../modules/mediaStream/Views/Group/group_incoming_call_screen.dart';
import '../modules/OtpCharges/Binding/otp_charges_binding.dart';
import '../modules/OtpCharges/Views/otp_charges_view.dart';
import '../modules/PackagePricing/Binding/package_pricing_binding.dart';
import '../modules/PackagePricing/Views/package_list_view.dart';
import '../modules/safe-kids/Bindings/parent_dashboard_binding.dart';
import '../modules/safe-kids/Bindings/safe_kids_child_dashboard_binding.dart';
import '../modules/safe-kids/views/Child/childDashboard.dart';
import '../modules/safe-kids/views/Parent/SafeKidBindingScreen.dart';
import '../modules/safe-kids/views/Parent/parent_dashboard.dart';
import '../modules/sos/SosBinding.dart';
import '../modules/sos/sos_screen.dart';

import '../modules/mediaStream/Views/incoming_call_screen.dart';
part 'app_routes.dart';

class AppPages {
  AppPages._();

  static const INITIAL = Routes.Splash;

  /// Every non-exempt page gets [PermissionGateMiddleware].
  static final routes = PermissionGateMiddleware.guard(_routes);

  static final List<GetPage> _routes = [
    GetPage(
      name: _Paths.Splash,
      page: () => Splashscreen(),
      binding: Auth_Binding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.Intro,
      page: () => IntroScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.Login,
      page: () => LoginPage(),
      binding: Auth_Binding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.Register,
      page: () => RegistrationScreen(),
      binding: Registeration_Binding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.Home_Screen,
      page: () => HomeScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.OTPScreen,
      page: () => OTPScreen(),
      transition: Transition.rightToLeft,
      binding: OtpBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.AboutUs,
      page: () => AboutUs(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.Legal,
      page: () => const LegalScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: _Paths.LegalDocument,
      page: () => const LegalDocumentScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: _Paths.SearchMembers,
      page: () => SearchMembers(),
      transition: Transition.rightToLeft,
      binding: SearchMember_Binding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: _Paths.Memberscreen,
      page: () => MemberscreenScreen(),
      transition: Transition.rightToLeft,
      binding: MemberBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.chatScreen,
      page: () => ChatScreen(),
      transition: Transition.rightToLeft,
      binding: ChatBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: _Paths.forwardMessageScreen,
      page: () => const ForwardMessageScreen(),
      binding: ForwardMessageBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: _Paths.groupChatScreen,
      page: () => GroupChatScreen(),
      transition: Transition.rightToLeft,
      binding: GroupChatBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.LocationTracking,
      page: () => GroupLocationTrackingPage(),
      transition: Transition.rightToLeft,
      binding: LocationTracking_Binding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.QRScanScreen,
      page: () => QRScanScreen(),
      transition: Transition.rightToLeft,
      binding: QrScanBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.callScreen,
      page: () => CallingScreen(),
      transition: Transition.fadeIn,
      binding: StreamBinding(),
      transitionDuration: const Duration(milliseconds: 250),
    ),
    GetPage(
      name: _Paths.IncomingCallScreen,
      page: () => IncomingCallScreen(),
      transition: Transition.fadeIn,
      binding: IncomingCallBinding(),
      transitionDuration: const Duration(milliseconds: 250),
    ),
    GetPage(
      name: _Paths.groupWalkieScreen,
      page: () => GroupWalkieScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.notificationScreen,
      page: () => NotificationScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.documentViewerScreen,
      page: () => DocumentViewerScreen(),
      transition: Transition.rightToLeft,
      binding: DocumentBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.videoPlayerScreen,
      page: () => VideoPlayerScreen(),
      transition: Transition.rightToLeft,
      binding: VideoBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.cameraScreen,
      page: () => CameraScreen(),
      transition: Transition.rightToLeft,
      // binding: VideoBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: _Paths.SOSScreen,
      page: () => SosScreen(),
      transition: Transition.rightToLeft,
      binding: SosBinding(),
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: Routes.GroupsList,
      page: () => GroupsListScreen(),
    ),

    // GetPage(
    //   name: _Paths.CreateGroup,
    //   page: () => BottomActionsBar(),
    //   transition: Transition.rightToLeft,
    //   transitionDuration: const Duration(milliseconds: 400),
    // ),

    GetPage(
      name: Routes.WalkieGroupSelect,
      page: () => const WalkieGroupSelectScreen(),
    ),
    GetPage(
      name: Routes.walkieTalkieTrialDetails,
      page: () => const WalkieTalkieTrialDetailsScreen(),
    ),
    GetPage(
      name: Routes.walkieTalkiePlanScreen,
      page: () => const WalkieTalkiePlanDetails(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.walkieTalkiePurchaseSuccess,
      page: () => const WalkieTalkiePurchaseSuccessScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.walkieOrderSummary,
      page: () => const WalkieOrderSummaryScreen(),
      binding: WalkieOrderSummaryBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.walkieTalkiePayment,
      page: () => const WalkieOrderSummaryScreen(),
      binding: WalkieOrderSummaryBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.groupWalkieScreen,
      page: () => const GroupWalkieScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: Routes.groupCallingScreen,
      page: () => const GroupCallingScreen(),
      binding: GroupCallBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: Routes.groupIncomingCallScreen,
      page: () => const GroupIncomingCallScreen(),
      binding: GroupIncomingCallBinding(),
      transition: Transition.downToUp,
      transitionDuration: const Duration(milliseconds: 500),
    ),

    GetPage(
      name: Routes.SafetyDashboard,
      page: () => SafetyDashboardView(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: _Paths.safeZoneScreen,
      page: () => SafetyDashboardView(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: Routes.TrackingScreen,
      page: () => TrackingScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: Routes.totalGroup,
      page: () => const totalGroup(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: _Paths.GroupsList,
      page: () => const GroupsListScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    GetPage(
      name: Routes.permissionSetup,
      page: () => const PermissionSetupScreen(),
      binding: PermissionSetupBinding(), // ← This line fixes the error
    ),
    GetPage(
      name: Routes.permissionGate,
      page: () => const PermissionGateScreen(),
      binding: PermissionGateBinding(),
    ),
    GetPage(
      name: Routes.forceUpdate,
      page: () => const ForceUpdateScreen(),
      binding: ForceUpdateBinding(),
    ),
    // Shown right before Registration for a new user
    // (LanguageController.showBeforeRegistration). Back and swipe-back are disabled.
    GetPage(
      name: Routes.languageSelect,
      page: () => const LanguageScreen(),
      popGesture: false,
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 500),
    ),
    GetPage(
      name: Routes.OTP_CHARGES,
      page: () => const OtpChargesView(),
      binding: OtpChargesBinding(),
    ),
    GetPage(
      name: Routes.packagePricing,
      page: () => const PackageListView(),
      binding: PackageListBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.shorebirdUpdate,
      page: () => const ForceUpdateScreen(updateType: UpdateType.shorebird),
      binding: ForceUpdateBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.settings,
      page: () => const SettingsScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.safeKidBindingScreen,
      page: () => const SafeKidBindingScreen(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),
    GetPage(
      name: Routes.parentMonitoringDashboard,
      page: () => const ParentDashboardScreen(),
      binding: ParentDashboardBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),

    ),

    GetPage(
      name: Routes.safeKidsChildDashboard,
      page: () => SafeKidsChildDashboard(),
      binding: SafeKidsChildDashboardBinding(),
      transition: Transition.rightToLeft,
      transitionDuration: const Duration(milliseconds: 400),
    ),

    // GetPage(
    //   name: Routes.privacyConsentScreen,
    //   page: () => PrivacyConsentScreen(),
    //   transition: Transition.rightToLeft,
    //   binding: ChildBinding(),
    //   transitionDuration: const Duration(milliseconds: 400),
    // ),
  ];
}
