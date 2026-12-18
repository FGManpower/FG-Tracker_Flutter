import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/JoinGroup_Controller.dart';
import 'package:fgtracker/app/Core/values/bottomSheet.dart';
import 'package:fgtracker/app/Core/values/Dialog/DialogBox.dart';
import '../../../Core/constant/BottomSheet/bottom_actions_bar.dart';

class SafeKidsWelcomeScreen extends StatelessWidget {
  final bool isParent;

  const SafeKidsWelcomeScreen({
    super.key,
    required this.isParent,
  });

  static const Color primary = Color(0xFF6845D2);
  static const Color primaryLight = Color(0xFFF4F0FF);
  static const Color dark = Color(0xFF202139);
  static const Color teal = Color(0xFF258F9A);
  static const Color tealLight = Color(0xFFEDF9F8);
  static const Color pageBg = Color(0xFFFCFCFE);

  void _createSafeKidsGroup() {
    showCreateGroupSheet(isSafeKid: true);
  }

  void _joinSafeKidsGroup(BuildContext context) {
    final groupController = Get.isRegistered<GroupController>()
        ? Get.find<GroupController>()
        : Get.put(GroupController());

    final joinController = Get.isRegistered<JoinGroupController>()
        ? Get.find<JoinGroupController>()
        : Get.put(JoinGroupController());

    DialogBox().showQRScanOptions(
      context,
      controller: joinController,
      groupController: groupController,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: pageBg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 7.h, 18.w, 0),
              child: Row(
                children: [
                  Material(
                    color: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13.r),
                      side: const BorderSide(color: Color(0xFFE4E3ED)),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13.r),
                      onTap: Get.back,
                      child: SizedBox(
                        height: 42.r,
                        width: 42.r,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          color: dark,
                          size: 21.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Set up Safe-Kids',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: dark,
                            fontSize: 18.sp,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.25,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Choose the role of this device to link with your family',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: const Color(0xFF77788B),
                            fontSize: 10.5.sp,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 16.h),
                child: Column(
                  children: [
                    _RoleCard(
                      roleLabel: 'PARENT / GUARDIAN',
                      title: 'I am a Parent',
                      description:
                          'Protect your family, view live locations, and manage child safety.',
                      roleColor: primary,
                      roleTint: primaryLight,
                      illustration: Image.asset(
                        'assets/images/safe_kids_parent_illustration.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                      ),
                      features: const [
                        _RoleFeature(Icons.location_on_outlined,
                            'Create family group & invite children'),
                        _RoleFeature(Icons.map_outlined,
                            'Real-time location & 5-minute address history'),
                        _RoleFeature(Icons.shield_outlined,
                            'On-demand camera, audio & usage insights'),
                      ],
                      buttonText: 'Continue as Parent',
                      filled: true,
                      emphasized: isParent,
                      onPressed: _createSafeKidsGroup,
                    ),
                    SizedBox(height: 18.h),
                    _RoleCard(
                      roleLabel: 'CHILD / TEEN • UNDER 18',
                      title: 'I am a Child',
                      description:
                          'Join your parent’s group, verify your age, and control your features.',
                      roleColor: teal,
                      roleTint: tealLight,
                      illustration: Image.asset(
                        'assets/images/safe_kids_child_illustration.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                      ),
                      features: const [
                        _RoleFeature(Icons.qr_code_2_rounded,
                            'Join via QR code or 9-digit binding code'),
                        _RoleFeature(Icons.badge_outlined,
                            'Verify age & relationship securely via DigiLocker'),
                        _RoleFeature(Icons.do_not_disturb_on_outlined,
                            'Full control over camera, sound & instant SOS alert'),
                      ],
                      buttonText: 'Continue as Child',
                      filled: false,
                      emphasized: !isParent,
                      onPressed: () => _joinSafeKidsGroup(context),
                    ),
                    SizedBox(height: 13.h),
                    _privacyNotice(),
                    SizedBox(height: 8.h),
                    GestureDetector(
                      onTap: () => Get.snackbar(
                        'Setup Guide',
                        'Setup guide will be available here.',
                        snackPosition: SnackPosition.BOTTOM,
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 3.h),
                        child: RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: TextStyle(
                              color: const Color(0xFF77788B),
                              fontSize: 10.5.sp,
                            ),
                            children: const [
                              WidgetSpan(
                                alignment: PlaceholderAlignment.middle,
                                child: Icon(
                                  Icons.help_outline_rounded,
                                  size: 14,
                                  color: Color(0xFF77788B),
                                ),
                              ),
                              TextSpan(text: '  Need help choosing? '),
                              TextSpan(
                                text: 'View Setup Guide',
                                style: TextStyle(
                                  color: primary,
                                  fontWeight: FontWeight.w700,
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
          ],
        ),
      ),
    );
  }

  Widget _privacyNotice() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 9.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11.r),
        border: Border.all(color: const Color(0xFFE5E4EC)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 17.sp,
            color: const Color(0xFF77788B),
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              'DPDP Act Compliant • Secure parent-child binding verified via official DigiLocker API',
              style: TextStyle(
                color: const Color(0xFF414256),
                fontSize: 10.5.sp,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String roleLabel;
  final String title;
  final String description;
  final Color roleColor;
  final Color roleTint;
  final Widget illustration;
  final List<_RoleFeature> features;
  final String buttonText;
  final bool filled;
  final bool emphasized;
  final VoidCallback onPressed;

  const _RoleCard({
    required this.roleLabel,
    required this.title,
    required this.description,
    required this.roleColor,
    required this.roleTint,
    required this.illustration,
    required this.features,
    required this.buttonText,
    required this.filled,
    required this.emphasized,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(15.w, 14.h, 15.w, 14.h),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFFFAF8FF) : const Color(0xFFF5FBFB),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: roleColor.withOpacity(emphasized ? 0.38 : 0.23),
          width: emphasized ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: roleColor.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 9.w,
                        vertical: 5.h,
                      ),
                      decoration: BoxDecoration(
                        color: roleColor,
                        borderRadius: BorderRadius.circular(30.r),
                        boxShadow: [
                          BoxShadow(
                            color: roleColor.withOpacity(0.18),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            filled
                                ? Icons.verified_user_rounded
                                : Icons.child_care_rounded,
                            color: Colors.white,
                            size: 13.sp,
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            roleLabel,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8.7.sp,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      title,
                      style: TextStyle(
                        color: const Color(0xFF28233D),
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 4.w),
              SizedBox(width: 98.w, height: 88.h, child: illustration),
            ],
          ),
          SizedBox(height: 1.h),
          Text(
            description,
            style: TextStyle(
              color: const Color(0xFF38394B),
              fontSize: 11.7.sp,
              height: 1.35,
            ),
          ),
          SizedBox(height: 8.h),
          ...features.map(
            (feature) => Padding(
              padding: EdgeInsets.symmetric(vertical: 3.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(feature.icon, size: 15.sp, color: roleColor),
                  SizedBox(width: 7.w),
                  Expanded(
                    child: Text(
                      feature.text,
                      style: TextStyle(
                        color: const Color(0xFF262637),
                        fontSize: 11.sp,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 9.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: filled
                ? ElevatedButton(
                    onPressed: onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: roleColor,
                      foregroundColor: Colors.white,
                      elevation: 2,
                      shadowColor: roleColor.withOpacity(0.25),
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11.r),
                      ),
                    ),
                    child: _buttonContent(),
                  )
                : OutlinedButton(
                    onPressed: onPressed,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: roleTint,
                      foregroundColor: roleColor,
                      side: BorderSide(
                        color: roleColor.withOpacity(0.4),
                        width: 1.1,
                      ),
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11.r),
                      ),
                    ),
                    child: _buttonContent(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buttonContent() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          buttonText,
          style: TextStyle(fontSize: 12.2.sp, fontWeight: FontWeight.w800),
        ),
        SizedBox(width: 7.w),
        Icon(Icons.arrow_forward_rounded, size: 16.sp),
      ],
    );
  }
}

class _RoleFeature {
  final IconData icon;
  final String text;
  const _RoleFeature(this.icon, this.text);
}
