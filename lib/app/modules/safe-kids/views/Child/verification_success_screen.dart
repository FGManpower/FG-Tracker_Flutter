
import 'dart:async';

import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class VerificationSuccessScreen extends StatefulWidget {
  const VerificationSuccessScreen({
    super.key,

  });



  @override
  State<VerificationSuccessScreen> createState() =>
      _VerificationSuccessScreenState();
}

class _VerificationSuccessScreenState
    extends State<VerificationSuccessScreen> {
  Timer? _timer;

  static const Color primary = Color(0xFF5141C9);
  static const Color background = Color(0xFFF7F6FC);
  static const Color textPrimary = Color(0xFF25243A);
  static const Color textSecondary = Color(0xFF77758A);

  @override
  void initState() {
    super.initState();

    _timer = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      Get.offAllNamed(Routes.Home_Screen);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  height: 110.h,
                  width: 110.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F8F4),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFC9EDE3),
                      width: 8,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 56.sp,
                    color: const Color(0xFF239B8A),
                  ),
                ),
                SizedBox(height: 26.h),
                Text(
                  'Verification Successful!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23.sp,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'Age eligibility has been verified and you have '
                      'successfully joined the Safe Kids group.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: textSecondary,
                    height: 1.6,
                  ),
                ),
                SizedBox(height: 28.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30.r),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: 16.h,
                        width: 16.h,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2,
                          color: primary,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Text(
                        'Taking you home...',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}