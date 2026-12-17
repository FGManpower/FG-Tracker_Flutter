import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_saved_items_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_zone_view.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../Notification/Controller/Notification_Controller.dart';
import '../controller/safety_dashboard_controller.dart';

class SafetyDashboardView extends StatelessWidget {
  SafetyDashboardView({super.key});

  final notificationController = Get.find<NotificationController>();

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SafetyDashboardController());

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      14.w.clamp(12.0, 18.0),
                      0,
                      14.w.clamp(12.0, 18.0),
                      16.h,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SafetyStaggerReveal(
                          delayMs: 60,
                          child: _buildPlansBanner(context),
                        ),
                        Obx(() => _buildActivePlansSection(context, controller)),
                        SizedBox(height: 12.h),
                        SafetyStaggerReveal(
                          delayMs: 180,
                          child: Text(
                            context.l10n.safety_chooseFeature.toUpperCase(),
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 10.5.sp.clamp(10.0, 11.5),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.48,
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ),
                        SizedBox(height: 6.h),
                        SafetyStaggerReveal(
                          delayMs: 240,
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _buildBentoFeatureCard(
                                    title: context.l10n.safeZone_title,
                                    badge: context.l10n.safeZone_subtitle,
                                    desc: context.l10n.safeZone_featureDesc,
                                    darkColor: SafetyA4Colors.primaryDark,
                                    circleColor: SafetyA4Colors.primary,
                                    icon: Icons.shield_outlined,
                                    onTap: () =>
                                        Get.to(() => const SafeZoneView()),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: _buildBentoFeatureCard(
                                    title: context.l10n.safeRoute_title,
                                    badge: context.l10n.safeRoute_subtitle,
                                    desc: context.l10n.safeRoute_featureDesc,
                                    darkColor: SafetyA4Colors.routeDark,
                                    circleColor: SafetyA4Colors.routeBlue,
                                    icon: Icons.alt_route_rounded,
                                    onTap: () =>
                                        Get.to(() => const SafeRouteView()),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: 10.h),
                        SafetyStaggerReveal(
                          delayMs: 420,
                          child: _buildRecentAlertsList(context, controller),
                        ),
                        SizedBox(height: 10.h),
                        SafetyStaggerReveal(
                          delayMs: 480,
                          child: _buildTopBanner(context),
                        ),
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    14.w.clamp(12.0, 18.0),
                    10.h,
                    14.w.clamp(12.0, 18.0),
                    12.h,
                  ),
                  decoration: const BoxDecoration(
                    color: SafetyA4Colors.surface,
                    border:
                        Border(top: BorderSide(color: SafetyA4Colors.border)),
                  ),
                  child: _buildManageSavedBanner(context, controller),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        10.h,
        14.w.clamp(12.0, 20.0),
        10.h,
      ),
      child: Row(
        children: [
          AppBackButton(onTap: () => Get.back()),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.safety_title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 18.sp.clamp(17.0, 20.0),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  context.l10n.safety_tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 11.5.sp.clamp(10.5, 13.0),
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 54.w.clamp(48.0, 62.0),
            height: 54.w.clamp(48.0, 62.0),
            child: Assets.icons.yourSafetyOurPrioty.image(
              width: 54.w.clamp(48.0, 62.0),
              height: 54.w.clamp(48.0, 62.0),
              fit: BoxFit.contain,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appL10n.safety_bannerTitle,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 12.5.sp.clamp(11.5, 13.5),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  appL10n.safety_bannerBody,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 10.5.sp.clamp(10.0, 11.5),
                    height: 1.32,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlansBanner(BuildContext context) {
    return SafetyPressableScale(
      onTap: () => Get.to(() => const SafePlansScreen()),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
        decoration: BoxDecoration(
          color: SafetyA4Colors.primary,
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w.clamp(34.0, 42.0),
              height: 38.w.clamp(34.0, 42.0),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(11.r),
              ),
              child: Icon(
                Icons.card_giftcard_rounded,
                color: Colors.white,
                size: 19.sp.clamp(17.0, 21.0),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                context.l10n.safety_viewPlansBanner,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 12.5.sp.clamp(11.5, 13.5),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              width: 28.w.clamp(26.0, 32.0),
              height: 28.w.clamp(26.0, 32.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                color: SafetyA4Colors.primary,
                size: 18.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivePlansSection(
    BuildContext context,
    SafetyDashboardController controller,
  ) {
    final activeSubs = controller.subscriptions.where((s) => s.isActive).toList();
    final activeTrials = controller.trials.where((t) {
      if (t is! Map || t['status']?.toString() != 'active') return false;
      final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
      return exp == null || exp.isAfter(DateTime.now());
    }).toList();

    if (activeSubs.isEmpty && activeTrials.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(top: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'YOUR ACTIVE PLANS',
            style: TextStyle(
              fontFamily: FontFamily.interBold,
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.48,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 6.h),
          ...activeSubs.map((sub) {
            final isZone = sub.featureType == 'safe_zone';
            final title = sub.planName ??
                '${isZone ? 'Safe Zone' : 'Safe Route'} (${sub.planType.toUpperCase()})';
            final usageText = sub.quotaSummary ??
                (sub.planType == 'single'
                    ? 'Covers 1 User • ${sub.activeMonitorsCount} active'
                    : '${sub.seatsUsed}/${sub.purchasedSeats} Seats Used • ${sub.activeMonitorsCount} active');
            return Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: isZone
                          ? SafetyA4Colors.primarySoft
                          : const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Icon(
                      isZone ? Icons.shield_outlined : Icons.alt_route_rounded,
                      color: isZone ? SafetyA4Colors.primary : SafetyA4Colors.routeBlue,
                      size: 18.r,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Text(
                                '${sub.daysRemaining}d left',
                                style: TextStyle(
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          usageText,
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          ...activeTrials.map((t) {
            final feat = t['featureType']?.toString() == 'safe_route' ? 'Safe Route' : 'Safe Zone';
            final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
            final daysLeft = exp != null ? exp.difference(DateTime.now()).inDays.clamp(0, 7) : 7;
            return Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.primary.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  Icon(Icons.card_giftcard_rounded, color: SafetyA4Colors.primary, size: 20.r),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      '$feat 7-Day Free Trial (Max 2 monitors, 2 members)',
                      style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                    ),
                  ),
                  Text(
                    '${daysLeft}d left',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.bold,
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBentoFeatureCard({
    required String title,
    required String badge,
    required String desc,
    required Color darkColor,
    required Color circleColor,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return SafetyPressableScale(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: darkColor,
          borderRadius: BorderRadius.circular(20.r),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -24.w,
              bottom: -24.h,
              child: Container(
                width: 96.w,
                height: 96.w,
                decoration: BoxDecoration(
                  color: circleColor,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(14.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40.w.clamp(36.0, 44.0),
                        height: 40.w.clamp(36.0, 44.0),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          icon,
                          color: Colors.white,
                          size: 20.sp.clamp(18.0, 22.0),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 15.sp.clamp(14.0, 16.5),
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 5.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 2.5.h,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 9.5.sp.clamp(9.0, 10.5),
                            fontWeight: FontWeight.w700,
                            color: darkColor,
                          ),
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        desc,
                        style: TextStyle(
                          fontFamily: FontFamily.interRegular,
                          fontSize: 11.sp.clamp(10.5, 12.0),
                          height: 1.38,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Align(
                    alignment: Alignment.bottomRight,
                    child: Container(
                      width: 32.w.clamp(28.0, 36.0),
                      height: 32.w.clamp(28.0, 36.0),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: darkColor,
                        size: 16.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManageSavedBanner(
    BuildContext context,
    SafetyDashboardController controller,
  ) {
    return SafetyPressableScale(
      onTap: () async {
        await Get.to(() => const SafeSavedItemsScreen());
        controller.loadDashboardData();
      },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
        decoration: BoxDecoration(
          color: SafetyA4Colors.primaryDark,
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 68.w,
              height: 28.w,
              child: Stack(
                children: [
                  _miniCircleBadge(
                    left: 0,
                    color: SafetyA4Colors.primary,
                    icon: Icons.shield_outlined,
                  ),
                  _miniCircleBadge(
                    left: 19.w,
                    color: SafetyA4Colors.routeBlue,
                    icon: Icons.alt_route_rounded,
                  ),
                  _miniCircleBadge(
                    left: 38.w,
                    color: SafetyA4Colors.danger,
                    icon: Icons.format_list_bulleted_rounded,
                  ),
                ],
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                context.l10n.safety_manageSafety,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 12.5.sp.clamp(12.0, 13.5),
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniCircleBadge({
    required double left,
    required Color color,
    required IconData icon,
  }) {
    return Positioned(
      left: left,
      child: Container(
        width: 28.w,
        height: 28.w,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Icon(icon, color: Colors.white, size: 13.sp),
      ),
    );
  }

  Widget _buildRecentAlertsList(
    BuildContext context,
    SafetyDashboardController controller,
  ) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.safety_recentAlerts,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 14.sp.clamp(13.0, 15.5),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
              ),
              Obx(() {
                if (controller.recentAlerts.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () async {
                      await Get.to(
                        () => const SafeSavedItemsScreen(initialTabIndex: 2),
                      );
                      controller.loadDashboardData();
                    },
                    borderRadius: BorderRadius.circular(8.r),
                    child: Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.l10n.common_viewAll,
                            style: TextStyle(
                              fontFamily: FontFamily.interSemiBold,
                              fontSize: 11.5.sp.clamp(11.0, 13.0),
                              fontWeight: FontWeight.w600,
                              color: SafetyA4Colors.primary,
                            ),
                          ),
                          SizedBox(width: 2.w),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16.sp.clamp(15.0, 18.0),
                            color: SafetyA4Colors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
          SizedBox(height: 4.h),
          Obx(() {
            if (controller.isLoading.value && controller.recentAlerts.isEmpty) {
              return Skeletonizer(
                enabled: true,
                child: Column(
                  children: List.generate(3, (i) {
                    return Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: 10.h),
                          child: Row(
                            children: [
                              Container(
                                width: 36.w,
                                height: 36.w,
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.primarySoft,
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Member entered Safe Zone'),
                                    SizedBox(height: 3.h),
                                    const Text('Home Zone • 2 mins ago'),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (i < 2)
                          const Divider(
                            color: SafetyA4Colors.divider,
                            height: 1,
                          ),
                      ],
                    );
                  }),
                ),
              );
            }
            if (controller.recentAlerts.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 16.h),
                child: Center(
                  child: Text(
                    context.l10n.safety_noAlertsYet,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp.clamp(11.0, 13.0),
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ),
              );
            }
            final visibleAlerts = controller.recentAlerts.take(5).toList();
            return ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleAlerts.length,
              separatorBuilder: (_, __) => const Divider(
                color: SafetyA4Colors.divider,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final alert = visibleAlerts[index];
                final isZone = alert.isZone;
                return InkWell(
                  onTap: () =>
                      _showDynamicAlertSheet(context, alert, controller),
                  borderRadius: BorderRadius.circular(10.r),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 10.h),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36.w.clamp(34.0, 40.0),
                          height: 36.w.clamp(34.0, 40.0),
                          decoration: BoxDecoration(
                            color: isZone
                                ? SafetyA4Colors.dangerSoft
                                : SafetyA4Colors.routeSoft,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Icon(
                            isZone
                                ? Icons.gpp_maybe_outlined
                                : Icons.alt_route_rounded,
                            color: isZone
                                ? SafetyA4Colors.danger
                                : SafetyA4Colors.routeBlue,
                            size: 18.sp.clamp(17.0, 20.0),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      alert.type,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interBold,
                                        fontSize: 12.5.sp.clamp(12.0, 13.5),
                                        fontWeight: FontWeight.w700,
                                        color: SafetyA4Colors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (alert.time.isNotEmpty) ...[
                                    SizedBox(width: 6.w),
                                    Text(
                                      alert.time,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interRegular,
                                        fontSize: 10.5.sp.clamp(10.0, 11.5),
                                        color: SafetyA4Colors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              SizedBox(height: 3.h),
                              Text(
                                alert.desc,
                                style: TextStyle(
                                  fontFamily: FontFamily.interRegular,
                                  fontSize: 11.5.sp.clamp(11.0, 12.5),
                                  height: 1.38,
                                  color: SafetyA4Colors.textBody,
                                ),
                              ),
                              SizedBox(height: 6.h),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.background,
                                  borderRadius: BorderRadius.circular(8.r),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: 12.sp,
                                      color: SafetyA4Colors.textSecondary,
                                    ),
                                    SizedBox(width: 4.w),
                                    Flexible(
                                      child: Text(
                                        alert.location,
                                        style: TextStyle(
                                          fontFamily: FontFamily.interSemiBold,
                                          fontSize: 10.5.sp.clamp(10.0, 11.5),
                                          fontWeight: FontWeight.w600,
                                          color: SafetyA4Colors.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }

  void _showDynamicAlertSheet(
    BuildContext context,
    SafetyAlert alert,
    SafetyDashboardController controller,
  ) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: SafetyA4Colors.scrim,
      builder: (_) => SafetyA4AlertSheet(
        alert: alert,
        onClose: () => Get.back(),
        onMarkAsRead: (!alert.isRead && alert.id != null)
            ? () async {
                Get.back();
                await controller.markAlertAsRead(alert.id);
              }
            : null,
        onViewAllLogs: () {
          Get.back();
          Get.to(() => const SafeSavedItemsScreen(initialTabIndex: 2));
        },
      ),
    );
  }
}
