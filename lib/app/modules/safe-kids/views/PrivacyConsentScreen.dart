import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class PrivacyConsentScreen extends StatelessWidget {
  PrivacyConsentScreen({
    super.key,
    required this.onContinue,
  });

  final VoidCallback onContinue;

  // Reactive checkbox state - no setState()
  final RxBool isAccepted = false.obs;

  static const Color primary = Color(0xFF5141C9);
  static const Color background = Color(0xFFF7F6FC);
  static const Color textPrimary = Color(0xFF25243A);
  static const Color textSecondary = Color(0xFF77758A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            // Fixed Header
            _buildHeader(),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  12.h,
                  20.w,
                  20.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(height: 12.h),
                    _buildPageHeading(),
                    SizedBox(height: 25.h),
                    _buildPrivacyCard(),
                    SizedBox(height: 20.h),
                    _buildConsentSection(),
                    SizedBox(height: 20.h),
                    _buildContinueButton(),
                    SizedBox(height: 16.h),
                    _buildFooter(),
                    SizedBox(height: 15.h),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --------------------------------------------------
  // FIXED HEADER
  // --------------------------------------------------

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 3.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: Colors.black.withOpacity(0.06),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Get.back(),
            child: SizedBox(
              height: 36.h,
              width: 36.h,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: textPrimary,
                size: 23,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPageHeading() {
    return Column(
      children: [
        Container(
          height: 48.h,
          width: 58.h,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFE9E5FF),
                Color(0xFFF4F0FF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(19.r),
          ),
          child: const Icon(
            Icons.verified_user_outlined,
            color: primary,
            size: 31,
          ),
        ),
        SizedBox(height: 15.h),
        Text(
          'Privacy & Transparency',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22.sp,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 7.h),
        Text(
          'Your privacy and safety are our top priorities.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.sp,
            color: textSecondary,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildPrivacyCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(17.r),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(
          color: const Color(0xFFECE9F5),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5141C9).withOpacity(0.055),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // Illustration
          _buildPrivacyIllustration(),

          SizedBox(height: 19.h),

          // Permission list
          _PermissionRow(
            icon: Icons.location_on_rounded,
            title: 'Location',
            description: 'Location information',
            iconColor: const Color(0xFF6552C9),
            iconBackground: const Color(0xFFF0EDFF),
          ),

          SizedBox(height: 12.h),

          _PermissionRow(
            icon: Icons.camera_alt_rounded,
            title: 'Camera',
            description: 'Camera access when enabled',
            iconColor: const Color(0xFF8460C9),
            iconBackground: const Color(0xFFF5EEFF),
          ),

          SizedBox(height: 12.h),

          _PermissionRow(
            icon: Icons.mic_rounded,
            title: 'Audio',
            description: 'Microphone access when enabled',
            iconColor: const Color(0xFF239B8A),
            iconBackground: const Color(0xFFE8F8F4),
          ),

          SizedBox(height: 12.h),

          _PermissionRow(
            icon: Icons.analytics_rounded,
            title: 'App Usage',
            description: 'App usage information',
            iconColor: const Color(0xFFBD8745),
            iconBackground: const Color(0xFFFFF5E8),
          ),

          SizedBox(height: 20.h),

          Divider(
            color: Colors.grey.shade200,
            height: 1,
          ),

          SizedBox(height: 16.h),

          // Privacy explanation
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 30.h,
                width: 30.h,
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EDFF),
                  borderRadius: BorderRadius.circular(9.r),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: primary,
                  size: 18,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  'We collect and use information only for parental safety features when enabled. You remain in control and can turn supported features OFF from your dashboard anytime.',
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: textSecondary,
                    height: 1.65,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyIllustration() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 14.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F7FF),
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 125.h,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 100.h,
                    width: 100.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE8FF),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Positioned(
                    left: 24.w,
                    bottom: 18.h,
                    child: Transform.rotate(
                      angle: -0.12,
                      child: Container(
                        height: 76.h,
                        width: 58.w,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8.r),
                          border: Border.all(
                            color: const Color(0xFFDAD5EF),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.06),
                              blurRadius: 6,
                              offset: const Offset(2, 3),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            4,
                            (index) => Container(
                              height: 3.h,
                              width: 32.w,
                              margin: EdgeInsets.symmetric(
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD9D5E7),
                                borderRadius: BorderRadius.circular(5.r),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 9.h,
                    right: 17.w,
                    child: Container(
                      height: 42.h,
                      width: 42.h,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFE7E8),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.location_on_rounded,
                        color: Color(0xFFD67D88),
                        size: 27,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 12.h,
                    right: 14.w,
                    child: Container(
                      height: 42.h,
                      width: 42.h,
                      decoration: BoxDecoration(
                        color: primary,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 3,
                        ),
                      ),
                      child: const Icon(
                        Icons.bar_chart_rounded,
                        color: Colors.white,
                        size: 25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _IllustrationFeature(
                  icon: Icons.location_on_rounded,
                  label: 'Location',
                  color: Color(0xFF6552C9),
                ),
                SizedBox(height: 13),
                _IllustrationFeature(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  color: Color(0xFF8460C9),
                ),
                SizedBox(height: 13),
                _IllustrationFeature(
                  icon: Icons.mic_rounded,
                  label: 'Audio',
                  color: Color(0xFF239B8A),
                ),
                SizedBox(height: 13),
                _IllustrationFeature(
                  icon: Icons.bar_chart_rounded,
                  label: 'App Usage',
                  color: Color(0xFFBD8745),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentSection() {
    return Obx(
      () => InkWell(
        onTap: () {
          isAccepted.value = !isAccepted.value;
        },
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 5.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 23.h,
                width: 23.h,
                child: Checkbox(
                  value: isAccepted.value,
                  activeColor: primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5.r),
                  ),
                  onChanged: (value) {
                    isAccepted.value = value ?? false;
                  },
                ),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: textPrimary,
                      height: 1.6,
                    ),
                    children: const [
                      TextSpan(
                        text: 'I understand and agree to the ',
                      ),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: ' & '),
                      TextSpan(
                        text: 'Safety Terms',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w700,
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
    );
  }

Widget _buildContinueButton() {
    return Obx(() {
      final bool accepted = isAccepted.value;

      return SizedBox(
        width: double.infinity,
        height: 51.h,
        child: ElevatedButton(
          onPressed: accepted
              ? () {
            onContinue();
          }
              : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            disabledBackgroundColor: primary.withOpacity(0.35),
            elevation: accepted ? 3 : 0,
            shadowColor: primary.withOpacity(0.25),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13.r),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Accept & Continue',
                style: TextStyle(
                  fontSize: 15.sp,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(width: 8.w),
              Icon(
                Icons.arrow_forward_rounded,
                size: 19.sp,
                color: Colors.white,
              ),
            ],
          ),
        ),
      );
    });
  }
  // --------------------------------------------------
  // FOOTER
  // --------------------------------------------------

  Widget _buildFooter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.lock_outline_rounded,
          size: 14.sp,
          color: textSecondary,
        ),
        SizedBox(width: 6.w),
        Text(
          'Your privacy matters. Your control comes first.',
          style: TextStyle(
            fontSize: 10.sp,
            color: textSecondary,
          ),
        ),
      ],
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconColor,
    required this.iconBackground,
  });

  final IconData icon;
  final String title;
  final String description;
  final Color iconColor;
  final Color iconBackground;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 39.h,
          width: 39.h,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(11.r),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 20.sp,
          ),
        ),
        SizedBox(width: 11.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF25243A),
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                description,
                style: TextStyle(
                  fontSize: 10.sp,
                  color: const Color(0xFF89879A),
                ),
              ),
            ],
          ),
        ),
        Icon(
          Icons.check_circle_rounded,
          color: const Color(0xFF58AD85),
          size: 18.sp,
        ),
      ],
    );
  }
}

class _IllustrationFeature extends StatelessWidget {
  const _IllustrationFeature({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 19,
        ),
        SizedBox(width: 7.w),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF353348),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
