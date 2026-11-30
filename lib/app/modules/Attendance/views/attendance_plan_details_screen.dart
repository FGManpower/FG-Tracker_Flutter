import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AttendancePlanDetailsScreen extends StatefulWidget {
  final int? groupId;
  final int initialSeats;

  const AttendancePlanDetailsScreen({
    super.key,
    this.groupId,
    this.initialSeats = 5,
  });

  @override
  State<AttendancePlanDetailsScreen> createState() =>
      _AttendancePlanDetailsScreenState();
}

class _AttendancePlanDetailsScreenState
    extends State<AttendancePlanDetailsScreen> {
  bool _loading = true;
  String? _error;
  String _currency = 'INR';
  List<AttendancePlanModel> _plans = [];
  AttendancePlanModel? _selectedPlan;
  late int _seats;

  @override
  void initState() {
    super.initState();
    _seats = widget.initialSeats > 0 ? widget.initialSeats : 1;
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Currency is auto-detected by backend from user's country code & Admin Panel packages
      final res = await AttendanceSubscriptionRepo.getPlans();
      if (!mounted) return;
      setState(() {
        _currency = res.currency;
        _plans = res.plans;
        _selectedPlan = _plans.isNotEmpty ? _plans.first : null;
        if (_selectedPlan != null) {
          if (_seats < _selectedPlan!.minMembers) {
            _seats = _selectedPlan!.minMembers;
          }
          if (_selectedPlan!.maxMembers != null &&
              _seats > _selectedPlan!.maxMembers!) {
            _seats = _selectedPlan!.maxMembers!;
          }
        }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: AppBar(
        title: const Text('Select Attendance Plan'),
        backgroundColor: AppColors.primaryDarkblue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, textAlign: TextAlign.center),
                            SizedBox(height: 12.h),
                            ElevatedButton(
                              onPressed: _loadPlans,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _plans.isEmpty
                        ? Center(
                            child: Text(
                              'No Attendance plans configured for $_currency.',
                              style: TextStyle(
                                color: AppColors.primarySecondaryElementText,
                                fontSize: 13.5.sp,
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _loadPlans,
                            child: ListView(
                              padding: EdgeInsets.all(16.w),
                              children: [
                                ..._plans.map((plan) {
                                  final isSelected =
                                      _selectedPlan?.id == plan.id;
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedPlan = plan;
                                        if (_seats < plan.minMembers) {
                                          _seats = plan.minMembers;
                                        }
                                        if (plan.maxMembers != null &&
                                            _seats > plan.maxMembers!) {
                                          _seats = plan.maxMembers!;
                                        }
                                      });
                                    },
                                    child: Container(
                                      margin: EdgeInsets.only(bottom: 12.h),
                                      padding: EdgeInsets.all(16.w),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFFF5F3FF)
                                            : Colors.white,
                                        borderRadius:
                                            BorderRadius.circular(16.r),
                                        border: Border.all(
                                          color: isSelected
                                              ? AppColors.primaryDarkblue
                                              : AppColors.textbordercolor,
                                          width: isSelected ? 2 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_off,
                                            color: isSelected
                                                ? AppColors.primaryDarkblue
                                                : Colors.grey.shade400,
                                          ),
                                          SizedBox(width: 12.w),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  plan.name,
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15.sp,
                                                    color:
                                                        AppColors.authTextNavy,
                                                  ),
                                                ),
                                                SizedBox(height: 3.h),
                                                Text(
                                                  '${plan.billingInterval.toUpperCase()} (${plan.durationMonths} months) • ${plan.minMembers}–${plan.maxMembers?.toString() ?? 'Unlimited'} seats',
                                                  style: TextStyle(
                                                    color: AppColors
                                                        .primarySecondaryElementText,
                                                    fontSize: 12.sp,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '${formatAttendanceCurrency(plan.pricePerMember, plan.currency)}\n/ member',
                                            textAlign: TextAlign.right,
                                            style: TextStyle(
                                              color: AppColors.primaryDarkblue,
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5.sp,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                                SizedBox(height: 8.h),
                                Container(
                                  padding: EdgeInsets.all(14.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14.r),
                                    border: Border.all(
                                        color: AppColors.textbordercolor),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Number of Member Seats',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14.sp,
                                              ),
                                            ),
                                            Text(
                                              'Assign to any group members after payment',
                                              style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 11.5.sp,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: (_selectedPlan != null &&
                                                _seats >
                                                    _selectedPlan!.minMembers)
                                            ? () => setState(() => _seats--)
                                            : null,
                                        icon: const Icon(
                                            Icons.remove_circle_outline),
                                      ),
                                      Text(
                                        '$_seats',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16.sp,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: (_selectedPlan != null &&
                                                (_selectedPlan!.maxMembers ==
                                                        null ||
                                                    _seats <
                                                        _selectedPlan!
                                                            .maxMembers!))
                                            ? () => setState(() => _seats++)
                                            : null,
                                        icon: const Icon(
                                            Icons.add_circle_outline),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
          ),
          if (_selectedPlan != null)
            Container(
              padding: EdgeInsets.all(16.w),
              color: Colors.white,
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 48.h,
                  child: ElevatedButton(
                    onPressed: () async {
                      final ok = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => AttendanceOrderSummaryScreen(
                            plan: _selectedPlan!,
                            purchasedSeats: _seats,
                            groupId: widget.groupId,
                          ),
                        ),
                      );
                      if (ok == true && context.mounted) {
                        Navigator.pop(context, true);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDarkblue,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      'Continue to Order Summary (${formatAttendanceCurrency(_selectedPlan!.pricePerMember * _seats, _selectedPlan!.currency)})',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
