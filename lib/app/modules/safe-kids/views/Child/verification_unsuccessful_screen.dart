import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';

class VerificationUnsuccessfulScreen extends StatelessWidget {
  final String message;

  const VerificationUnsuccessfulScreen({
    super.key,
    this.message =
        'The details you provided do not match with the required criteria '
            'for the Safe Kids group.',
  });

  static const Color primaryPurple = Color(0xFF4A3BD1);
  static const Color background = Color(0xFFF7F6FC);
  static const Color textPrimary = Color(0xFF25243A);
  static const Color textSecondary = Color(0xFF77758A);
  static const Color border = Color(0xFFE4E9F0);
  static const Color red = Color(0xFFE5484D);
  static const Color redSoft = Color(0xFFFDECEC);
  static const Color redBorder = Color(0xFFF6CFD1);

  static final List<BoxShadow> _cardShadow = [
    BoxShadow(
      color: const Color(0xFF5141C9).withOpacity(0.10),
      blurRadius: 18,
      spreadRadius: 0,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: Colors.black.withOpacity(0.05),
      blurRadius: 6,
      offset: const Offset(0, 2),
    ),
  ];

  Widget _roundBtn(IconData icon, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 19.sp, color: textPrimary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 12.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _roundBtn(Icons.arrow_back, onTap: Get.back),
                        Expanded(
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 6.h,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(color: border, width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    size: 13.sp,
                                    color: primaryPurple,
                                  ),
                                  SizedBox(width: 6.w),
                                  Text(
                                    'FG-TRACKER • SAFE-KIDS',
                                    style: TextStyle(
                                      fontSize: 9.5.sp,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 18.h),
                    Center(
                      child: Image.asset(
                        Assets.images.unverifiedchild.path,
                        width: 270.w,
                        height: 185.h,
                        fit: BoxFit.contain,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Text(
                      'Verification Unsuccessful',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23.sp,
                        fontFamily: FontFamily.interBold,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      'We could not confirm your eligibility for the '
                      'Safe-Kids group.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        fontFamily: FontFamily.interRegular,
                        color: textSecondary,
                        height: 1.5,
                      ),
                    ),
                    SizedBox(height: 20.h),
                    Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: border, width: 1),
                        boxShadow: _cardShadow,
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(width: 4.w, color: red),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.all(14.w),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 9.w,
                                        vertical: 4.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: redSoft,
                                        borderRadius:
                                            BorderRadius.circular(8.r),
                                        border: Border.all(
                                          color: redBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.warning_amber_rounded,
                                            size: 13.sp,
                                            color: red,
                                          ),
                                          SizedBox(width: 5.w),
                                          Text(
                                            'Age Verification Failed',
                                            style: TextStyle(
                                              fontSize: 10.5.sp,
                                              fontWeight: FontWeight.w700,
                                              color: red,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(height: 10.h),
                                    Text(
                                      message,
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        fontFamily: FontFamily.interRegular,
                                        color: textSecondary,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Container(
                      padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 4.h),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16.r),
                        border: Border.all(color: border, width: 1),
                        boxShadow: _cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'What You Can Do',
                            style: TextStyle(
                              fontSize: 13.sp,
                              fontWeight: FontWeight.w800,
                              color: textPrimary,
                            ),
                          ),
                          SizedBox(height: 6.h),
                          _tipRow(
                            Icons.sync_rounded,
                            'Double-check your DigiLocker details',
                          ),
                          _tipDivider(),
                          _tipRow(
                            Icons.calendar_today_outlined,
                            'Ensure your Date of Birth is correctly updated',
                          ),
                          _tipDivider(),
                          _tipRow(
                            Icons.people_outline_rounded,
                            'Ask your parent or guardian for help',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(22.w, 8.h, 22.w, 12.h),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 48.h,
                    child: OutlinedButton(
                      onPressed: () => Get.offAllNamed(Routes.Home_Screen),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        side: const BorderSide(color: border, width: 1.2),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Back to Home',
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: primaryPurple,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 11.sp,
                        color: textSecondary,
                      ),
                      SizedBox(width: 5.w),
                      Flexible(
                        child: Text(
                          'Secure Indian DPDP compliant verification • '
                          'No sensitive data stored',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 9.sp,
                            color: textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tipDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFEEF1F6),
    );
  }

  Widget _tipRow(IconData icon, String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 11.h),
      child: Row(
        children: [
          Icon(icon, size: 16.sp, color: textPrimary),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w500,
                color: textPrimary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
