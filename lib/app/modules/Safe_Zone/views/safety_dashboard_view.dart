import 'dart:io';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_saved_items_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_trial_overview_screen.dart';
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
                _buildHeader(context, controller),
                Expanded(
                  child: RefreshIndicator(
                    color: SafetyA4Colors.primary,
                    onRefresh: controller.loadDashboardData,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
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
                          child: Obx(() => _buildUnifiedPlanCard(context, controller)),
                        ),
                        Obx(() => _buildPendingRequestsSection(context, controller)),
                        SizedBox(height: 14.h),
                        SafetyStaggerReveal(
                          delayMs: 140,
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
                          delayMs: 200,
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
                        SizedBox(height: 12.h),
                        Builder(
                          builder: (context) {
                            return SafetyStaggerReveal(
                              delayMs: 240,
                              child: SafetyPressableScale(
                                onTap: () {
                                  Get.to(() => const SafeComboView());
                                },
                                child: Container(
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [
                                        Color(0xFF4F46E5),
                                        Color(0xFF7C3AED),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(18.r),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 42.w,
                                        height: 42.w,
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(12.r),
                                        ),
                                        child: const Icon(
                                          Icons.layers_rounded,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: 12.w),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Flexible(
                                                  child: Text(
                                                    'Combo (Zone + Route)',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize: 14.sp,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 2.h),
                                            Text(
                                              'Create & schedule Zones + Routes together in one plan',
                                              style: TextStyle(
                                                fontSize: 11.sp,
                                                color: Colors.white
                                                    .withValues(alpha: 0.88),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        SizedBox(height: 14.h),
                        SafetyStaggerReveal(
                          delayMs: 280,
                          child: _buildRecentAlertsList(context, controller),
                        ),
                      ],
                    ),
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

  Widget _buildHeader(BuildContext context, SafetyDashboardController controller) {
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
          TextButton.icon(
            onPressed: () async {
              await Get.to(() => const SafeTrialOverviewScreen());
              controller.loadDashboardData();
            },
            style: TextButton.styleFrom(
              backgroundColor: SafetyA4Colors.primarySoft,
              foregroundColor: SafetyA4Colors.primary,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20.r),
              ),
            ),
            icon: Icon(Icons.workspace_premium_rounded, size: 15.r),
            label: Text(
              'Plans',
              style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestsSection(
    BuildContext context,
    SafetyDashboardController controller,
  ) {
    final pZones = controller.pendingZones;
    final pRoutes = controller.pendingRoutes;
    if (pZones.isEmpty && pRoutes.isEmpty) {
      return const SizedBox.shrink();
    }
    final total = pZones.length + pRoutes.length;

    Future<void> handleDecision({
      required String name,
      required String action,
      required Future<void> Function() run,
    }) async {
      final l10n = context.l10n;
      final successTitle = action == 'accept'
          ? l10n.safety_acceptedTitle
          : l10n.safety_declinedTitle;
      final successMsg = action == 'accept'
          ? l10n.safety_acceptedTrackingMsg(name)
          : l10n.safety_declinedItemMsg(name);
      final errorTitle = l10n.common_error;
      try {
        await run();
        await SafeFeedbackDialog.showSuccess(
          successTitle,
          successMsg,
        );
      } catch (e) {
        await SafeFeedbackDialog.showError(errorTitle, e);
      }
    }

    Widget requestTile({
      required String title,
      required String subtitle,
      required bool isZone,
      required Future<void> Function(String action) onRespond,
    }) {
      return Container(
        margin: EdgeInsets.only(top: 10.h),
        padding: EdgeInsets.all(11.w),
        decoration: BoxDecoration(
          color: SafetyA4Colors.background,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isZone ? Icons.shield_outlined : Icons.alt_route_rounded,
                  size: 16.sp,
                  color: isZone ? SafetyA4Colors.primary : SafetyA4Colors.routeBlue,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: 3.h),
            Text(
              subtitle,
              style: TextStyle(
                fontFamily: FontFamily.interRegular,
                fontSize: 11.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(height: 9.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => handleDecision(
                      name: title,
                      action: 'reject',
                      run: () => onRespond('reject'),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SafetyA4Colors.danger,
                      side: const BorderSide(color: SafetyA4Colors.danger),
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.safety_reject,
                      style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => handleDecision(
                      name: title,
                      action: 'accept',
                      run: () => onRespond('accept'),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 8.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.safety_accept,
                      style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: 12.h),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: SafetyA4Colors.primary.withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_rounded,
                  color: SafetyA4Colors.primary,
                  size: 18.r,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    context.l10n.safety_assignedToYouCount(total),
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                ),
                Container(
                  width: 8.w,
                  height: 8.w,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            ...pZones.map(
              (z) => requestTile(
                title: z.name,
                subtitle: context.l10n.safeZone_assignedBy(
                  z.adminName ?? context.l10n.safety_admin,
                ),
                isZone: true,
                onRespond: (action) => controller.respondToZone(z, action),
              ),
            ),
            ...pRoutes.map(
              (r) => requestTile(
                title: r.name,
                subtitle: context.l10n.safety_routeAssignedBy(
                  r.adminName ?? context.l10n.safety_admin,
                ),
                isZone: false,
                onRespond: (action) => controller.respondToRoute(r, action),
              ),
            ),
          ],
        ),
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

  Widget _buildUnifiedPlanCard(
    BuildContext context,
    SafetyDashboardController controller,
  ) {
    final activeSubs = controller.subscriptions.where((s) => s.isActive).toList();
    final hasExpiredSub = controller.subscriptions.any((s) => !s.isActive);
    final activeTrials = controller.trials.where((t) {
      if (t is! Map || t['status']?.toString() != 'active') return false;
      final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
      return exp == null || exp.isAfter(DateTime.now());
    }).toList();
    final hasAnyExpiredTrial = controller.trials.any((t) {
      if (t is! Map) return false;
      if (t['status']?.toString() == 'expired') return true;
      final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
      return exp != null && !exp.isAfter(DateTime.now());
    });

    int maxTrialDays = 0;
    for (final t in activeTrials) {
      final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
      if (exp != null) {
        final d = exp.difference(DateTime.now()).inDays.clamp(0, 7);
        if (d > maxTrialDays) maxTrialDays = d;
      }
    }

    final isExpired = activeSubs.isEmpty &&
        activeTrials.isEmpty &&
        (hasAnyExpiredTrial || hasExpiredSub);

    final statusInfo = SafePlanStatusInfo.resolve(
      hasActiveSubscription: activeSubs.isNotEmpty,
      isTrialActive: activeTrials.isNotEmpty,
      canStartTrial: false,
      isTrialExpired: isExpired,
      trialDaysLeft: maxTrialDays,
    );
    final starterLabel = Platform.isIOS ? '₹9' : '₹2';
    final badgeInfo = (activeSubs.isEmpty && activeTrials.isEmpty && !isExpired)
        ? SafePlanStatusInfo(
            type: SafePlanStatusType.trialAvailable,
            label: 'Start @ $starterLabel',
            color: const Color(0xFF5A3EFE),
            bgColor: const Color(0xFFEDE9FE),
          )
        : statusInfo;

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
              SafePlanStatusBadge(info: badgeInfo),
              const Spacer(),
              InkWell(
                onTap: () async {
                  if (activeSubs.isEmpty && activeTrials.isEmpty && !isExpired) {
                    await Get.to(() => const SafeTrialOverviewScreen());
                  } else {
                    await Get.to(() => const SafePlansScreen());
                  }
                  controller.loadDashboardData();
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      activeSubs.isNotEmpty
                          ? 'Manage Plans'
                          : (isExpired ? 'Renew / Upgrade' : 'Start @ $starterLabel / Plans'),
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                        color: SafetyA4Colors.primary,
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, size: 17.sp, color: SafetyA4Colors.primary),
                  ],
                ),
              ),
            ],
          ),
          if (activeSubs.isEmpty && activeTrials.isEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              statusInfo.type == SafePlanStatusType.expired
                  ? 'Your plan or free trial has expired. Renew or upgrade to a Single or Group plan to resume monitoring.'
                  : 'Start your 1st month at $starterLabel or choose a Single / Group plan to monitor loved ones & staff.',
              style: TextStyle(fontSize: 12.sp, color: SafetyA4Colors.textSecondary, height: 1.35),
            ),
          ],
          if (activeSubs.isNotEmpty) ...[
            SizedBox(height: 10.h),
            ...activeSubs.map((sub) {
              final isCombo = sub.featureType == 'combo';
              final isZone = sub.featureType == 'safe_zone';
              final title = sub.planName ??
                  '${isCombo ? 'Combo (Zone + Route)' : (isZone ? 'Safe Zone' : 'Safe Route')} (${sub.planType.toUpperCase()})';
              final accent = isCombo
                  ? const Color(0xFF7C3AED)
                  : (isZone ? SafetyA4Colors.primary : SafetyA4Colors.routeBlue);
              final isGroupSub = sub.planType == 'group';
              final maxZ = sub.maxZones ?? sub.maxMonitors;
              final maxR = sub.maxRoutes ?? sub.maxMonitors;

              return Container(
                margin: EdgeInsets.only(top: 8.h),
                padding: EdgeInsets.all(11.w),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.background,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          isCombo
                              ? Icons.layers_rounded
                              : (isZone
                                  ? Icons.shield_outlined
                                  : Icons.alt_route_rounded),
                          size: 17.r,
                          color: accent,
                        ),
                        SizedBox(width: 7.w),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 7.w,
                            vertical: 2.h,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE3F4EB),
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: Text(
                            '${sub.daysRemaining}d left',
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF16A34A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    if (isGroupSub)
                      _planUsageBar(
                        label: 'Members / Seats',
                        used: sub.seatsUsed,
                        total: sub.purchasedSeats,
                        color: accent,
                      )
                    else
                      _planUsageBar(
                        label: 'Members',
                        used: sub.activeMonitorsCount > 0 ? 1 : 0,
                        total: 1,
                        color: accent,
                      ),
                    if (isCombo) ...[
                      SizedBox(height: 6.h),
                      _planUsageBar(
                        label: 'Safe Zones',
                        used: sub.zonesUsed,
                        total: maxZ,
                        color: SafetyA4Colors.primary,
                      ),
                      SizedBox(height: 6.h),
                      _planUsageBar(
                        label: 'Safe Routes',
                        used: sub.routesUsed,
                        total: maxR,
                        color: SafetyA4Colors.routeBlue,
                      ),
                    ] else ...[
                      SizedBox(height: 6.h),
                      _planUsageBar(
                        label: isZone ? 'Safe Zones' : 'Safe Routes',
                        used: sub.activeMonitorsCount,
                        total: sub.maxMonitors,
                        color: accent,
                      ),
                    ],
                    SizedBox(height: 7.h),
                    Text(
                      isGroupSub
                          ? 'How it works: Each unique member across active items uses 1 seat; each active ${isCombo ? 'zone/route' : (isZone ? 'zone' : 'route')} uses 1 creation.'
                          : 'How it works: Covers 1 member; each active ${isCombo ? 'zone/route' : (isZone ? 'zone' : 'route')} counts toward your creation limit.',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: SafetyA4Colors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          if (activeTrials.isNotEmpty) ...[
            SizedBox(height: 8.h),
            ...activeTrials.map((t) {
              final isRouteTrial = t['featureType']?.toString() == 'safe_route';
              final feat = isRouteTrial ? 'Safe Route' : 'Safe Zone';
              final usedTrial = isRouteTrial
                  ? controller.activeRoutes
                      .where((r) => r.subscriptionId == 0)
                      .length
                  : controller.activeZones
                      .where((z) => z.subscriptionId == 0)
                      .length;
              return Container(
                margin: EdgeInsets.only(top: 6.h),
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.background,
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$feat Trial',
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    _planUsageBar(
                      label: isRouteTrial ? 'Active Routes' : 'Active Zones',
                      used: usedTrial,
                      total: 1,
                      color: SafetyA4Colors.primary,
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Trial allows 1 active $feat and 1 member.',
                      style: TextStyle(
                        fontSize: 10.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _planUsageBar({
    required String label,
    required int used,
    required int? total,
    required Color color,
  }) {
    final hasCap = total != null && total > 0;
    final remaining = hasCap ? (total - used).clamp(0, total) : null;
    final ratio = hasCap ? (used / total).clamp(0.0, 1.0) : 0.0;
    final rightText = hasCap
        ? '$used used · $remaining left (of $total)'
        : '$used used · Unlimited';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w600,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
            const Spacer(),
            Text(
              rightText,
              style: TextStyle(
                fontSize: 10.5.sp,
                fontWeight: FontWeight.w600,
                color: (hasCap && remaining == 0)
                    ? SafetyA4Colors.danger
                    : SafetyA4Colors.textSecondary,
              ),
            ),
          ],
        ),
        if (hasCap) ...[
          SizedBox(height: 4.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(4.r),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5.h,
              backgroundColor: color.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(
                remaining == 0 ? SafetyA4Colors.danger : color,
              ),
            ),
          ),
        ],
      ],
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
              child: Obx(() => Text(
                    'Manage Zones (${controller.activeZones.length}) & Routes (${controller.activeRoutes.length})',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 12.5.sp.clamp(12.0, 13.5),
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  )),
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
                        () => const SafeSavedItemsScreen(initialTabIndex: 3),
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
          Get.to(() => const SafeSavedItemsScreen(initialTabIndex: 3));
        },
      ),
    );
  }
}
