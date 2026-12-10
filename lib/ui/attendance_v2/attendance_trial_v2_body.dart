import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_history_screen.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only v2 presentation body for AttendancePlan & Trial (Screenshots 01 & 06).
class AttendanceTrialV2Body extends StatelessWidget {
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

  AttendanceOwnedSubscriptionModel? get _activeOwnedSub {
    final list = myPlan?.myOwnedSubscriptions;
    if (list == null || list.isEmpty) return null;
    for (final sub in list) {
      if (sub.status != 'expired') return sub;
    }
    return null;
  }

  int? _resolveGroupId() {
    if (groupId != null && groupId! > 0) return groupId;
    final assignedPlans = myPlan?.myAssignedPlans;
    if (assignedPlans != null && assignedPlans.isNotEmpty) {
      return assignedPlans.first.groupId;
    }
    return null;
  }

  void _openAttendanceHistory(BuildContext context) {
    if (onOpenHistory != null) {
      onOpenHistory!();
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
              decoration: BoxDecoration(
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
              Expanded(
                child: loading
                    ? _buildSkeleton()
                    : error != null
                    ? _buildErrorState()
                    : _buildContent(context),
              ),
              if (!loading && error == null) _buildBottomActions(),
            ],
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
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 92.h,
                  decoration: AttendanceV2Theme.cardDecoration(),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Container(
                  height: 92.h,
                  decoration: AttendanceV2Theme.cardDecoration(),
                ),
              ),
            ],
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
                error!,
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
                onPressed: onRetry,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final activeSub = _activeOwnedSub;
    final seatsUsed = activeSub?.seatsUsed ?? initialStatus?.seatsUsed ?? 0;
    final purchasedSeats =
        activeSub?.purchasedSeats ?? initialStatus?.purchasedSeats ?? 0;

