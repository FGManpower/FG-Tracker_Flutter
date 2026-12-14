import 'package:fgtracker/app/modules/safe-kids/controller/child_controller.dart';
import 'package:fgtracker/app/modules/safe-kids/views/verification_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'child_digilocker_webview_screen.dart';

class PrivacyConsentScreen extends GetView<ChildController> {
  PrivacyConsentScreen({
    super.key,
    required this.groupCode,
    required this.joinGroup,
    required this.homeRoute,
  });

  final String groupCode;

  /// Calls your existing JoinGroupController.joinGroup().
  final Future<bool> Function(
      BuildContext context,
      String groupCode,
      ) joinGroup;

  /// Your existing registered GetX home route.
  final String homeRoute;

  final RxBool isAccepted = false.obs;
  final RxBool isJoining = false.obs;
  final RxString flowError = ''.obs;

  // Allows a join retry without restarting DigiLocker.
  // The backend must still recheck eligibility on every join request.
  final RxBool isVerified = false.obs;

  static const Color primary = Color(0xFF5141C9);
  static const Color background = Color(0xFFF7F6FC);
  static const Color textPrimary = Color(0xFF25243A);
  static const Color textSecondary = Color(0xFF77758A);

  Future<void> _submitAndContinue(BuildContext context) async {
    if (!isAccepted.value ||
        isJoining.value ||
        controller.isLoading.value) {
      return;
    }

    flowError.value = '';

    try {
      // Step 1: Verify Aadhaar and age.
      if (!isVerified.value) {
        final outcome = await controller.verifyAge(
          groupCode: groupCode,
        );

        if (!context.mounted) return;

        if (outcome != ChildVerificationOutcome.eligible) {
          flowError.value = controller.error.value.isNotEmpty
              ? controller.error.value
              : 'Verification was not completed.';
          return;
        }

        isVerified.value = true;
      }

      if (!context.mounted) return;

      // Step 2: Join the group only after eligible verification.
      isJoining.value = true;

      final bool joined = await joinGroup(
        context,
        groupCode,
      );

      if (!context.mounted) return;

      if (!joined) {
        flowError.value = 'Could not join the group. Please try again.';
        return;
      }

      // Step 3: Only show success after joinGroup confirms success.
      Get.off(
            () => VerificationSuccessScreen(
          homeRoute: homeRoute,
        ),
      );
    } catch (_) {
      if (context.mounted) {
        flowError.value = 'Something went wrong. Please try again.';
      }
    } finally {
      isJoining.value = false;
    }
  }

