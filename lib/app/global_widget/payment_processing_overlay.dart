import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Full-screen dimmed loading overlay shown while creating/verifying
/// a Razorpay payment order so the user cannot double-tap or navigate away.
class PaymentProcessingOverlay extends StatelessWidget {
  final String message;
  final Color indicatorColor;

  const PaymentProcessingOverlay({
    super.key,
    this.message = 'Processing payment...',
    this.indicatorColor = AppColors.primaryDarkblue,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: AbsorbPointer(
        child: Container(
          color: Colors.black.withValues(alpha: 0.28),
          child: Center(
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
              decoration: BoxDecoration(
                color: AppColors.primaryBackground,
                borderRadius: BorderRadius.circular(18.r),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.authTextNavy.withValues(alpha: 0.12),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: indicatorColor,
                    strokeWidth: 2.8,
                  ),
                  SizedBox(height: 14.h),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: AppColors.authTextNavy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
