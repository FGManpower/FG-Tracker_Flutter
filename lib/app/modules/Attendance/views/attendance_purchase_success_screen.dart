import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_assign_member_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AttendancePurchaseSuccessScreen extends StatelessWidget {
  final String planName;
  final int purchasedSeats;
  final double amountPaid;
  final String currency;
  final String orderId;
  final String? validTill;
  final int? groupId;
  final int? subscriptionId;

  const AttendancePurchaseSuccessScreen({
    super.key,
    required this.planName,
    required this.purchasedSeats,
    required this.amountPaid,
    required this.currency,
    required this.orderId,
    this.validTill,
    this.groupId,
    this.subscriptionId,
  });

  String _formatValidTill(BuildContext context) {
    if (validTill == null || validTill!.isEmpty) return context.l10n.att_active;
    final dt = DateTime.tryParse(validTill!)?.toLocal();
    if (dt == null) return validTill!;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 84.w,
                height: 84.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_circle_rounded,
                  color: const Color(0xFF16A34A),
                  size: 52.sp,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                context.l10n.att_paymentSuccessful,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.authTextNavy,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                context.l10n.att_subscriptionNowActive,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.primarySecondaryElementText,
                ),
              ),
              SizedBox(height: 22.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: AppColors.textbordercolor),
                ),
                child: Column(
                  children: [
                    _row(context.l10n.att_plan, planName),
                    _row(context.l10n.att_seatsPurchased,
                        context.l10n.common_membersCount(purchasedSeats)),
                    _row(context.l10n.att_amountPaid,
                        formatAttendanceCurrency(amountPaid, currency)),
                    _row(context.l10n.att_validTill, _formatValidTill(context)),
                    _row(context.l10n.att_orderId, orderId),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => AttendanceAssignMemberScreen(
                          groupId: groupId,
                          subscriptionId: subscriptionId,
                          purchasedSeats: purchasedSeats,
                        ),
                      ),
                    );
                    if (context.mounted) Navigator.pop(context, true);
                  },
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(context.l10n.att_assignMembersNow),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDarkblue,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10.h),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(context.l10n.common_done),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k,
              style: TextStyle(
                  fontSize: 13.sp,
                  color: AppColors.primarySecondaryElementText)),
          Text(v,
              style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: AppColors.authTextNavy)),
        ],
      ),
    );
  }
}
