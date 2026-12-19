import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class VerificationSuccessScreen extends StatefulWidget {
  const VerificationSuccessScreen({super.key});

  @override
  State<VerificationSuccessScreen> createState() =>
      _VerificationSuccessScreenState();
}

class _VerificationSuccessScreenState extends State<VerificationSuccessScreen>
    with SingleTickerProviderStateMixin {
  static const int _redirectSeconds = 4;

  late final AnimationController _controller;
  bool _navigated = false;

  static const Color primary = Color(0xFF5141C9);
  static const Color background = Color(0xFFF7F6FC);
  static const Color textPrimary = Color(0xFF25243A);
  static const Color textSecondary = Color(0xFF77758A);
  static const Color green = Color(0xFF239B8A);
  static const Color greenSoft = Color(0xFFE8F8F4);
  static const Color border = Color(0xFFE4E9F0);

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: _redirectSeconds),
    );

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _goHome();
      }
    });

    _controller.forward();
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    _controller.stop();
    Get.offAllNamed(Routes.Home_Screen);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 12.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _roundBtn(Icons.arrow_back, onTap: Get.back),
                  Expanded(
                    child: Text(
                      'Verification Status',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ),
                  _roundBtn(Icons.info_outline_rounded),
                ],
              ),
              SizedBox(height: 26.h),
              Center(
                child: Container(
                  height: 132.h,
                  width: 132.h,
                  decoration: BoxDecoration(
                    color: greenSoft,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFC9EDE3),
                      width: 8,
                    ),
                  ),
                  child: Center(
                    child: Container(
                      height: 78.h,
                      width: 78.h,
                      decoration: const BoxDecoration(
                        color: green,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.verified_user_rounded,
                        size: 44.sp,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 22.h),
              Text(
                'Verification Successful',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 23.sp,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Your identity and eligibility for the Safe-Kids '
                'group are confirmed.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: textSecondary,
                  height: 1.5,
                ),
              ),
              SizedBox(height: 22.h),
              Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: border, width: 1),
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(width: 4.w, color: green),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(14.w, 14.h, 14.w, 6.h),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8.w,
                                    height: 8.w,
                                    decoration: const BoxDecoration(
                                      color: green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  SizedBox(width: 7.w),
                                  Text(
                                    'Status: Verified & Eligible',
                                    style: TextStyle(
                                      fontSize: 13.sp,
                                      fontWeight: FontWeight.w800,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              Divider(
                                height: 20.h,
                                color: const Color(0xFFEEF1F6),
                              ),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Age Verification',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 9.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE7F7F1),
                                      borderRadius: BorderRadius.circular(20.r),
                                    ),
                                    child: Text(
                                      'Minor (<18 Confirmed)',
                                      style: TextStyle(
                                        fontSize: 10.5.sp,
                                        fontWeight: FontWeight.w700,
                                        color: green,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Parent Relationship',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'Matched via DigiLocker',
                                    style: TextStyle(
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Verification Method',
                                      style: TextStyle(
                                        fontSize: 12.sp,
                                        color: textSecondary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    'DigiLocker API',
                                    style: TextStyle(
                                      fontSize: 11.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h),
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
                padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 4.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16.r),
                  border: Border.all(color: border, width: 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WHAT HAPPENS NEXT',
                      style: TextStyle(
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: textSecondary,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    _nextRow(
                      Icons.smartphone_rounded,
                      'Device linked to your family group',
                    ),
                    _nextDivider(),
                    _nextRow(
                      Icons.notifications_none_rounded,
                      'Parent notified of successful setup',
                    ),
                    _nextDivider(),
                    _nextRow(
                      Icons.shield_outlined,
                      'You retain independent control of your features',
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              _redirectBanner(),
              SizedBox(height: 14.h),
              Container(
                height: 48.h,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14.r),
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [Color(0xFF6C4DE6), Color(0xFF4B3AB8)],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withOpacity(0.25),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _goHome,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Go to Home',
                        style: TextStyle(
                          fontSize: 14.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Icon(Icons.arrow_forward_rounded, size: 17.sp),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 11.sp,
                    color: textSecondary,
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    'DPDP Act Compliant • Encrypted via DigiLocker API',
                    style: TextStyle(
                      fontSize: 9.5.sp,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _redirectBanner() {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final remaining = ((1 - _controller.value) * _redirectSeconds)
            .ceil()
            .clamp(1, _redirectSeconds);
        final label = remaining == 1 ? 'second' : 'seconds';

        return Container(
          padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
          decoration: BoxDecoration(
            color: const Color(0xFFF0EEFB),
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: const Color(0xFFE2DDF8), width: 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SizedBox(
                    width: 13.sp,
                    height: 13.sp,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primary,
                      backgroundColor: Color(0xFFD9D3F5),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    'Redirecting to Home in $remaining $label...',
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(4.r),
                child: LinearProgressIndicator(
                  value: _controller.value,
                  minHeight: 4.h,
                  color: primary,
                  backgroundColor: const Color(0xFFDCD6F6),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _nextDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: Color(0xFFEEF1F6),
    );
  }

  Widget _nextRow(IconData icon, String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 11.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
