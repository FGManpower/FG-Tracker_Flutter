import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only v2 presentation body for Select Attendance Plan (Screenshot 03).
class AttendancePlanSelectV2Body extends StatelessWidget {
  final bool loading;
  final String? error;
  final String currency;
  final List<AttendancePlanModel> plans;
  final AttendancePlanModel? selectedPlan;
  final int seats;
  final Future<void> Function() onRefresh;
  final VoidCallback onRetry;
  final void Function(AttendancePlanModel plan) onSelectPlan;
  final VoidCallback? onDecrementSeats;
  final VoidCallback? onIncrementSeats;
  final VoidCallback onContinue;

  const AttendancePlanSelectV2Body({
    super.key,
    required this.loading,
    required this.error,
    required this.currency,
    required this.plans,
    required this.selectedPlan,
    required this.seats,
    required this.onRefresh,
    required this.onRetry,
    required this.onSelectPlan,
    required this.onDecrementSeats,
    required this.onIncrementSeats,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      appBar: SafeAppBar(
        title: 'Select Attendance Plan',
        subtitle: 'Price per member',
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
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
                        : plans.isEmpty
                            ? _buildEmptyState()
                            : _buildContent(context),
              ),
              if (selectedPlan != null) _buildBottomBar(),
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
          for (int i = 0; i < 3; i++) ...[
            Container(
              height: 82.h,
              decoration: AttendanceV2Theme.cardDecoration(),
            ),
            SizedBox(height: 12.h),
          ],
          Container(
            height: 76.h,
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

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: AttendanceV2Theme.cardDecoration(),
          child: Text(
            'No Attendance plans configured for $currency.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AttendanceV2Theme.textSecondary,
              fontSize: 13.5.sp,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return RefreshIndicator(
      color: AttendanceV2Theme.primary,
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
        children: [
          ...plans.asMap().entries.map((entry) {
            final plan = entry.value;
            final isSelected = selectedPlan?.id == plan.id;
            return AttendanceV2Entrance(
              delay: Duration(milliseconds: 35 * entry.key),
              child: GestureDetector(
                onTap: () => onSelectPlan(plan),
                child: AnimatedContainer(
                  duration: disableAnim
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(bottom: 12.h),
                  padding: EdgeInsets.all(16.w),
                  decoration: AttendanceV2Theme.cardDecoration(
                    color: isSelected ? AttendanceV2Theme.tint : Colors.white,
                    borderColor: isSelected
                        ? AttendanceV2Theme.primary
                        : AttendanceV2Theme.cardBorder,
                    borderWidth: isSelected ? 1.8 : 1,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22.w,
                        height: 22.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected
                                ? AttendanceV2Theme.primary
                                : const Color(0xFFCBD5E1),
                            width: isSelected ? 6 : 1.6,
                          ),
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              plan.name,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15.sp,
                                color: AttendanceV2Theme.textPrimary,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              '${plan.billingInterval.toUpperCase()} (${plan.durationMonths} months) • ${plan.minMembers}–${plan.maxMembers?.toString() ?? 'Unlimited'} seats',
                              style: TextStyle(
                                color: AttendanceV2Theme.textSecondary,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatAttendanceCurrency(
                                plan.pricePerMember, plan.currency),
                            style: TextStyle(
                              color: isSelected
                                  ? AttendanceV2Theme.primary
                                  : AttendanceV2Theme.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15.sp,
                            ),
                          ),
                          Text(
                            '/ member',
                            style: TextStyle(
                              color: AttendanceV2Theme.textSecondary,
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          SizedBox(height: 4.h),
          AttendanceV2Entrance(
            delay: const Duration(milliseconds: 120),
            child: Container(
              padding: EdgeInsets.all(16.w),
              decoration: AttendanceV2Theme.cardDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Number of Member Seats',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5.sp,
                            color: AttendanceV2Theme.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Assign to any group members after payment',
                          style: TextStyle(
                            color: AttendanceV2Theme.textSecondary,
                            fontSize: 11.5.sp,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 10.w),
                  _buildPillStepper(disableAnim),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillStepper(bool disableAnim) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: AttendanceV2Theme.tint,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: AttendanceV2Theme.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _stepBtn(
            icon: Icons.remove_rounded,
            onTap: onDecrementSeats,
            filled: false,
          ),
          SizedBox(
            width: 34.w,
            child: Center(
              child: AnimatedSwitcher(
                duration: disableAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                child: Text(
                  '$seats',
                  key: ValueKey<int>(seats),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15.5.sp,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          _stepBtn(
            icon: Icons.add_rounded,
            onTap: onIncrementSeats,
            filled: true,
          ),
        ],
      ),
    );
  }

  Widget _stepBtn({
    required IconData icon,
    required VoidCallback? onTap,
    required bool filled,
  }) {
    final enabled = onTap != null;
    return Material(
      color: filled
          ? (enabled ? AttendanceV2Theme.primary : AttendanceV2Theme.tintDeep)
          : Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 32.w,
          height: 32.w,
          child: Icon(
            icon,
            size: 18.sp,
            color: filled
                ? Colors.white
                : (enabled
                    ? AttendanceV2Theme.textPrimary
                    : AttendanceV2Theme.textSecondary.withValues(alpha: 0.4)),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    final total = selectedPlan!.pricePerMember * seats;
    final formatted = formatAttendanceCurrency(total, selectedPlan!.currency);
    return AttendanceV2BottomBar(
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$seats ${seats == 1 ? 'seat' : 'seats'}',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: AttendanceV2Theme.textSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                SizedBox(height: 2.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatted,
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w600,
                      color: AttendanceV2Theme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            flex: 6,
            child: AttendanceV2PrimaryButton(
              label: 'Continue',
              trailingIcon: Icons.arrow_forward_rounded,
              onPressed: onContinue,
            ),
          ),
        ],
      ),
    );
  }
}