  // Widget _buildContinueButton(BuildContext context) {
  //   return Obx(() {
  //     final bool busy =
  //         controller.isLoading.value || isJoining.value;
  //
  //     return Column(
  //       crossAxisAlignment: CrossAxisAlignment.stretch,
  //       children: [
  //         if (flowError.value.isNotEmpty) ...[
  //           Text(
  //             flowError.value,
  //             style: TextStyle(
  //               fontSize: 12.sp,
  //               color: Colors.red.shade700,
  //             ),
  //           ),
  //           SizedBox(height: 10.h),
  //         ],
  //         SizedBox(
  //           width: double.infinity,
  //           height: 51.h,
  //           child: ElevatedButton(
  //             onPressed: isAccepted.value && !busy
  //                 ? () => _submitAndContinue(context)
  //                 : null,
  //             style: ElevatedButton.styleFrom(
  //               backgroundColor: primary,
  //               disabledBackgroundColor: primary.withOpacity(0.35),
  //               elevation: isAccepted.value && !busy ? 3 : 0,
  //               shadowColor: primary.withOpacity(0.25),
  //               shape: RoundedRectangleBorder(
  //                 borderRadius: BorderRadius.circular(13.r),
  //               ),
  //             ),
  //             child: busy
  //                 ? SizedBox(
  //               height: 21.h,
  //               width: 21.h,
  //               child: const CircularProgressIndicator(
  //                 color: Colors.white,
  //                 strokeWidth: 2.5,
  //               ),
  //             )
  //                 : Text(
  //               isVerified.value
  //                   ? 'Retry Joining'
  //                   : 'Submit & Continue',
  //               style: TextStyle(
  //                 fontSize: 15.sp,
  //                 color: Colors.white,
  //                 fontWeight: FontWeight.w600,
  //               ),
  //             ),
  //           ),
  //         ),
  //       ],
  //     );
  //   });
  // }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20.w,
                  8.h,
                  20.w,
                  24.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 12.h),
                    _buildHeading(),
                    SizedBox(height: 24.h),
                    _buildVerificationCard(),
                    SizedBox(height: 16.h),
                    _buildFeaturesCard(),
                    SizedBox(height: 16.h),
                    _buildPrivacyNotice(),
                    SizedBox(height: 20.h),
                    _buildConsentSection(),
                    SizedBox(height: 16.h),
                    _buildContinueButton(),
                    SizedBox(height: 16.h),
                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 4.h),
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
              height: 38.h,
              width: 38.h,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: textPrimary,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeading() {
    return Column(
      children: [
        Container(
          height: 70.h,
          width: 70.h,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFEAE6FF),
                Color(0xFFF3F0FF),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24.r),
          ),
          child: Icon(
            Icons.shield_outlined,
            color: primary,
            size: 36.sp,
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          'Your privacy matters',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 23.sp,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          'Before you join, learn how age verification '
              'and Safe Kids features work.',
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

  Widget _buildVerificationCard() {
    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            icon: Icons.verified_user_outlined,
            title: 'Age verification',
            subtitle: 'Complete this step to continue',
            iconColor: primary,
            iconBackground: const Color(0xFFF0EDFF),
          ),
          SizedBox(height: 18.h),
          _InfoRow(
            icon: Icons.groups_rounded,
            title: 'Your group',
            description:
            'Your group code is used to connect this verification '
                'to the group you want to join.',
            iconColor: const Color(0xFF6552C9),
            iconBackground: const Color(0xFFF0EDFF),
          ),
          SizedBox(height: 15.h),
          _InfoRow(
            icon: Icons.badge_outlined,
            title: 'Aadhaar through DigiLocker',
            description:
            'You will be taken to DigiLocker to complete Aadhaar '
                'verification with the verification provider.',
            iconColor: const Color(0xFF3C83C7),
            iconBackground: const Color(0xFFEAF4FF),
          ),
          SizedBox(height: 15.h),
          _InfoRow(
            icon: Icons.cake_outlined,
            title: 'Age eligibility',
            description:
            'Your verified date of birth is used to check whether '
                'you are under 18.',
            iconColor: const Color(0xFF239B8A),
            iconBackground: const Color(0xFFE8F8F4),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesCard() {
    return _CardContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeading(
            icon: Icons.family_restroom_rounded,
            title: 'Safe Kids features',
            subtitle: 'Features may use the information below',
            iconColor: const Color(0xFF239B8A),
            iconBackground: const Color(0xFFE8F8F4),
          ),
          SizedBox(height: 18.h),
          _FeatureRow(
            icon: Icons.location_on_outlined,
            title: 'Location',
            description: 'Location information for enabled safety features.',
            color: const Color(0xFF6552C9),
          ),
          SizedBox(height: 13.h),
          _FeatureRow(
            icon: Icons.camera_alt_outlined,
            title: 'Camera',
            description: 'Camera access when a supported feature is enabled.',
            color: const Color(0xFF8460C9),
          ),
          SizedBox(height: 13.h),
          _FeatureRow(
            icon: Icons.mic_none_rounded,
            title: 'Microphone',
            description:
            'Microphone access when a supported feature is enabled.',
            color: const Color(0xFF239B8A),
          ),
          SizedBox(height: 13.h),
          _FeatureRow(
            icon: Icons.bar_chart_rounded,
            title: 'App usage',
            description: 'App usage information for enabled features.',
            color: const Color(0xFFBD8745),
          ),
          SizedBox(height: 16.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(12.r),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F7FC),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Text(
              'Device permissions are requested separately when needed.',
              style: TextStyle(
                fontSize: 11.sp,
                color: textSecondary,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyNotice() {
    return Container(
      padding: EdgeInsets.all(15.r),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EDFF),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: const Color(0xFFE1DBFF),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: primary,
            size: 21.sp,
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Please review the Privacy Policy and Safety Terms to '
                  'understand how information is used and shared before '
                  'you continue.',
              style: TextStyle(
                fontSize: 11.sp,
                color: textPrimary,
                height: 1.55,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentSection() {
    return Obx(
          () => InkWell(
        onTap: controller.isLoading.value
            ? null
            : () => isAccepted.value = !isAccepted.value,
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 4.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 24.h,
                width: 24.h,
                child: Checkbox(
                  value: isAccepted.value,
                  activeColor: primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(5.r),
                  ),
                  onChanged: controller.isLoading.value
                      ? null
                      : (value) {
                    isAccepted.value = value ?? false;
                  },
                ),
              ),
              SizedBox(width: 11.w),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: textPrimary,
                      height: 1.6,
                    ),
                    children: const [
                      TextSpan(
                        text: 'I have read and agree to the ',
                      ),
                      TextSpan(
                        text: 'Privacy Policy',
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      TextSpan(text: ' and '),
                      TextSpan(
                        text: 'Safety Terms.',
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
      final bool loading = controller.isLoading.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (controller.error.value.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                controller.error.value,
                style: TextStyle(
                  fontSize: 12.sp,
                  color: Colors.red.shade700,
                ),
              ),
            ),
          ],
          SizedBox(
            height: 52.h,
            child: ElevatedButton(
              onPressed: accepted && !loading
                  ? () => controller.verifyAge(groupCode: groupCode)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                disabledBackgroundColor: primary.withOpacity(0.35),
                foregroundColor: Colors.white,
                elevation: accepted && !loading ? 3 : 0,
                shadowColor: primary.withOpacity(0.25),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: loading
                  ? SizedBox(
                height: 20.h,
                width: 20.h,
                child: const CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2.5,
                ),
              )
                  : Row(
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
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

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
        Flexible(
          child: Text(
            'Please continue only after reviewing the information above.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10.sp,
              color: textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CardContainer extends StatelessWidget {
  final Widget child;

  const _CardContainer({required this.child});

  @override
  Widget build(BuildContext context) {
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
            color: const Color(0xFF5141C9).withOpacity(0.05),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _CardHeading extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color iconColor;
  final Color iconBackground;

  const _CardHeading({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.iconColor,
    required this.iconBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          height: 42.h,
          width: 42.h,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(13.r),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 22.sp,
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
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: PrivacyConsentScreen.textPrimary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: PrivacyConsentScreen.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color iconColor;
  final Color iconBackground;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.iconColor,
    required this.iconBackground,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 35.h,
          width: 35.h,
          decoration: BoxDecoration(
            color: iconBackground,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 19.sp,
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
                  color: PrivacyConsentScreen.textPrimary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                description,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: PrivacyConsentScreen.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          color: color,
          size: 20.sp,
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w600,
                  color: PrivacyConsentScreen.textPrimary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                description,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: PrivacyConsentScreen.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}