import 'package:fgtracker/app/global_widget/auto_renew_manage_row.dart';
import 'package:fgtracker/app/global_widget/plan_status_badge.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only v2 presentation body for AttendancePlan & Trial (Screenshots 01 & 06).
class AttendanceTrialV2Body extends StatefulWidget {
  final bool loading;
  final String? error;
  final AttendanceMyPlanModel? myPlan;
  final AttendanceSubscriptionStatusModel? initialStatus;
  final bool trialActive;
  final int trialDays;
  final bool canStartTrial;
  final bool startingTrial;
  final VoidCallback? onStartTrial;
  final int? groupId;
  final String Function(String? iso) formatDate;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final VoidCallback onOpenPlans;
  final VoidCallback onOpenAssignMembers;
  final VoidCallback? onOpenHistory;
  final void Function(AttendanceOwnedSubscriptionModel sub) onOpenSubAssign;
  final void Function(AttendanceOwnedSubscriptionModel sub) onRenewSub;

  const AttendanceTrialV2Body({
    super.key,
    required this.loading,
    required this.error,
    required this.myPlan,
    required this.initialStatus,
    required this.trialActive,
    required this.trialDays,
    this.canStartTrial = false,
    this.startingTrial = false,
    this.onStartTrial,
    this.groupId,
    required this.formatDate,
    required this.onRefresh,
    required this.onRetry,
    required this.onOpenPlans,
    required this.onOpenAssignMembers,
    this.onOpenHistory,
    required this.onOpenSubAssign,
    required this.onRenewSub,
  });

  @override
  State<AttendanceTrialV2Body> createState() => _AttendanceTrialV2BodyState();
}

class _AttendanceTrialV2BodyState extends State<AttendanceTrialV2Body> {
  int _selectedTab = 0; // 0 = Overview, 1 = My Plans, 2 = Assigned

  AttendanceOwnedSubscriptionModel? get _activeOwnedSub {
    final list = widget.myPlan?.myOwnedSubscriptions;
    if (list == null || list.isEmpty) return null;
    for (final sub in list) {
      if (sub.status != 'expired') return sub;
    }
    return null;
  }

  AttendanceOwnedSubscriptionModel? get _latestExpiredOwnedSub {
    final list = widget.myPlan?.myOwnedSubscriptions;
    if (list == null || list.isEmpty) return null;
    for (final sub in list) {
      if (sub.status == 'expired') return sub;
    }
    return null;
  }

