import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/starter_checkout_service.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Controller/walkie_talkie_trial_controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_group_select_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_features_card.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_hero_section.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_individual_plan_card.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_purchase_bottom_bar.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_team_plan_card.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_trial_card.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/widgets/walkie_trial_status_card.dart';

import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:fgtracker/l10n/l10n.dart';

class WalkieTalkieTrialDetailsScreen extends StatefulWidget {
  const WalkieTalkieTrialDetailsScreen({
    super.key,
  });

  @override
  State<WalkieTalkieTrialDetailsScreen> createState() =>
      _WalkieTalkieTrialDetailsScreenState();
}

class _WalkieTalkieTrialDetailsScreenState
    extends State<WalkieTalkieTrialDetailsScreen> {
  late final WalkieTalkieTrialController controller;

  /// Opened from the channel-list plan card: show only the plan /
  /// subscription status (no intro, features or "Open Walkie Talkie").
  late final bool planDetailsOnly;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    planDetailsOnly = args is Map && args['planDetailsOnly'] == true;
    controller = Get.isRegistered<WalkieTalkieTrialController>()
        ? Get.find<WalkieTalkieTrialController>()
        : Get.put(WalkieTalkieTrialController());
  }

  static const Color primaryColor = AppColors.primaryDarkblue;
  static const Color textColor = AppColors.authTextNavy;
  static const Color subtitleColor = AppColors.primarySecondaryElementText;
  static const Color backgroundColor = AppColors.primarySecondaryBackground;

  double _sp(double size) {
    final width = MediaQuery.of(context).size.width;
    if (width > 600) return size;
    return size.sp.clamp(size * 0.85, size * 1.25);
  }

  // =====================================================
  // MAIN BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final bool isWideScreen = MediaQuery.of(context).size.width > 550;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: _buildAppBar(isWideScreen),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Obx(() {
          final bool isSkeletonLoading =
              controller.isLoading.value && controller.data == null;

          if (controller.errorMessage.value.isNotEmpty &&
              controller.data == null &&
              !controller.isLoading.value) {
            return _buildErrorState();
          }

          final Widget scrollContent = RefreshIndicator(
            color: primaryColor,
            onRefresh: () async {
              await controller.fetchOverview(refresh: true);
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Skeletonizer(
                enabled: isSkeletonLoading,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (controller.isRefreshing.value)
                      const LinearProgressIndicator(
                        color: primaryColor,
                        minHeight: 2,
                      ),
                    _buildTopErrorBanner(),
                    if (planDetailsOnly) ...[
                      SizedBox(height: 8.h),
                      ..._buildPlanStatusSections(isSkeletonLoading),
                    ] else ...[
                     WalkieHeroSection(),
                    SizedBox(height: 8.h),

                    // =====================================================
                    // 1. TRIAL CARD (Shows whenever trial exists)
                    // =====================================================
                    if (controller.shouldShowTrialCard || isSkeletonLoading) ...[
                      // New design for Active / Expired; old card for "not started"
                      if (controller.isTrialActive ||
                          controller.isTrialExpired ||
                          controller.isTrialConsumed)
                        const WalkieTrialStatusCard()
                      else
                        const WalkieTrialCard(),
                      SizedBox(height: 12.h),
                    ],

                    // =====================================================
                    // 2. ACTIVE SUBSCRIPTIONS SECTION
                    // =====================================================
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20.w),
                      child: Row(
                        children: [
                          Icon(
                            Icons.layers_outlined,
                            size: _sp(15),
                            color: primaryColor,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              context.l10n.walkiePlan_trialActiveSubscriptions,
                              style: TextStyle(
                                fontSize: _sp(14),
                                fontFamily: FontFamily.interBold,
                                color: textColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 8.h),

                    // Individual Plan Card (Active or "No Active Plan")
                    WalkieIndividualPlanCard(
                      plan: controller.activeIndividualSubscription,
                      hasActiveSubscription:
                          controller.hasActiveIndividualSubscription,
                    ),
                    SizedBox(height: 10.h),

                    // Team Plan Card(s) (Active or "No Active Plan")
                    if (controller.hasActiveTeamSubscription &&
                        controller.activeTeamSubscriptions.isNotEmpty) ...[
                      for (int i = 0;
                          i < controller.activeTeamSubscriptions.length;
                          i++) ...[
                        WalkieTeamPlanCard(
                          plan: controller.activeTeamSubscriptions[i],
                          hasActiveSubscription: true,
                        ),
                        if (i < controller.activeTeamSubscriptions.length - 1)
                          SizedBox(height: 10.h),
                      ],
                    ] else ...[
                      WalkieTeamPlanCard(
                        plan: null,
                        hasActiveSubscription: false,
                      ),
                    ],
                    SizedBox(height: 12.h),

                    // =====================================================
                    // 3. FEATURES CARD (primary button is pinned at the bottom)
                    // =====================================================
                    const WalkieFeaturesCard(),
                    ],
                    SizedBox(height: 24.h),
                  ],
                ),
              ),
            ),
          );

          if (isWideScreen) {
            return Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                decoration: BoxDecoration(
                  color: backgroundColor,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: scrollContent,
              ),
            );
          }

          return scrollContent;
        }),
      ),
      bottomNavigationBar: Obx(() {
        if (controller.errorMessage.value.isNotEmpty &&
            controller.data == null) {
          return const SizedBox.shrink();
        }

        final bool isSkeletonLoading =
            controller.isLoading.value && controller.data == null;

        // Fixed bottom: purchase strip (only without an active subscription)
        // + the primary Open Walkie Talkie / Start Trial button.
        Widget bar = Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 10.h),
          child: Skeletonizer(
            enabled: isSkeletonLoading,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (controller.shouldShowPurchaseCTA) ...[
                  const WalkiePurchaseBottomBar(),
                  SizedBox(height: 10.h),
                ],
                WalkiePrimaryActionButton(
                  // Came from the channel list → no "Open Walkie Talkie"
                  hideOpenAction: planDetailsOnly,
                  onStartTrialPressed: () async {
                    final homeCtrl = Get.isRegistered<HomeController>()
                        ? Get.find<HomeController>()
                        : null;
                    final walkieOverview = homeCtrl
                        ?.initializeModel.value?.data?.trialOverview
                        ?.moduleByKey('walkie');
                    if (walkieOverview?.isStarterEligible == true) {
                      try {
                        await StarterCheckoutService.instance
                            .startFirstMonthStarter(
                          module: 'walkie',
                          offer: walkieOverview!.starterOffer,
                        );
                        await controller.fetchOverview(refresh: true);
                        await homeCtrl?.fetchInitializeData();
                        Utils().fluttertoast(
                          '1st Month Walkie-Talkie (${walkieOverview.starterOffer.formattedPrice}) activated!',
                        );
                      } catch (e) {
                        Utils().fluttertoast(e.toString());
                      }
                      return;
                    }
                    _showStartFreeTrialBottomSheet(context);
                  },
                ),
              ],
            ),
          ),
        );

        if (isWideScreen) {
          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              color: backgroundColor,
              child: SafeArea(
                top: false,
                child: bar,
              ),
            ),
          );
        }

        return Container(
          color: backgroundColor,
          child: SafeArea(
            top: false,
            child: bar,
          ),
        );
      }),
    );
  }

  // =====================================================
  // PLAN-DETAILS MODE (status driven)
  // Active subscription → active plan card(s) only
  // Otherwise → expired-subscription notice (if bought before)
  //             + trial card (active / expired / not started)
  // =====================================================

  List<Widget> _buildPlanStatusSections(bool isSkeletonLoading) {
    final bool hasActiveSub = controller.hasAnyActiveSubscription;

    if (hasActiveSub && !isSkeletonLoading) {
      final bool hasIndividual = controller.hasActiveIndividualSubscription;
      final bool hasTeam = controller.hasActiveTeamSubscription &&
          controller.activeTeamSubscriptions.isNotEmpty;
      return [
        _buildSectionTitle(context.l10n.walkiePlan_trialActiveSubscription),
        if (hasIndividual) ...[
          WalkieIndividualPlanCard(
            plan: controller.activeIndividualSubscription,
            hasActiveSubscription: true,
          ),
          SizedBox(height: 10.h),
        ],
        if (hasTeam)
          for (final plan in controller.activeTeamSubscriptions) ...[
            WalkieTeamPlanCard(plan: plan, hasActiveSubscription: true),
            SizedBox(height: 10.h),
          ],
        // Access given by a team admin, without plan details of its own
        if (!hasIndividual && !hasTeam)
          _buildStatusNotice(
            icon: Icons.verified_rounded,
            color: const Color(0xFF16A34A),
            title: context.l10n.walkiePlan_trialSubscriptionActive,
            message: context.l10n.walkiePlan_trialTeamAccessMsg,
          ),
      ];
    }

    final bool subscriptionExpired = !isSkeletonLoading &&
        (controller.hasPurchasedIndividualBefore ||
            controller.hasPurchasedTeamBefore);

    return [
      if (subscriptionExpired) ...[
        _buildStatusNotice(
          icon: Icons.event_busy_rounded,
          color: const Color(0xFFDC2626),
          title: context.l10n.walkiePlan_trialSubscriptionExpired,
          message:
              context.l10n.walkiePlan_trialSubscriptionEndedMsg,
        ),
        SizedBox(height: 12.h),
      ],
      if (controller.shouldShowTrialCard || isSkeletonLoading) ...[
        if (controller.isTrialActive ||
            controller.isTrialExpired ||
            controller.isTrialConsumed)
          const WalkieTrialStatusCard()
        else
          const WalkieTrialCard(),
        SizedBox(height: 12.h),
      ],
      if (!subscriptionExpired &&
          !controller.shouldShowTrialCard &&
          !isSkeletonLoading)
        _buildStatusNotice(
          icon: Icons.workspace_premium_outlined,
          color: primaryColor,
          title: context.l10n.walkiePlan_trialNoActivePlan,
          message: context.l10n.walkiePlan_trialChoosePlanBelow,
        ),
    ];
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 8.h),
      child: Row(
        children: [
          Icon(Icons.layers_outlined, size: _sp(15), color: primaryColor),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: _sp(14),
                fontFamily: FontFamily.interBold,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusNotice({
    required IconData icon,
    required Color color,
    required String title,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40.w,
            height: 40.w,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(icon, color: color, size: _sp(20)),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: _sp(14),
                    fontFamily: FontFamily.interBold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 3.h),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: _sp(12),
                    fontFamily: FontFamily.interRegular,
                    color: subtitleColor,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // APP BAR
  // =====================================================

  PreferredSizeWidget _buildAppBar(bool isWideScreen) {
    Widget titleRow = Row(
      children: [
        AppBackButton(onTap: () => Get.back()),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              reausabletext(
                context.l10n.walkiePlan_trialWalkieTalkieTitle,
                fontsize: _sp(17),
                fontfamily: FontFamily.interBold,
                color: textColor,
              ),
              SizedBox(height: 1.h),
              reausabletext(
                planDetailsOnly
                    ? context.l10n.walkiePlan_trialHeaderPlanStatus
                    : context.l10n.walkiePlan_trialHeaderInstant,
                fontsize: _sp(11.5),
                color: subtitleColor,
              ),
            ],
          ),
        ),
      ],
    );

    return AppBar(
      backgroundColor: backgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      toolbarHeight: 54.h.clamp(50.0, 65.0),
      automaticallyImplyLeading: false,
      title: isWideScreen
          ? Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 520),
                child: titleRow,
              ),
            )
          : titleRow,
    );
  }

  // =====================================================
  // TOP ERROR BANNER
  // =====================================================

  Widget _buildTopErrorBanner() {
    final msg = controller.errorMessage.value;
    if (msg.isEmpty) return const SizedBox.shrink();

    final bool isOffline = controller.errorIsNetwork ||
        msg.toLowerCase().contains('internet') ||
        msg.toLowerCase().contains('network') ||
        msg.toLowerCase().contains('connection');

    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 6.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: const Color(0xFFFECACA),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isOffline ? Icons.wifi_off_rounded : Icons.info_outline_rounded,
            size: _sp(18),
            color: const Color(0xFFDC2626),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              isOffline
                  ? context.l10n.walkiePlan_noInternetCheckNetwork
                  : msg,
              style: TextStyle(
                fontSize: _sp(11.5),
                color: const Color(0xFF991B1B),
                fontFamily: FontFamily.interMedium,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: () => controller.fetchOverview(refresh: true),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(8.r),
              ),
              child: Text(
                context.l10n.common_retry,
                style: TextStyle(
                  fontSize: _sp(11.5),
                  fontFamily: FontFamily.interSemiBold,
                  color: const Color(0xFFDC2626),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // ERROR STATE
  // =====================================================

  Widget _buildErrorState() {
    final msg = controller.errorMessage.value;
    final bool isOffline = controller.errorIsNetwork ||
        msg.toLowerCase().contains('internet') ||
        msg.toLowerCase().contains('network') ||
        msg.toLowerCase().contains('connection');

    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 84.w.clamp(74.0, 96.0),
              height: 84.w.clamp(74.0, 96.0),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded,
                size: _sp(40),
                color: primaryColor,
              ),
            ),
            SizedBox(height: 18.h),
            reausabletext(
              isOffline ? context.l10n.walkiePlan_trialNoInternetTitle : context.l10n.walkiePlan_trialUnableToLoadTitle,
              fontsize: _sp(17),
              fontfamily: FontFamily.interBold,
              color: textColor,
              align: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Text(
                msg.isNotEmpty
                    ? msg
                    : context.l10n.walkiePlan_trialCheckConnectionRetry,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: _sp(12.5),
                  color: subtitleColor,
                  fontFamily: FontFamily.interRegular,
                  height: 1.35,
                ),
              ),
            ),
            SizedBox(height: 22.h),
            SizedBox(
              height: 44.h.clamp(40.0, 48.0),
              child: ElevatedButton.icon(
                onPressed: controller.isLoading.value
                    ? null
                    : () {
                        controller.fetchOverview();
                      },
                icon: controller.isLoading.value
                    ? SizedBox(
                        width: 16.w,
                        height: 16.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: _sp(17),
                      ),
                label: AutoFitText(
                  controller.isLoading.value ? context.l10n.walkiePlan_trialRetrying : context.l10n.walkiePlan_trialTryAgain,
                  style: TextStyle(
                    fontSize: _sp(13.5),
                    fontFamily: FontFamily.interSemiBold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  elevation: 1.5,
                  shadowColor: primaryColor.withValues(alpha: 0.3),
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // START FREE TRIAL BOTTOM SHEET
  // =====================================================

  void _showStartFreeTrialBottomSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final double maxHeight = MediaQuery.of(ctx).size.height * 0.88;
        final bool isWideScreen = MediaQuery.of(ctx).size.width > 550;

        Widget sheet = Container(
          constraints: BoxConstraints(maxHeight: maxHeight),
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(28.r),
            ),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16.h,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      margin: EdgeInsets.only(top: 12.h, bottom: 14.h),
                      width: 44.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFB4B7CC),
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            reausabletext(
                              context.l10n.walkiePlan_trialStartYourFreeTrial,
                              fontsize: _sp(20),
                              fontfamily: FontFamily.interBold,
                              color: textColor,
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              context.l10n.walkiePlan_trialEnjoyAllFeatures(
                                  controller.trialDurationHuman),
                              style: TextStyle(
                                fontSize: _sp(12),
                                color: subtitleColor,
                                fontFamily: FontFamily.interRegular,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Navigator.of(ctx).pop(),
                        child: Container(
                          padding: EdgeInsets.all(6.w),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF3F4F6),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.close_rounded,
                            size: _sp(18),
                            color: subtitleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 16.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: const Color(0xFFECEBFA),
                        width: 1.2,
                      ),
                    ),
                    child: IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 42.w.clamp(36.0, 46.0),
                                  height: 42.w.clamp(36.0, 46.0),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF0EFFF),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.gift_fill,
                                    color: primaryColor,
                                    size: _sp(20),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      reausabletext(
                                        controller.trialDurationFreeLabel,
                                        fontsize: _sp(13),
                                        fontfamily: FontFamily.interBold,
                                        color: textColor,
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        context.l10n.walkiePlan_trialFullAccess,
                                        style: TextStyle(
                                          fontSize: _sp(10),
                                          color: subtitleColor,
                                          fontFamily: FontFamily.interRegular,
                                          height: 1.25,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 1,
                            margin: EdgeInsets.symmetric(horizontal: 8.w),
                            color: const Color(0xFFECEBFA),
                          ),
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 42.w.clamp(36.0, 46.0),
                                  height: 42.w.clamp(36.0, 46.0),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF0EFFF),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    CupertinoIcons.hourglass,
                                    color: primaryColor,
                                    size: _sp(20),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      reausabletext(
                                        context.l10n.walkiePlan_trial7DaysPeriod,
                                        fontsize: _sp(13),
                                        fontfamily: FontFamily.interBold,
                                        color: textColor,
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        context.l10n.walkiePlan_trialUseAnytime7Days,
                                        style: TextStyle(
                                          fontSize: _sp(10),
                                          color: subtitleColor,
                                          fontFamily: FontFamily.interRegular,
                                          height: 1.25,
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
                  ),
                  SizedBox(height: 16.h),
                  reausabletext(
                    context.l10n.walkiePlan_trialWhatYouCanDo,
                    fontsize: _sp(15),
                    fontfamily: FontFamily.interBold,
                    color: textColor,
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTrialMiniFeature(
                          icon: Icons.groups_rounded,
                          title: context.l10n.walkiePlan_trialFeatGroupComm,
                          desc: context.l10n.walkiePlan_trialFeatGroupCommDesc,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _buildTrialMiniFeature(
                          icon: Icons.all_inclusive_rounded,
                          title: context.l10n.walkiePlan_trialFeatUnlimited,
                          desc: context.l10n.walkiePlan_trialFeatUnlimitedDesc,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTrialMiniFeature(
                          icon: Icons.mic_rounded,
                          title: context.l10n.walkiePlan_trialFeatPtt,
                          desc: context.l10n.walkiePlan_trialFeatPttDesc,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _buildTrialMiniFeature(
                          icon: Icons.sensors_rounded,
                          title: context.l10n.walkiePlan_trialFeatClearAudio,
                          desc: context.l10n.walkiePlan_trialFeatClearAudioDesc,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.w,
                      vertical: 10.h,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4F3FF),
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          color: primaryColor,
                          size: _sp(19),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Text(
                            context.l10n.walkiePlan_trialNoPaymentNow(controller.priceLabel),
                            style: TextStyle(
                              fontSize: _sp(11),
                              color: const Color(0xFF5B5299),
                              fontFamily: FontFamily.interMedium,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  SizedBox(
                    width: double.infinity,
                    height: 50.h.clamp(46.0, 56.0),
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () async {
                        try {
                          await TrialOverviewRepo.startModuleTrial('walkie');
                          await controller.fetchOverview();
                        } catch (e) {
                          Utils().fluttertoast(e.toString());
                          return;
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        Get.to(() => const WalkieGroupSelectScreen());
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: _sp(22),
                          ),
                          SizedBox(width: 8.w),
                          Flexible(
                            child: reausabletext(
                              context.l10n.walkiePlan_trialStartFreeTrial(controller.trialDurationHuman),
                              fontsize: _sp(15.5),
                              fontfamily: FontFamily.interBold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Center(
                    child: reausabletext(
                      context.l10n.walkiePlan_trialNoCardRequired,
                      fontsize: _sp(11),
                      color: subtitleColor,
                      align: TextAlign.center,
                    ),
                  ),
                  SizedBox(height: 14.h),
                ],
              ),
            ),
          ),
        );

        if (isWideScreen) {
          return Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              child: sheet,
            ),
          );
        }

        return sheet;
      },
    );
  }

  Widget _buildTrialMiniFeature({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10.w,
        vertical: 12.h,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: const Color(0xFFECEBFA),
          width: 1.0,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EFFF),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(
              icon,
              color: primaryColor,
              size: _sp(19),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                reausabletext(
                  title,
                  fontsize: _sp(12.5),
                  fontfamily: FontFamily.interBold,
                  color: textColor,
                ),
                SizedBox(height: 2.h),
                Text(
                  desc,
                  style: TextStyle(
                    fontSize: _sp(10.5),
                    color: subtitleColor,
                    fontFamily: FontFamily.interRegular,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
