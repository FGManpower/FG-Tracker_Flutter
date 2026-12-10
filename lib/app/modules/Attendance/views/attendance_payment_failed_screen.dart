import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AttendancePaymentFailedScreen extends StatelessWidget {
  final String planName;
  final double amount;
  final String currency;
  final String orderId;
  final String reason;

  const AttendancePaymentFailedScreen({
    super.key,
    required this.planName,
    required this.amount,
    required this.currency,
    required this.orderId,
    required this.reason,
  });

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
                  color: Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.error_outline_rounded,
                  color: const Color(0xFFDC2626),
                  size: 52.sp,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                context.l10n.att_paymentFailed,
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w800,
                  color: AppColors.authTextNavy,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                reason,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.sp,
                  color: const Color(0xFFDC2626),
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 20.h),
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
                    _row(context.l10n.att_amount,
                        formatAttendanceCurrency(amount, currency)),
                    _row(context.l10n.att_orderId, orderId),
                    _row(context.l10n.att_status, context.l10n.att_failed),
                  ],
                ),
              ),
              SizedBox(height: 24.h),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.refresh),
                  label: Text(context.l10n.att_retryPayment),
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
                onPressed: () => Navigator.pop(context, false),
                child: Text(context.l10n.common_cancel),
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
          Flexible(
            child: Text(v,
                textAlign: TextAlign.right,
                style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w700,
                    color: AppColors.authTextNavy)),
          ),
        ],
      ),
    );
  }
}