    return RefreshIndicator(
      color: AttendanceV2Theme.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
        children: [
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
            child: _buildQuickActionTiles(),
          ),
          SizedBox(height: 12.h),
          AttendanceV2Entrance(
            delay: const Duration(milliseconds: 120),
            child: _buildFeaturesCard(),
          ),
          if (myPlan?.myOwnedSubscriptions.isNotEmpty ?? false) ...[
            SizedBox(height: 18.h),
            Text(
              'My Purchased Subscriptions',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15.sp,
                color: AttendanceV2Theme.textPrimary,
              ),
            ),
            SizedBox(height: 10.h),
            ...myPlan!.myOwnedSubscriptions.map(_buildOwnedSubCard),
          ],
          if (myPlan?.myAssignedPlans.isNotEmpty ?? false) ...[
            SizedBox(height: 18.h),
            Text(
              'Plans Assigned to Me',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15.sp,
                color: AttendanceV2Theme.textPrimary,
              ),
            ),
            SizedBox(height: 10.h),
            ...myPlan!.myAssignedPlans.map(_buildAssignedSeatCard),
          ],
        ],
      ),
    );
  }

  Widget _buildHeroCard(AttendanceOwnedSubscriptionModel? activeSub) {
    final hasActiveSub = activeSub != null;
    final bool isNotStarted = !hasActiveSub && !trialActive && canStartTrial;
    final gradient = hasActiveSub
        ? AttendanceV2Theme.heroSuccessGradient
        : (trialActive || isNotStarted
        ? AttendanceV2Theme.heroPurpleGradient
        : AttendanceV2Theme.heroExpiredGradient);

    final int ringDays = hasActiveSub ? activeSub.daysRemaining : (isNotStarted ? 7 : trialDays);
    final int ringMax = hasActiveSub ? 30 : 7;
    final String headline = hasActiveSub
        ? '${activeSub.planName} active'
        : (trialActive
        ? '7-Day Free Trial Active'
        : (isNotStarted
        ? '7-Day Free Trial Available'
        : '7-Day Free Trial Expired'));

    final String? dateSubline = hasActiveSub
        ? 'Valid till ${formatDate(activeSub.expiresAt)}'
        : (myPlan?.trialExpiresAt != null && myPlan!.trialExpiresAt!.isNotEmpty
        ? '${trialActive ? 'Ends' : 'Ended'} ${formatDate(myPlan!.trialExpiresAt)}'
        : (isNotStarted ? 'Starts only when you click Start Trial' : null));

    final String bodyText = hasActiveSub
        ? 'Seats: ${activeSub.seatsUsed} / ${activeSub.purchasedSeats} assigned'
        : (trialActive
        ? 'During your 7-day trial you can create Attendance as Admin & mark Attendance as Member. Upgrade anytime for your team.'
        : (isNotStarted
        ? 'Try Attendance free for 7 days! Create Attendance as Admin & mark Attendance as Member.'
        : 'Your 7-day trial has ended. Purchase a member-wise plan or ask your Group Admin to assign you a seat.'));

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
          if (isNotStarted && onStartTrial != null) ...[
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              height: 44.h.clamp(40.0, 48.0),
              child: ElevatedButton.icon(
                onPressed: startingTrial ? null : onStartTrial,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AttendanceV2Theme.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                icon: startingTrial
                    ? SizedBox(
                        width: 16.w,
                        height: 16.w,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AttendanceV2Theme.primary,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 20),
                label: Text(
                  startingTrial ? 'Starting Trial...' : 'Start 7-Day Free Trial',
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
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Row(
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
    );
  }

  Widget _buildQuickActionTiles() {
    return Row(
      children: [
        Expanded(
          child: _quickTile(
            icon: Icons.group_add_outlined,
            iconBg: const Color(0xFFE9FBF3),
            iconColor: AttendanceV2Theme.successHero,
            title: 'Members',
            subtitle: 'Assign & manage',
            onTap: onOpenAssignMembers,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _quickTile(
            icon: Icons.workspace_premium_rounded,
            iconBg: const Color(0xFFFEF3C7),
            iconColor: const Color(0xFFD97706),
            title: 'Plans',
            subtitle: 'View packages',
            onTap: onOpenPlans,
          ),
        ),
      ],
    );
  }

  Widget _quickTile({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.r),
        child: Container(
          padding: EdgeInsets.all(16.w),
          decoration: AttendanceV2Theme.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(icon, color: iconColor, size: 20.sp),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14.5.sp,
                  fontWeight: FontWeight.w600,
                  color: AttendanceV2Theme.textPrimary,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontWeight: FontWeight.w400,
                  color: AttendanceV2Theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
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
    return Container(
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
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isExp
                      ? AttendanceV2Theme.errorBg
                      : const Color(0xFFE9FBF3),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  isExp ? 'Expired' : '${sub.daysRemaining}d left',
                  style: TextStyle(
                    color: isExp
                        ? AttendanceV2Theme.errorRed
                        : AttendanceV2Theme.successHero,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Seats: ${sub.seatsUsed} / ${sub.purchasedSeats} assigned • Valid till ${formatDate(sub.expiresAt)}',
            style: TextStyle(
              color: AttendanceV2Theme.textSecondary,
              fontSize: 12.sp,
              fontWeight: FontWeight.w400,
            ),
          ),
          if (!isExp || sub.status == 'expiring_soon') ...[
            SizedBox(height: 12.h),
            Row(
              children: [
                if (!isExp)
                  Expanded(
                    child: AttendanceV2OutlineButton(
                      height: 44,
                      icon: Icons.group_add_outlined,
                      label: 'Assign Members',
                      onPressed: () => onOpenSubAssign(sub),
                    ),
                  ),
                if (!isExp && sub.status == 'expiring_soon')
                  SizedBox(width: 10.w),
                if (isExp || sub.status == 'expiring_soon')
                  Expanded(
                    child: AttendanceV2PrimaryButton(
                      label: 'Renew Plan',
                      onPressed: () => onRenewSub(sub),
                    ),
                  ),
              ],
            ),
          ],
        ],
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
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isBad
                      ? AttendanceV2Theme.errorBg
                      : const Color(0xFFE9FBF3),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  seat.status == 'removed'
                      ? 'Revoked'
                      : seat.status == 'expired'
                      ? 'Expired'
                      : '${seat.daysRemaining}d left',
                  style: TextStyle(
                    color: isBad
                        ? AttendanceV2Theme.errorRed
                        : AttendanceV2Theme.successHero,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Assigned by ${seat.assignedByName} • Valid till ${formatDate(seat.expiresAt)}',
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
              onPressed: onOpenAssignMembers,
            ),
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              label: 'View Packages & Upgrade',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: onOpenPlans,
            ),
          ),
        ],
      ),
    );
  }
}