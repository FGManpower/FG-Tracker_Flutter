import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_assign_member_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_plan_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AttendanceTrialDetailsScreen extends StatefulWidget {
  final int? groupId;
  final List<dynamic>? groupMembers;
  final AttendanceSubscriptionStatusModel? initialStatus;

  const AttendanceTrialDetailsScreen({
    super.key,
    this.groupId,
    this.groupMembers,
    this.initialStatus,
  });

  @override
  State<AttendanceTrialDetailsScreen> createState() =>
      _AttendanceTrialDetailsScreenState();
}

class _AttendanceTrialDetailsScreenState
    extends State<AttendanceTrialDetailsScreen> {
  bool _loading = true;
  String? _error;
  AttendanceMyPlanModel? _myPlan;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final myPlan =
          await AttendanceSubscriptionRepo.getMyPlan(groupId: widget.groupId);
      if (!mounted) return;
      setState(() {
        _myPlan = myPlan;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _openPlans() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendancePlanDetailsScreen(
          groupId: widget.groupId,
          initialSeats: widget.initialStatus?.groupMemberCount ?? 5,
        ),
      ),
    );
    if (ok == true) {
      await _loadOverview();
      if (mounted && widget.groupId != null) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _renewSub(AttendanceOwnedSubscriptionModel sub) async {
    final plansRes =
        await AttendanceSubscriptionRepo.getPlans(currency: sub.currency);
    final match = plansRes.plans.where((p) => p.id == sub.planId).toList();
    if (!mounted) return;
    if (match.isEmpty && plansRes.plans.isEmpty) {
      Fluttertoast.showToast(msg: 'Plan no longer available. Pick a new plan.');
      _openPlans();
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceOrderSummaryScreen(
          plan: match.isNotEmpty ? match.first : plansRes.plans.first,
          purchasedSeats: sub.purchasedSeats,
          groupId: sub.groupId ?? widget.groupId,
          subscriptionId: sub.id,
          orderPurpose: 'renew_subscription',
        ),
      ),
    );
    if (ok == true) {
      await _loadOverview();
      if (mounted && widget.groupId != null) {
        Navigator.pop(context, true);
      }
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final trialActive = _myPlan?.trialStatus == 'active';
    final trialDays = _myPlan?.trialDaysRemaining ?? 0;

    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: AppBar(
        title: const Text('Attendance Plan & Trial'),
        backgroundColor: AppColors.primaryDarkblue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      SizedBox(height: 12.h),
                      ElevatedButton(
                        onPressed: _loadOverview,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _loadOverview,
                        child: ListView(
                          padding: EdgeInsets.all(16.w),
                          children: [
                            // 1. Free Trial Card (Walkie Parity)
                            Container(
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: trialActive
                                      ? const [
                                          Color(0xFF4F46E5),
                                          Color(0xFF7C3AED)
                                        ]
                                      : const [
                                          Color(0xFF475569),
                                          Color(0xFF334155)
                                        ],
                                ),
                                borderRadius: BorderRadius.circular(16.r),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        trialActive
                                            ? '7-Day Free Trial Active'
                                            : '7-Day Free Trial Expired',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16.sp,
                                        ),
                                      ),
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 10.w, vertical: 4.h),
                                        decoration: BoxDecoration(
                                          color: Colors.white
                                              .withValues(alpha: 0.2),
                                          borderRadius:
                                              BorderRadius.circular(20.r),
                                        ),
                                        child: Text(
                                          trialActive
                                              ? '$trialDays days left'
                                              : 'Ended',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 11.5.sp,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    trialActive
                                        ? 'During your 7-day trial you can create Attendance as Admin & mark Attendance as Member. Upgrade anytime for your team.'
                                        : 'Your 7-day trial has ended. Purchase a member-wise plan or ask your Group Admin to assign you a seat.',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 12.5.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // 2. Purchased Subscriptions (Admin / Buyer)
                            if (_myPlan?.myOwnedSubscriptions.isNotEmpty ??
                                false) ...[
                              SizedBox(height: 18.h),
                              Text(
                                'My Purchased Subscriptions',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.sp,
                                  color: AppColors.authTextNavy,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              ..._myPlan!.myOwnedSubscriptions.map((sub) {
                                final isExp = sub.status == 'expired';
                                return Container(
                                  margin: EdgeInsets.only(bottom: 12.h),
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                        color: isExp
                                            ? const Color(0xFFFCA5A5)
                                            : AppColors.textbordercolor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              sub.planName,
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.5.sp,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            isExp
                                                ? 'Expired'
                                                : '${sub.daysRemaining}d left',
                                            style: TextStyle(
                                              color: isExp
                                                  ? const Color(0xFFDC2626)
                                                  : const Color(0xFF16A34A),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4.h),
                                      Text(
                                        'Seats: ${sub.seatsUsed} / ${sub.purchasedSeats} assigned • Valid till ${_formatDate(sub.expiresAt)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 12.sp,
                                        ),
                                      ),
                                      SizedBox(height: 10.h),
                                      Row(
                                        children: [
                                          if (!isExp)
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                onPressed: () async {
                                                  await Navigator.of(context)
                                                      .push(
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          AttendanceAssignMemberScreen(
                                                        groupId:
                                                            widget.groupId ??
                                                                sub.groupId,
                                                        subscriptionId: sub.id,
                                                        purchasedSeats:
                                                            sub.purchasedSeats,
                                                        groupMembers:
                                                            widget.groupMembers,
                                                      ),
                                                    ),
                                                  );
                                                  _loadOverview();
                                                },
                                                icon: const Icon(
                                                    Icons.group_add_outlined,
                                                    size: 18),
                                                label: const Text(
                                                    'Assign Members'),
                                              ),
                                            ),
                                          if (!isExp &&
                                              sub.status == 'expiring_soon')
                                            SizedBox(width: 8.w),
                                          if (isExp ||
                                              sub.status == 'expiring_soon')
                                            Expanded(
                                              child: ElevatedButton(
                                                onPressed: () => _renewSub(sub),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppColors.primaryDarkblue,
                                                  foregroundColor: Colors.white,
                                                ),
                                                child: const Text('Renew Plan'),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],

                            // 3. Assigned Seats (Member)
                            if (_myPlan?.myAssignedPlans.isNotEmpty ??
                                false) ...[
                              SizedBox(height: 18.h),
                              Text(
                                'Plans Assigned to Me',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15.sp,
                                  color: AppColors.authTextNavy,
                                ),
                              ),
                              SizedBox(height: 8.h),
                              ..._myPlan!.myAssignedPlans.map((seat) {
                                final isBad = seat.status == 'expired' ||
                                    seat.status == 'removed';
                                return Container(
                                  margin: EdgeInsets.only(bottom: 10.h),
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                        color: isBad
                                            ? const Color(0xFFFCA5A5)
                                            : AppColors.textbordercolor),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              '${seat.planName} • ${seat.groupName}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.sp,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            seat.status == 'removed'
                                                ? 'Revoked'
                                                : seat.status == 'expired'
                                                    ? 'Expired'
                                                    : '${seat.daysRemaining}d left',
                                            style: TextStyle(
                                              color: isBad
                                                  ? const Color(0xFFDC2626)
                                                  : const Color(0xFF16A34A),
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                      SizedBox(height: 4.h),
                                      Text(
                                        'Assigned by ${seat.assignedByName} • Valid till ${_formatDate(seat.expiresAt)}',
                                        style: TextStyle(
                                          color: Colors.grey.shade700,
                                          fontSize: 12.sp,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.all(16.w),
                      color: Colors.white,
                      child: SafeArea(
                        top: false,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: double.infinity,
                              height: 44.h,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          AttendanceAssignMemberScreen(
                                        groupId: widget.groupId,
                                        groupMembers: widget.groupMembers,
                                        purchasedSeats:
                                            widget.initialStatus?.purchasedSeats ??
                                                0,
                                      ),
                                    ),
                                  );
                                  _loadOverview();
                                },
                                icon: const Icon(Icons.group_add_outlined,
                                    size: 18),
                                label: const Text('Assign / Manage Members'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryDarkblue,
                                  side: const BorderSide(
                                      color: AppColors.primaryDarkblue),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(height: 10.h),
                            SizedBox(
                              width: double.infinity,
                              height: 48.h,
                              child: ElevatedButton(
                                onPressed: _openPlans,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primaryDarkblue,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                ),
                                child: Text(
                                  'View Packages & Upgrade',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5.sp,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
