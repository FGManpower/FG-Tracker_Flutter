import 'package:fgtracker/app/modules/Attendance/views/attendance_trial_details_screen.dart';
import 'package:fgtracker/app/modules/Track/Views/Tracking_screen.dart';
import 'package:fgtracker/features/safe_kids/coming_soon/safe_kids_coming_soon_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/global_widget/plan_status_badge.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../Messages/Views/chatlist_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_trial_overview_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safety_dashboard_view.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/global_widget/crown_icon.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';

class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({super.key, this.serviceKeys});

  final List<GlobalKey>? serviceKeys;

  GlobalKey? _keyAt(int index) {
    final keys = serviceKeys;
    if (keys == null || index < 0 || index >= keys.length) return null;
    return keys[index];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2B1F70).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFE9ECF4),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32.w,
                height: 32.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFEDE9FE),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    Icons.bolt_rounded,
                    color: const Color(0xFF6B4DFF),
                    size: 20.sp,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.l10n.home_quickActionsTitle,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF10153D),
                      height: 1.15,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    context.l10n.home_quickActionsSubtitle,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 10.sp,
                      color: const Color(0xFF7E84A3),
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 6.h),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6.h,
            crossAxisSpacing: 8.w,
            childAspectRatio: 0.98,
            children: [
              KeyedSubtree(
                key: _keyAt(0),
                child: _QuickActionCard(
                  title: context.l10n.home_actionSafeKids,
                  imagePath: "assets/icons/new_action_safe_kids.png",
                  onTap: () => Get.to(() => const SafeKidsComingSoonScreen()),
                ),
              ),
              KeyedSubtree(
                key: _keyAt(1),
                child: Obx(() => _QuickActionCard(
                      title: context.l10n.home_actionChatting,
                      imagePath: "assets/icons/new_action_chat.png",
                      showBadge: NotificationMarkerService
                          .instance.hasChattingMarker.value,
                      badgeColor: const Color(0xFFEF4444),
                      onTap: () {
                        SocketService.instance.markChatListViewed();
                        Get.to(() => ChatListScreen());
                      },
                    )),
              ),
              KeyedSubtree(
                key: _keyAt(2),
                child: _QuickActionCard(
                  title: context.l10n.home_actionTracking,
                  imagePath: "assets/icons/new_action_tracking.png",
                  onTap: () => Get.to(() => TrackingScreen()),
                ),
              ),
              KeyedSubtree(
                key: _keyAt(3),
                child: Obx(() {
                final homeController = Get.isRegistered<HomeController>()
                    ? Get.find<HomeController>()
                    : null;
                final walkieTrial = homeController
                    ?.initializeModel.value?.data?.trialOverview
                    ?.moduleByKey('walkie');

                final bool isLiveSubscribed =
                    (homeController?.isWalkieSubscribed ?? false) ||
                        (walkieTrial?.hasActiveSubscription ?? false);
                final bool isSubExpired =
                    homeController?.isWalkieSubscriptionExpired ?? false;
                final bool isTrialExpired =
                    (walkieTrial?.isTrialExpired ?? false) ||
                        (homeController?.isWalkieTrialExpired ?? false);

                late final String subtitle;
                late final Color subtitleColor;
                late final bool isPremium;

                if (isLiveSubscribed ||
                    isSubExpired ||
                    walkieTrial?.isTrialActive == true ||
                    isTrialExpired ||
                    walkieTrial?.canStartTrial == true ||
                    walkieTrial?.isStarterEligible == true) {
                  final unified = AppPlanStatusInfo.resolve(
                    hasActiveSubscription: isLiveSubscribed,
                    isTrialActive: walkieTrial?.isTrialActive == true,
                    isExpired: isSubExpired || isTrialExpired,
                    canStartTrial: walkieTrial?.canStartTrial == true,
                    isStarterAvailable: walkieTrial?.isStarterEligible == true,
                    starterLabel: walkieTrial?.starterOffer.badgeLabel,
                    daysRemaining: walkieTrial?.daysRemaining ?? 0,
                  );
                  subtitle = unified.label;
                  subtitleColor = unified.color;
                  isPremium = isLiveSubscribed;
                } else {
                  final rawSub = homeController?.walkieSubtitle ?? "1 hr free";
                  subtitle = _walkieSubtitleLabel(context, rawSub);
                  subtitleColor = rawSub == "Subscribed"
                      ? const Color(0xFF16A34A)
                      : (rawSub == "Renew"
                          ? const Color(0xFFEA580C)
                          : (rawSub == "Expired"
                              ? const Color(0xFFDC2626)
                              : const Color(0xFF5A3EFE)));
                  isPremium = rawSub == "Subscribed";
                }

                final hasWalkieBadge =
                    NotificationMarkerService.instance.hasWalkieMarker.value;

                return _QuickActionCard(
                  title: context.l10n.home_actionWalkieTalkie,
                  subtitle: subtitle,
                  subtitleColor: subtitleColor,
                  showBadge: hasWalkieBadge,
                  badgeColor: const Color(0xFFEF4444),
                  isPremium: isPremium,
                  imagePath: "assets/icons/new_action_walkie_talkie.png",
                  onTap: () async {
                    // Self-subscribed → channel list directly;
                    // Assigned seat, expired plan, active/expired trial, or not started → Trial Details screen first.
                    final live =
                        await homeController?.ensureLiveWalkieAccess() ?? false;
                    final selfSubscribed = live &&
                        (homeController?.isWalkieSelfSubscribed ?? false);
                    await Get.toNamed(selfSubscribed
                        ? Routes.WalkieGroupSelect
                        : Routes.walkieTalkieTrialDetails);
                    homeController?.fetchInitializeData();
                    SocketService.instance.requestNotificationMarkers();
                  },
                );
              }),
              ),
              KeyedSubtree(
                key: _keyAt(4),
                child: Obx(() {
                final homeController = Get.isRegistered<HomeController>()
                    ? Get.find<HomeController>()
                    : null;
                final attTrial = homeController
                    ?.initializeModel.value?.data?.trialOverview
                    ?.moduleByKey('attendance');

                String? attSubtitle;
                Color? attColor;
                bool attSubscribed = false;

                if (attTrial != null) {
                  final attInfo = AppPlanStatusInfo.resolve(
                    hasActiveSubscription: attTrial.hasActiveSubscription,
                    isTrialActive: attTrial.isTrialActive,
                    canStartTrial: attTrial.canStartTrial,
                    isStarterAvailable: attTrial.isStarterEligible,
                    starterLabel: attTrial.starterOffer.badgeLabel,
                    isExpired: attTrial.isTrialExpired,
                    daysRemaining: attTrial.daysRemaining,
                  );
                  attSubtitle = attInfo.label;
                  attColor = attInfo.color;
                  attSubscribed = attTrial.hasActiveSubscription;
                }

                return _QuickActionCard(
                  title: context.l10n.home_actionAttendance,
                  imagePath: "assets/icons/new_action_attendance.png",
                  subtitle: attSubtitle,
                  subtitleColor: attColor,
                  isPremium: attSubscribed,
                  onTap: () async {
                    await Get.to(() => const AttendanceTrialDetailsScreen());
                    homeController?.fetchInitializeData();
                  },
                );
              }),
              ),
              KeyedSubtree(
                key: _keyAt(5),
                child: Obx(() {
                final homeController = Get.isRegistered<HomeController>()
                    ? Get.find<HomeController>()
                    : null;
                final overview =
                    homeController?.initializeModel.value?.data?.trialOverview;
                final sz = overview?.moduleByKey('safe_zone');
                final sr = overview?.moduleByKey('safe_route');

                bool safeSubscribed = homeController?.initializeModel.value?.data
                        ?.safeRoute?['hasActiveSubscription'] ==
                    true;
                String? safeSubtitle;
                Color? safeSubtitleColor;

                if (sz != null || sr != null) {
                  safeSubscribed = sz?.hasActiveSubscription == true ||
                      sr?.hasActiveSubscription == true;
                  final days = [
                    if (sz?.isTrialActive == true) sz!.daysRemaining,
                    if (sr?.isTrialActive == true) sr!.daysRemaining,
                  ].fold<int>(0, (a, b) => a > b ? a : b);

                  final starterItem = (sz?.isStarterEligible == true)
                      ? sz
                      : ((sr?.isStarterEligible == true) ? sr : null);

                  if (starterItem != null &&
                      !safeSubscribed &&
                      sz?.isTrialActive != true &&
                      sr?.isTrialActive != true &&
                      sz?.isTrialExpired != true &&
                      sr?.isTrialExpired != true) {
                    safeSubtitle = starterItem.starterOffer.badgeLabel;
                    safeSubtitleColor = const Color(0xFF5A3EFE);
                  } else {
                    final statusInfo = SafePlanStatusInfo.resolve(
                      hasActiveSubscription: safeSubscribed,
                      isTrialActive: sz?.isTrialActive == true || sr?.isTrialActive == true,
                      canStartTrial: sz?.canStartTrial == true || sr?.canStartTrial == true,
                      isTrialExpired: sz?.isTrialExpired == true || sr?.isTrialExpired == true,
                      trialDaysLeft: days,
                    );
                    safeSubtitle = statusInfo.label;
                    safeSubtitleColor = statusInfo.color;
                  }
                }

                final hasSafeZoneBadge =
                    NotificationMarkerService.instance.hasSafeZoneMarker.value;

                return _QuickActionCard(
                  title: context.l10n.home_actionSafeZone,
                  subtitle: safeSubtitle,
                  subtitleColor: safeSubtitleColor,
                  showBadge: hasSafeZoneBadge,
                  badgeColor: const Color(0xFFEF4444),
                  isPremium: safeSubscribed,
                  imagePath: "assets/icons/new_action_safe_zone.png",
                  onTap: () async {
                    final hasActiveTrial =
                        sz?.isTrialActive == true || sr?.isTrialActive == true;
                    // Subscribed or Active Trial → SafetyDashboardView directly;
                    // Otherwise → SafeTrialOverviewScreen (Features, 7-day Trial & Plans) first.
                    if (safeSubscribed || hasActiveTrial) {
                      await Get.to(() => SafetyDashboardView());
                    } else {
                      await Get.to(() => const SafeTrialOverviewScreen());
                    }
                    homeController?.fetchInitializeData();
                    SocketService.instance.requestNotificationMarkers();
                  },
                );
              }),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The walkie status subtitle is a stable English id (also cached in prefs,
/// see WalkieData.statusSubtitle). Translate only for display.
String _walkieSubtitleLabel(BuildContext context, String raw) {
  final l10n = context.l10n;
  switch (raw) {
    case "Subscribed":
      return l10n.home_walkieSubscribed;
    case "Renew":
      return l10n.home_walkieRenew;
    case "Expired":
      return l10n.home_walkieExpired;
    case "1 hr free":
      return l10n.home_walkieOneHourFree;
    default:
      return raw;
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.imagePath,
    this.subtitle,
    this.subtitleColor,
    this.onTap,
    this.showBadge = false,
    this.badgeColor,
    this.isPremium = false,
  });

  final String title;
  final String imagePath;
  final String? subtitle;
  final Color? subtitleColor;
  final VoidCallback? onTap;
  final bool showBadge;
  final Color? badgeColor;
  final bool isPremium;

  @override
  Widget build(BuildContext context) {
    final bool isCallIcon = imagePath.contains('new_action_call');

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 3.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12.r),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2B1F70).withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: const Color(0xFFE8E7F5),
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 62.w,
                        height: 62.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF1F3FE),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Transform.scale(
                            scale: isCallIcon ? 1.2 : 1.12,
                            child: Image.asset(
                              imagePath,
                              width: 54.w,
                              height: 54.w,
                              gaplessPlayback: true,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.medium,
                              errorBuilder: (context, error, stackTrace) {
                                return Icon(
                                  Icons.apps_rounded,
                                  color: const Color(0xFF6B4DFF),
                                  size: 32.sp,
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                      if (showBadge)
                        Positioned(
                          top: 2.h,
                          right: 2.w,
                          child: Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: BoxDecoration(
                              color: badgeColor ?? const Color(0xFFE53935),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2.w,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (badgeColor ?? const Color(0xFFE53935))
                                      .withValues(alpha: 0.45),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (isPremium)
                        Positioned(
                          top: 2.h,
                          left: 2.w,
                          child: Container(
                            width: 16.w,
                            height: 16.w,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFFFB800), Color(0xFFFF8A00)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 1.5.w,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFFF8A00)
                                      .withValues(alpha: 0.4),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: CrownIcon(
                                width: 9.w,
                                height: 7.h,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 1.5.h),
              AutoFitText(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 10.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF10153D),
                  height: 1.1,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: 1.h),
                AutoFitText(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interSemiBold,
                    fontSize: 8.5.sp,
                    fontWeight: FontWeight.w600,
                    color: subtitleColor ?? const Color(0xFF5338EE),
                    height: 1.0,
                  ),
                ),
              ],
              SizedBox(height: 2.h),
              Container(
                width: 14.w,
                height: 2.2.h,
                decoration: BoxDecoration(
                  color: const Color(0xFF5338EE),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 1.h),
            ],
          ),
        ),
      ),
    );
  }
}
