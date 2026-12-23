import 'package:fgtracker/app/global_widget/plan_status_badge.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_history_screen.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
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

  int? _resolveGroupId() {
    if (widget.groupId != null && widget.groupId! > 0) return widget.groupId;
    final assignedPlans = widget.myPlan?.myAssignedPlans;
    if (assignedPlans != null && assignedPlans.isNotEmpty) {
      return assignedPlans.first.groupId;
    }
    return null;
  }

  void _openAttendanceHistory(BuildContext context) {
    if (widget.onOpenHistory != null) {
      widget.onOpenHistory!();
      return;
    }
    final resolvedId = _resolveGroupId();
    if (resolvedId == null || resolvedId <= 0) {
      AttendanceFeedbackDialog.showWarning(
        context: context,
        title: 'Group Not Found',
        message: 'Group not found for attendance history.',
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttendanceHistoryScreen(
          groupId: resolvedId,
          isAdmin: true,
        ),
      ),
    );
  }

  Widget _buildAppBarHistoryAction(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(right: 12.w),
      child: Semantics(
        button: true,
        label: 'Attendance history',
        child: Tooltip(
          message: 'Attendance history',
          child: InkWell(
            onTap: () => _openAttendanceHistory(context),
            borderRadius: BorderRadius.circular(100.r),
            child: Container(
              width: 40.w,
              height: 40.w,
              decoration: const BoxDecoration(
                color: AttendanceV2Theme.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.receipt_long_rounded,
                color: AttendanceV2Theme.primary,
                size: 20.sp,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      appBar: SafeAppBar(
        title: 'Attendance Plan & Trial',
        subtitle: 'Manage seats & subscription',
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
        actions: [_buildAppBarHistoryAction(context)],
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
            _tabItem(index: 0, label: 'Overview'),
            _tabItem(
              index: 1,
              label: ownedCount > 0 ? 'My Plans ($ownedCount)' : 'My Plans',
            ),
            _tabItem(
              index: 2,
              label: assignedCount > 0
                  ? 'Assigned ($assignedCount)'
                  : 'Assigned',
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
                    Text('Member seats', style: TextStyle(fontSize: 15.sp)),
                    SizedBox(height: 4.h),
                    Text('Manage team seats',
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
                label: 'Retry',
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
            title: 'My Plans',
            countLabel: ownedCount == 0
                ? 'No active plans'
                : '$ownedCount ${ownedCount == 1 ? 'subscription' : 'subscriptions'}',
            onTap: () => setState(() => _selectedTab = 1),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _summarySwitchTile(
            icon: Icons.verified_user_outlined,
            iconBg: const Color(0xFFE9FBF3),
            iconColor: AttendanceV2Theme.successHero,
            title: 'Assigned to Me',
            countLabel: assignedCount == 0
                ? 'No assigned seats'
                : '$assignedCount ${assignedCount == 1 ? 'group seat' : 'group seats'}',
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
        title: 'No Purchased Subscriptions',
        subtitle:
            'You haven\'t purchased an Attendance plan yet. Tap "View Packages & Upgrade" below to choose a plan for your team.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Text(
            'My Purchased Subscriptions',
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
        title: 'No Plans Assigned to You',
        subtitle:
            'When a Group Admin assigns an Attendance seat to you, it will appear here with your validity and group details.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Text(
            'Plans Assigned to Me',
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
            ? '${activeSub.planName} Expiring Soon'
            : '${activeSub.planName} Active')
        : (widget.trialActive
            ? '7-Day Free Trial Active'
            : (isStarterEligible
                ? '1st Month @ ${starterOffer!.formattedPrice}'
                : (isNotStarted
                    ? '7-Day Free Trial Available'
                    : (isPaidExpired
                        ? '${expiredSub.planName} Expired'
                        : '7-Day Free Trial Expired'))));

    final String? dateSubline = hasActiveSub
        ? 'Valid till ${widget.formatDate(activeSub.expiresAt)}'
        : (isPaidExpired
            ? 'Expired on ${widget.formatDate(expiredSub.expiresAt)}'
            : (widget.myPlan?.trialExpiresAt != null &&
                    widget.myPlan!.trialExpiresAt!.isNotEmpty
                ? '${widget.trialActive ? 'Ends' : 'Ended'} ${widget.formatDate(widget.myPlan!.trialExpiresAt)}'
                : (isStarterEligible && starterOffer?.renewalPlan != null
                    ? 'Then renews monthly at ${starterOffer!.renewalPlan!.formattedPrice}'
                    : (isNotStarted ? 'Starts only when you subscribe' : null))));

    final String bodyText = hasActiveSub
        ? 'Seats: ${activeSub.seatsUsed} / ${activeSub.purchasedSeats} assigned'
        : (widget.trialActive
            ? 'During your 7-day trial you can create Attendance as Admin & mark Attendance as Member. Upgrade anytime for your team.'
            : (isStarterEligible
                ? 'Start Attendance for 1 month (1 seat) at just ${starterOffer!.formattedPrice}. Auto-renews monthly at normal price afterwards.'
                : (isNotStarted
                    ? 'Try Attendance free for 7 days! Create Attendance as Admin & mark Attendance as Member.'
                    : (isPaidExpired
                        ? 'Your ${expiredSub.planName} has expired. Renew now to restore Attendance creation & member seats.'
                        : (activeAssigned != null
                            ? 'Your 7-day trial has ended, but you have an active assigned seat in ${activeAssigned.groupName} (${activeAssigned.daysRemaining}d left).'
                            : 'Your 7-day trial has ended. Purchase a member-wise plan or ask your Group Admin to assign you a seat.')))));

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
                unitLabel: 'days',
              ),
              SizedBox(width: 16.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attendance',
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
                      ? 'Activating...'
                      : (isStarterEligible
                          ? 'Start 1st Month @ ${starterOffer!.formattedPrice}'
                          : 'Start 7-Day Free Trial'),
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
                  'Renew Plan',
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
                      'Member seats',
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AttendanceV2Theme.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      purchasedSeats > 0
                          ? '$seatsUsed assigned · ${(purchasedSeats - seatsUsed).clamp(0, purchasedSeats)} free'
                          : 'Buy seats to add your team',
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
    const items = [
      'Create attendance as admin',
      'Members check in & out',
      'Daily & monthly reports',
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
              'Seats: ${sub.seatsUsed} / ${sub.purchasedSeats} assigned • Valid till ${widget.formatDate(sub.expiresAt)}',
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
                  label: 'Renew Plan',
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
      margin: EdgeInsets.only(bottom: 10.h),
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${seat.planName} • ${seat.groupName}',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.sp,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
              ),
              AppPlanStatusBadge.fromStatus(
                seat.status,
                daysRemaining: seat.daysRemaining,
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Assigned by ${seat.assignedByName} • Valid till ${widget.formatDate(seat.expiresAt)}',
            style: TextStyle(
              color: AttendanceV2Theme.textSecondary,
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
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
              label: 'Assign / Manage Members',
              onPressed: widget.onOpenAssignMembers,
            ),
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              label: 'View Packages & Upgrade',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: widget.onOpenPlans,
            ),
          ),
        ],
      ),
    );
  }
}
