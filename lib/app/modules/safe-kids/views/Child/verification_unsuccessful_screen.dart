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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7FA),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: 8.h),

              Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: Get.back,
                  child: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.07),
                          blurRadius: 9,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.arrow_back,
                      size: 22.sp,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),

              SizedBox(height: 20.h),

              Center(
                child: Image.asset(
                  Assets.images.unverifiedchild.path,
                  width: 310.w,
                  height: 250.h,
                  fit: BoxFit.contain,
                ),
              ),

              SizedBox(height: 22.h),

              Text(
                'Verification Unsuccessful!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF171449),
                  height: 1.2,
                ),
              ),

              SizedBox(height: 22.h),

              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 20.w,
                  vertical: 18.h,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFECEAFB),
                  borderRadius: BorderRadius.circular(18.r),
                ),
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontFamily: FontFamily.interRegular,
                    color: const Color(0xFF6E6A86),
                    height: 1.55,
                  ),
                ),
              ),

              const Spacer(),

              Padding(
                padding: EdgeInsets.only(bottom: 39.h),
                child: SizedBox(
                  height: 50.h,
                  child: OutlinedButton(
                    onPressed: () => Get.offAllNamed(Routes.Home_Screen),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFF4F2FF),
                      side: const BorderSide(
                        color: primaryPurple,
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Close',
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                            color: primaryPurple,
                          ),
                        ),

                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}