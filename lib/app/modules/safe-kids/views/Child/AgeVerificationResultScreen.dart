
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AgeVerificationResultScreen extends StatelessWidget {
  const AgeVerificationResultScreen({
    super.key,
    required this.verifiedAge,
    required this.onContinue,
  });

  final int verifiedAge;
  final VoidCallback onContinue;

  static const Color primary = Color(0xFF5141C9);
  static const Color darkText = Color(0xFF25243A);
  static const Color secondaryText = Color(0xFF77758A);
  static const Color success = Color(0xFF20A65A);
  static const Color background = Color(0xFFF7F6FC);

  @override
  Widget build(BuildContext context) {
    final bool isMinor = verifiedAge < 18;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text(
          'Verification Complete',
          style: TextStyle(
            color: darkText,
            fontSize: 18.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 22.w),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      SizedBox(height: 22.h),
                      _buildSuccessBadge(),
                      SizedBox(height: 24.h),
                      Text(
                        isMinor
                            ? 'Eligibility Confirmed!'
                            : 'Verification Complete!',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 23.sp,
                          fontWeight: FontWeight.w800,
                          color: darkText,
                        ),
                      ),
                      SizedBox(height: 24.h),
                      _buildChildIllustration(),
                      SizedBox(height: 22.h),
                      _buildAgeInformation(isMinor),
                      SizedBox(height: 13.h),
                      _buildEligibilityText(isMinor),
                      SizedBox(height: 15.h),
                    ],
                  ),
                ),
              ),
              _buildContinueButton(),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessBadge() {
    return SizedBox(
      height: 112.h,
      width: 112.h,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 112.h,
            width: 112.h,
            decoration: BoxDecoration(
              color: const Color(0xFFE2F7EA),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: success.withOpacity(0.12),
                  blurRadius: 20,
                  spreadRadius: 3,
                ),
              ],
            ),
          ),
          Container(
            height: 82.h,
            width: 82.h,
            decoration: const BoxDecoration(
              color: success,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check_rounded,
              color: Colors.white,
              size: 55.sp,
            ),
          ),
          Positioned(
            top: 2.h,
            right: 2.w,
            child: Icon(
              Icons.auto_awesome,
              color: const Color(0xFFE5B94B),
              size: 19.sp,
            ),
          ),
          Positioned(
            bottom: 10.h,
            left: 0,
            child: Icon(
              Icons.auto_awesome,
              color: const Color(0xFFE9A6A0),
              size: 15.sp,
            ),
          ),
          Positioned(
            top: 22.h,
            left: 2.w,
            child: Icon(
              Icons.circle,
              color: const Color(0xFF9C8BE9),
              size: 7.sp,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildIllustration() {
    return SizedBox(
      height: 205.h,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: 170.h,
            width: 170.h,
            decoration: const BoxDecoration(
              color: Color(0xFFE2DCFF),
              shape: BoxShape.circle,
            ),
          ),
          Positioned(
            bottom: 5.h,
            child: Container(
              height: 90.h,
              width: 155.w,
              decoration: BoxDecoration(
                color: const Color(0xFF4E91D8),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(75.r),
                ),
              ),
            ),
          ),
          Positioned(
            top: 15.h,
            child: Container(
              height: 116.h,
              width: 116.h,
              decoration: BoxDecoration(
                color: const Color(0xFFFFD9C5),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white,
                  width: 5,
                ),
              ),
              child: Icon(
                Icons.face_rounded,
                color: const Color(0xFF89513F),
                size: 82.sp,
              ),
            ),
          ),
          Positioned(
            top: 20.h,
            right: 105.w,
            child: Container(
              height: 42.h,
              width: 42.h,
              decoration: const BoxDecoration(
                color: Color(0xFFE2F7EA),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                color: success,
                size: 28.sp,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgeInformation(bool isMinor) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 5.w,
      children: [
        Text(
          'Verified Age:',
          style: TextStyle(
            color: darkText,
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          '$verifiedAge Years',
          style: TextStyle(
            color: darkText,
            fontSize: 16.sp,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          '(${isMinor ? 'Minor' : 'Adult'})',
          style: TextStyle(
            color: isMinor ? success : primary,
            fontSize: 15.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildEligibilityText(bool isMinor) {
    return Text(
      isMinor
          ? 'Eligible for FG Tracker Child Protection'
          : 'Child Protection features are available for eligible minors only.',
      textAlign: TextAlign.center,
      style: TextStyle(
        color: isMinor ? const Color(0xFF34734D) : secondaryText,
        fontSize: 13.sp,
        fontWeight: FontWeight.w600,
        height: 1.5,
      ),
    );
  }

  Widget _buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: 56.h,
      child: ElevatedButton(
        onPressed: onContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 3,
          shadowColor: primary.withOpacity(0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Enter Child Dashboard',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(width: 9.w),
            Icon(
              Icons.arrow_forward_rounded,
              size: 20.sp,
            ),
          ],
        ),
      ),
    );
  }
}