  AttendanceAssignedSeatModel? get _activeAssignedSeat {
    final list = widget.myPlan?.myAssignedPlans;
    if (list == null || list.isEmpty) return null;
    for (final seat in list) {
      if (seat.status != 'expired' && seat.status != 'removed') return seat;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      appBar: SafeAppBar(
        title: context.l10n.att_attendancePlanAndTrial,
        subtitle: context.l10n.att_manageSeatsAndSubscription,
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              if (!widget.loading && widget.error == null) _buildTabBar(),
              Expanded(
                child: widget.loading
                    ? _buildSkeleton()
                    : widget.error != null
                        ? _buildErrorState()
                        : _buildContent(context),
              ),
              if (!widget.loading && widget.error == null)
                _buildBottomActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    final ownedCount = widget.myPlan?.myOwnedSubscriptions.length ?? 0;
    final assignedCount = widget.myPlan?.myAssignedPlans.length ?? 0;

    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 8.h),
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: const Color(0xFFEEF2FF),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Row(
          children: [
            _tabItem(index: 0, label: context.l10n.att_overview),
            _tabItem(
              index: 1,
              label: ownedCount > 0
                  ? context.l10n.att_myPlansCount(ownedCount)
                  : context.l10n.att_myPlans,
            ),
            _tabItem(
              index: 2,
              label: assignedCount > 0
                  ? context.l10n.att_assignedCount(assignedCount)
                  : context.l10n.att_assigned,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabItem({required int index, required String label}) {
    final selected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(vertical: 9.h, horizontal: 6.w),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AttendanceV2Theme.primary.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected
                  ? AttendanceV2Theme.primary
                  : AttendanceV2Theme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
        children: [
          Container(
            height: 150.h,
            decoration: BoxDecoration(
              color: AttendanceV2Theme.tintDeep,
              borderRadius: BorderRadius.circular(22.r),
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: AttendanceV2Theme.cardDecoration(),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.l10n.att_memberSeatsTitle,
                        style: TextStyle(fontSize: 15.sp)),
                    SizedBox(height: 4.h),
                    Text(context.l10n.att_manageTeamSeats,
                        style: TextStyle(fontSize: 12.sp)),
                  ],
                ),
                Text('0 / 0', style: TextStyle(fontSize: 18.sp)),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            height: 120.h,
            decoration: AttendanceV2Theme.cardDecoration(),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: AttendanceV2Theme.cardDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 40.sp,
                color: AttendanceV2Theme.errorRed,
              ),
              SizedBox(height: 12.h),
              Text(
                widget.error!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w400,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
              SizedBox(height: 16.h),
              AttendanceV2PrimaryButton(
                label: context.l10n.common_retry,
                onPressed: widget.onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final activeSub = _activeOwnedSub;
    final seatsUsed =
        activeSub?.seatsUsed ?? widget.initialStatus?.seatsUsed ?? 0;
    final purchasedSeats =
        activeSub?.purchasedSeats ?? widget.initialStatus?.purchasedSeats ?? 0;

    return RefreshIndicator(
      color: AttendanceV2Theme.primary,
      onRefresh: widget.onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
        children: [
          if (_selectedTab == 0) ...[
            AttendanceV2Entrance(
              child: _buildHeroCard(activeSub),
            ),
            SizedBox(height: 12.h),
            AttendanceV2Entrance(
              delay: const Duration(milliseconds: 50),
              child: _buildMemberSeatsCard(seatsUsed, purchasedSeats),
            ),
            SizedBox(height: 12.h),
            AttendanceV2Entrance(
              delay: const Duration(milliseconds: 90),
              child: _buildSectionSummaryCard(),
            ),
            SizedBox(height: 12.h),
            AttendanceV2Entrance(
              delay: const Duration(milliseconds: 120),
              child: _buildFeaturesCard(),
            ),
          ] else if (_selectedTab == 1) ...[
            _buildMyPlansTab(),
          ] else ...[
            _buildAssignedPlansTab(),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionSummaryCard() {
    final ownedCount = widget.myPlan?.myOwnedSubscriptions.length ?? 0;
    final assignedCount = widget.myPlan?.myAssignedPlans.length ?? 0;

    return Row(
      children: [
        Expanded(
          child: _summarySwitchTile(
            icon: Icons.workspace_premium_rounded,
            iconBg: const Color(0xFFFEF3C7),
            iconColor: const Color(0xFFD97706),
            title: context.l10n.att_myPlans,
            countLabel: ownedCount == 0
                ? context.l10n.att_noActivePlans
                : context.l10n.att_subscriptionsCount(ownedCount),
            onTap: () => setState(() => _selectedTab = 1),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _summarySwitchTile(
            icon: Icons.verified_user_outlined,
            iconBg: const Color(0xFFE9FBF3),
            iconColor: AttendanceV2Theme.successHero,
            title: context.l10n.att_assignedToMe,
            countLabel: assignedCount == 0
                ? context.l10n.att_noAssignedSeats
                : context.l10n.att_groupSeatsCount(assignedCount),
            onTap: () => setState(() => _selectedTab = 2),
          ),
        ),
      ],
    );
  }

  Widget _summarySwitchTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String countLabel,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18.r),
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: AttendanceV2Theme.cardDecoration(),
          child: Row(
            children: [
              Container(
                width: 36.w,
                height: 36.w,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(icon, color: iconColor, size: 18.sp),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.sp,
                        fontWeight: FontWeight.w600,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      countLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: AttendanceV2Theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18.sp,
                color: AttendanceV2Theme.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMyPlansTab() {
    final owned = widget.myPlan?.myOwnedSubscriptions ?? const [];
    if (owned.isEmpty) {
      return _buildEmptyState(
        icon: Icons.workspace_premium_outlined,
        title: context.l10n.att_noPurchasedSubscriptions,
        subtitle: context.l10n.att_noPurchasedSubscriptionsDesc,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Text(
            context.l10n.att_myPurchasedSubscriptions,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15.sp,
              color: AttendanceV2Theme.textPrimary,
            ),
          ),
        ),
        ...owned.map(_buildOwnedSubCard),
      ],
    );
  }

  Widget _buildAssignedPlansTab() {
    final assigned = widget.myPlan?.myAssignedPlans ?? const [];
    if (assigned.isEmpty) {
      return _buildEmptyState(
        icon: Icons.badge_outlined,
        title: context.l10n.att_noPlansAssignedToYou,
        subtitle: context.l10n.att_noPlansAssignedToYouDesc,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Text(
            context.l10n.att_plansAssignedToMe,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 15.sp,
              color: AttendanceV2Theme.textPrimary,
            ),
          ),
        ),
        ...assigned.map(_buildAssignedSeatCard),
      ],
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 32.h),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Column(
        children: [
          Container(
            width: 56.w,
            height: 56.w,
            decoration: const BoxDecoration(
              color: AttendanceV2Theme.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 28.sp, color: AttendanceV2Theme.primary),
          ),
          SizedBox(height: 14.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              fontWeight: FontWeight.w600,
              color: AttendanceV2Theme.textPrimary,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              height: 1.45,
              color: AttendanceV2Theme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(AttendanceOwnedSubscriptionModel? activeSub) {
    final hasActiveSub = activeSub != null;
    final expiredSub = hasActiveSub ? null : _latestExpiredOwnedSub;
    final activeAssigned = hasActiveSub ? null : _activeAssignedSeat;
    final starterOffer = widget.myPlan?.starterOffer;
    final bool isStarterEligible =
        !hasActiveSub && !widget.trialActive && (starterOffer?.eligible ?? false) && expiredSub == null;
    final bool isNotStarted =
        !hasActiveSub && !widget.trialActive && (widget.canStartTrial || isStarterEligible) && expiredSub == null;
    final bool isPaidExpired =
        !hasActiveSub && !widget.trialActive && expiredSub != null;
    final bool isExpiringSoon =
        hasActiveSub && activeSub.status == 'expiring_soon';

    final gradient = hasActiveSub
        ? AttendanceV2Theme.heroSuccessGradient
        : (widget.trialActive || isNotStarted
            ? AttendanceV2Theme.heroPurpleGradient
            : AttendanceV2Theme.heroExpiredGradient);

    final int ringDays = hasActiveSub
        ? activeSub.daysRemaining
        : (isNotStarted ? (isStarterEligible ? 30 : 7) : (isPaidExpired ? 0 : widget.trialDays));
    final int ringMax = hasActiveSub
        ? (activeSub.daysRemaining > 30 ? activeSub.daysRemaining : 30)
        : (isPaidExpired || isStarterEligible ? 30 : 7);

    final String headline = hasActiveSub
        ? (isExpiringSoon
            ? context.l10n.att_planExpiringSoon(activeSub.planName)
            : context.l10n.att_planActive(activeSub.planName))
        : (widget.trialActive
            ? context.l10n.att_sevenDayFreeTrialActive
            : (isStarterEligible
                ? context.l10n
                    .att_firstMonthAtPrice(starterOffer!.formattedPrice)
                : (isNotStarted
                    ? context.l10n.att_freeTrialAvailable
                    : (isPaidExpired
                        ? context.l10n.att_planExpired(expiredSub.planName)
                        : context.l10n.att_sevenDayFreeTrialExpired))));

    final String? dateSubline = hasActiveSub
        ? context.l10n.att_validTillDate(widget.formatDate(activeSub.expiresAt))
        : (isPaidExpired
            ? context.l10n
                .att_expiredOnDate(widget.formatDate(expiredSub.expiresAt))
            : (widget.myPlan?.trialExpiresAt != null &&
                    widget.myPlan!.trialExpiresAt!.isNotEmpty
                ? (widget.trialActive
                    ? context.l10n
                        .att_endsDate(widget.formatDate(widget.myPlan!.trialExpiresAt))
                    : context.l10n.att_endedDate(
                        widget.formatDate(widget.myPlan!.trialExpiresAt)))
                : (isStarterEligible && starterOffer?.renewalPlan != null
                    ? context.l10n.att_thenRenewsMonthlyAt(
                        starterOffer!.renewalPlan!.formattedPrice)
                    : (isNotStarted
                        ? context.l10n.att_startsOnlyWhenYouSubscribe
                        : null))));

    final String bodyText = hasActiveSub
        ? context.l10n.att_seatsAssignedSummary(
            activeSub.seatsUsed, activeSub.purchasedSeats)
        : (widget.trialActive
            ? context.l10n.att_trialActiveBody
            : (isStarterEligible
                ? context.l10n
                    .att_starterOfferBody(starterOffer!.formattedPrice)
                : (isNotStarted
                    ? context.l10n.att_trialNotStartedBody
                    : (isPaidExpired
                        ? context.l10n.att_paidExpiredBody(expiredSub.planName)
                        : (activeAssigned != null
                            ? context.l10n.att_trialEndedWithAssignedSeat(
                                activeAssigned.groupName,
                                activeAssigned.daysRemaining,
                              )
                            : context.l10n.att_trialEndedBody)))));

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: (hasActiveSub
                    ? AttendanceV2Theme.successHero
                    : AttendanceV2Theme.primary)
                .withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AttendanceV2RingIndicator(
                days: ringDays,
                maxDays: ringMax,
                unitLabel: context.l10n.att_daysUnit,
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.attendance_title,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: 3.h),
                    Text(
                      headline,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                    if (dateSubline != null) ...[
                      SizedBox(height: 4.h),
                      Text(
                        dateSubline,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.90),
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            bodyText,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          if (hasActiveSub && activeSub.autoRenew) ...[
            SizedBox(height: 10.h),
            AutoRenewManageRow(
              module: 'attendance',
              subscriptionId: activeSub.id,
              autoRenew: activeSub.autoRenew,
              lightOnDark: true,
              onCancelled: () {
                widget.onRefresh();
              },
            ),
          ],
          if (isNotStarted && widget.onStartTrial != null) ...[
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              height: 44.h.clamp(40.0, 48.0),
              child: ElevatedButton.icon(
                onPressed: widget.startingTrial ? null : widget.onStartTrial,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AttendanceV2Theme.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                icon: widget.startingTrial
                    ? SizedBox(
                        width: 16.w,
                        height: 16.w,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AttendanceV2Theme.primary,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 20),
                label: Text(
                  widget.startingTrial
                      ? context.l10n.att_activating
                      : (isStarterEligible
                          ? context.l10n.att_startFirstMonthAtPrice(
                              starterOffer!.formattedPrice)
                          : context.l10n.att_startSevenDayFreeTrial),
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else if ((isPaidExpired ? expiredSub : activeSub) != null &&
              (isPaidExpired || isExpiringSoon)) ...[
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              height: 44.h.clamp(40.0, 48.0),
              child: ElevatedButton.icon(
                onPressed: () {
                  final target = isPaidExpired ? expiredSub : activeSub;
                  if (target != null) widget.onRenewSub(target);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: isPaidExpired
                      ? AttendanceV2Theme.errorRed
                      : AttendanceV2Theme.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                icon: const Icon(Icons.autorenew_rounded, size: 20),
                label: Text(
                  context.l10n.att_renewPlan,
                  style: TextStyle(
                    fontSize: 13.5.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberSeatsCard(int seatsUsed, int purchasedSeats) {
    final ratio =
        purchasedSeats > 0 ? (seatsUsed / purchasedSeats).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 42.w,
                height: 42.w,
                decoration: BoxDecoration(
                  color: AttendanceV2Theme.tint,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Icon(
                  Icons.event_seat_rounded,
                  color: AttendanceV2Theme.primary,
                  size: 20.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.att_memberSeatsTitle,
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      purchasedSeats > 0
                          ? context.l10n.att_seatsAssignedFree(
                              seatsUsed,
                              (purchasedSeats - seatsUsed)
                                  .clamp(0, purchasedSeats),
                            )
                          : context.l10n.att_buySeatsToAddTeam,
                      style: TextStyle(
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w400,
                        color: AttendanceV2Theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                '$seatsUsed/$purchasedSeats',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w600,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
            ],
          ),
          if (purchasedSeats > 0) ...[
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(8.r),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6.h,
                backgroundColor: AttendanceV2Theme.tint,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AttendanceV2Theme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeaturesCard() {
    final items = [
      context.l10n.att_featureCreateAsAdmin,
      context.l10n.att_featureMembersCheckInOut,
      context.l10n.att_featureDailyMonthlyReports,
    ];
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final isLast = entry.key == items.length - 1;
          return Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0 : 10.h),
            child: Row(
              children: [
                Container(
                  width: 22.w,
                  height: 22.w,
                  decoration: const BoxDecoration(
                    color: AttendanceV2Theme.tint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 13.sp,
                    color: AttendanceV2Theme.primary,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Text(
                    entry.value,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontWeight: FontWeight.w500,
                      color: AttendanceV2Theme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOwnedSubCard(AttendanceOwnedSubscriptionModel sub) {
    final isExp = sub.status == 'expired';
    final ratio = sub.purchasedSeats > 0
        ? (sub.seatsUsed / sub.purchasedSeats).clamp(0.0, 1.0)
        : 0.0;

    return InkWell(
      onTap: !isExp ? () => widget.onOpenSubAssign(sub) : null,
      borderRadius: BorderRadius.circular(20.r),
      child: Container(
        margin: EdgeInsets.only(bottom: 12.h),
        padding: EdgeInsets.all(16.w),
        decoration: AttendanceV2Theme.cardDecoration(
          borderColor: isExp
              ? AttendanceV2Theme.errorBorder
              : AttendanceV2Theme.cardBorder,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    sub.planName,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5.sp,
                      color: AttendanceV2Theme.textPrimary,
                    ),
                  ),
                ),
                AppPlanStatusBadge.fromStatus(
                  sub.status,
                  daysRemaining: sub.daysRemaining,
                ),
              ],
            ),
            SizedBox(height: 8.h),
            Text(
              '${context.l10n.att_seatsAssignedSummary(sub.seatsUsed, sub.purchasedSeats)} • ${context.l10n.att_validTillDate(widget.formatDate(sub.expiresAt))}',
              style: TextStyle(
                color: AttendanceV2Theme.textSecondary,
                fontSize: 12.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
            if (sub.purchasedSeats > 0) ...[
              SizedBox(height: 10.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 5.h,
                  backgroundColor: AttendanceV2Theme.tint,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isExp
                        ? AttendanceV2Theme.errorRed
                        : AttendanceV2Theme.primary,
                  ),
                ),
              ),
            ],
            if (isExp || sub.status == 'expiring_soon') ...[
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                child: AttendanceV2PrimaryButton(
                  label: context.l10n.att_renewPlan,
                  onPressed: () => widget.onRenewSub(sub),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAssignedSeatCard(AttendanceAssignedSeatModel seat) {
    final isBad = seat.status == 'expired' || seat.status == 'removed';
    return Container(
      margin: EdgeInsets.only(bottom: 12.h),
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(
        borderColor: isBad
            ? AttendanceV2Theme.errorBorder
            : AttendanceV2Theme.cardBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: isBad
                      ? AttendanceV2Theme.errorBg
                      : const Color(0xFFE9FBF3),
                  borderRadius: BorderRadius.circular(11.r),
                ),
                child: Icon(
                  Icons.verified_user_outlined,
                  size: 20.sp,
                  color: isBad
                      ? AttendanceV2Theme.errorRed
                      : AttendanceV2Theme.successHero,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      seat.planName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5.sp,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      seat.groupName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: AttendanceV2Theme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              AppPlanStatusBadge.fromStatus(
                seat.status,
                daysRemaining: seat.daysRemaining,
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: _assignedDetailTile(
                  icon: Icons.event_available_rounded,
                  label: 'Valid Until',
                  value: widget.formatDate(seat.expiresAt),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _assignedDetailTile(
                  icon: Icons.schedule_rounded,
                  label: 'Billing Cycle',
                  value: seat.billingInterval.toUpperCase(),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 15.sp,
                  color: AttendanceV2Theme.textSecondary,
                ),
                SizedBox(width: 6.w),
                Expanded(
                  child: Text(
                    context.l10n.att_assignedBy(seat.assignedByName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: AttendanceV2Theme.textSecondary,
                    ),
                  ),
                ),
                if (seat.startsAt!.isNotEmpty)
                  Text(
                    '• ${widget.formatDate(seat.startsAt)}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AttendanceV2Theme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _assignedDetailTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFF1F5F9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13.sp, color: AttendanceV2Theme.successHero),
              SizedBox(width: 5.w),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w500,
                    color: AttendanceV2Theme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5.sp,
              fontWeight: FontWeight.w700,
              color: AttendanceV2Theme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return AttendanceV2BottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: AttendanceV2OutlineButton(
              icon: Icons.group_add_outlined,
              label: context.l10n.att_assignManageMembers,
              onPressed: widget.onOpenAssignMembers,
            ),
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              label: context.l10n.att_viewPackagesAndUpgrade,
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: widget.onOpenPlans,
            ),
          ),
        ],
      ),
    );
  }
}
