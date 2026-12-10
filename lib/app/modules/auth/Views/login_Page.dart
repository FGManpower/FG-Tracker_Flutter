import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/modules/auth/Auth_Widget/english_country_picker.dart';
import 'package:fgtracker/app/modules/auth/Controller/login_controller.dart';
import 'package:fgtracker/app/modules/auth/Auth_Widget/hexagon_badge.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:url_launcher/url_launcher.dart';

class LoginPage extends GetView<Login_Controller> {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    final bool isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF7E7DE8),
              Color(0xFF8E8DF0),
              Color(0xFFCFCBFA),
              Color(0xFFEEEDFD),
            ],
            stops: [0.0, 0.35, 0.68, 1.0],
          ),
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: isKeyboardOpen
                        ? const ClampingScrollPhysics()
                        : const NeverScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints:
                          BoxConstraints(minHeight: constraints.maxHeight),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: isKeyboardOpen ? 18.h : 85.h),
                            // Top Header: Welcome Back + compact Location Pin & Background Effect (all inside scroll view)
                            SizedBox(
                              width: double.infinity,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // Top-right background effect & Location Pin (compact size)
                                  if (!isKeyboardOpen)
                                    Positioned(
                                      top: -25.h,
                                      right: -35.w,
                                      child: SizedBox(
                                        width: 245.w,
                                        height: 245.h,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Positioned(
                                              top: -30.h,
                                              right: -20.w,
                                              width: 230.w,
                                              height: 310.h,
                                              child: Opacity(
                                                opacity: 0.85,
                                                child:
                                                    _buildAuthWatermarkImage(),
                                              ),
                                            ),
                                            Positioned(
                                              top: 32.h,
                                              right: 18.w,
                                              child: Image.asset(
                                                Assets.images.loctionIcon.path,
                                                width: 185.w,
                                                height: 185.h,
                                                fit: BoxFit.contain,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  // Left-side Welcome Back text
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 4.w),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Welcome\nBack! 👋",
                                          style: TextStyle(
                                            color: AppColors.white,
                                            fontSize:
                                                isKeyboardOpen ? 24.sp : 32.sp,
                                            fontWeight: FontWeight.bold,
                                            fontFamily: FontFamily.interBold,
                                            height: 1.15,
                                          ),
                                        ),
                                        SizedBox(height: 8.h),
                                        Container(
                                          width: 42.w,
                                          height: 3.5.h,
                                          decoration: BoxDecoration(
                                            color: AppColors.authIconBar,
                                            borderRadius:
                                                BorderRadius.circular(2.r),
                                          ),
                                        ),
                                        if (!isKeyboardOpen) ...[
                                          SizedBox(height: 12.h),
                                          SizedBox(
                                            width: 180.w,
                                            child: Text(
                                              "Great to see you again.\nLog in to access your account\nand explore our latest features.",
                                              style: TextStyle(
                                                color: AppColors.white
                                                    .withValues(alpha: 0.9),
                                                fontSize: 13.sp,
                                                fontFamily:
                                                    FontFamily.interRegular,
                                                height: 1.4,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: isKeyboardOpen ? 16.h : 36.h),
                            Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.topCenter,
                              children: [
                                Container(
                                  margin: EdgeInsets.only(top: 40.h),
                                  padding: EdgeInsets.only(
                                    left: 20.w,
                                    right: 20.w,
                                    top: 48.h,
                                    bottom: 28.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(30.r),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.authGradientTop
                                            .withValues(alpha: 0.14),
                                        blurRadius: 28,
                                        spreadRadius: 1,
                                        offset: const Offset(0, 10),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        "Log In",
                                        style: TextStyle(
                                          color: AppColors.authTextNavy,
                                          fontSize: 24.sp,
                                          fontWeight: FontWeight.bold,
                                          fontFamily: FontFamily.interBold,
                                        ),
                                      ),
                                      SizedBox(height: 3.h),
                                      Text(
                                        "to Continue",
                                        style: TextStyle(
                                          color: AppColors.authGradientTop,
                                          fontSize: 16.sp,
                                          fontWeight: FontWeight.w600,
                                          fontFamily: FontFamily.interBold,
                                        ),
                                      ),
                                      SizedBox(height: 24.h),
                                      Form(
                                        key: controller.loginKey,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildPhoneInputField(context),
                                            Obx(
                                              () => controller.mobileErrorText
                                                      .value.isNotEmpty
                                                  ? Padding(
                                                      padding: EdgeInsets.only(
                                                          left: 10.w, top: 8.h),
                                                      child: Text(
                                                        controller
                                                            .mobileErrorText
                                                            .value,
                                                        style: TextStyle(
                                                          color:
                                                              AppColors.darkRed,
                                                          fontSize: 12.sp,
                                                          fontFamily: FontFamily
                                                              .interMedium,
                                                        ),
                                                      ),
                                                    )
                                                  : const SizedBox.shrink(),
                                            ),
                                            SizedBox(height: 16.h),
                                            _buildTermsCheckbox(context),
                                            SizedBox(height: 18.h),
                                            AuthGradientButton(
                                              label: "Log In to Continue",
                                              onTap: () => controller.login(),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Positioned(
                                  top: 0,
                                  child: HexagonBadge(
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      size: 34.sp,
                                      color: AppColors.authGradientTop,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 24.h),
                            if (!isKeyboardOpen)
                              _buildBottomSecurityBadge(context),
                            SizedBox(height: 35.h),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneInputField(BuildContext context) {
    return Container(
      height: 56.h,
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(30.r),
        border: Border.all(
          color: AppColors.authMainLavender,
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(24.r),
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (_) => EnglishCountryPickerDialog(
                  selectedIso: controller.selectedCountryIso.value,
                  onSelected: controller.selectCountry,
                ),
              );
            },
            child: Obx(
              () => Container(
                width: 105.w,
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 8.h),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'flags/${controller.selectedCountryIso.value.toLowerCase()}.png',
                      package: 'country_code_picker',
                      width: 20.sp,
                      errorBuilder: (_, __, ___) => SizedBox(width: 20.sp),
                    ),
                    SizedBox(width: 5.w),
                    Flexible(
                      child: Text(
                        controller.selectedDialCode.value,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: AppColors.authTextNavy,
                          fontWeight: FontWeight.w600,
                          fontFamily: FontFamily.interMedium,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_drop_down,
                      size: 18.sp,
                      color: AppColors.authTextNavy,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            height: 24.h,
            width: 1.w,
            color: AppColors.authMainLavender,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Center(
              child: Obx(
                () => TextFormField(
                  focusNode: controller.phoneFocusNode,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(
                      controller.selectedDialCode.value == '+91' ? 10 : 15,
                    ),
                  ],
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    fontFamily: FontFamily.interMedium,
                    color: AppColors.authTextNavy,
                  ),
                  controller: controller.mobNoController,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  maxLength:
                      controller.selectedDialCode.value == '+91' ? 10 : 15,
                  decoration: InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText: context.l10n.login_enterMobileNumber,
                    hintStyle: TextStyle(
                      fontSize: 13.5.sp,
                      color: const Color(0xFF9E9EAF),
                      fontFamily: FontFamily.interRegular,
                    ),
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (value) {
                    controller.checkAndDismissKeyboard(value);
                  },
                  onFieldSubmitted: (_) {
                    controller.phoneFocusNode.unfocus();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomSecurityBadge(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.centerRight,
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.only(
            top: 13.h,
            bottom: 13.h,
            left: 18.w,
            right: 70.w,
          ),
          decoration: BoxDecoration(
            color: AppColors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(25.r),
            boxShadow: [
              BoxShadow(
                color: AppColors.authGradientTop.withValues(alpha: 0.10),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.verified_rounded,
                color: AppColors.authGradientTop,
                size: 24.sp,
              ),
              SizedBox(width: 8.w),
              RichText(
                text: TextSpan(
                  style: TextStyle(
                    color: AppColors.authTextNavy,
                    fontSize: 12.sp,
                    fontFamily: FontFamily.interMedium,
                  ),
                  children: () {
                    final fullText = context.l10n.login_dataSecure('100%');
                    final parts = fullText.split('100%');
                    return [
                      TextSpan(text: parts.first),
                      TextSpan(
                        text: "100% ",
                        style: TextStyle(
                          color: AppColors.authGradientTop,
                          fontWeight: FontWeight.bold,
                          fontFamily: FontFamily.interBold,
                        ),
                      ),
                      if (parts.length > 1)
                        TextSpan(
                            text: parts.sublist(1).join('100%').trimLeft()),
                    ];
                  }(),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: 8.w,
          top: -29.h,
          child: Image.asset(
            Assets.images.lock3d.path,
            height: 90.h,
            width: 90.w,
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox(BuildContext context) {
    return Obx(() {
      final isChecked = controller.isTermsAccepted.value;
      final hasError = controller.termsErrorText.value.isNotEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => controller.toggleTermsAccepted(!isChecked),
                  child: Padding(
                    padding: EdgeInsets.only(top: 1.h, right: 10.w),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: 20.w,
                      height: 20.w,
                      decoration: BoxDecoration(
                        color: isChecked
                            ? AppColors.authGradientTop
                            : AppColors.white,
                        borderRadius: BorderRadius.circular(6.r),
                        border: Border.all(
                          color: isChecked
                              ? AppColors.authGradientTop
                              : (hasError
                                  ? AppColors.darkRed
                                  : AppColors.authIconBar),
                          width: 1.5,
                        ),
                      ),
                      child: isChecked
                          ? Icon(
                              Icons.check_rounded,
                              size: 14.sp,
                              color: AppColors.white,
                            )
                          : null,
                    ),
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        height: 1.45,
                        color: AppColors.authTextNavy.withValues(alpha: 0.78),
                        fontFamily: FontFamily.interRegular,
                      ),
                      children: [
                        const TextSpan(text: 'I agree to the '),
                        TextSpan(
                          text: 'Terms & Conditions',
                          style: TextStyle(
                            color: AppColors.authGradientTop,
                            fontFamily: FontFamily.interBold,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.authGradientTop,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => _openPolicyUrl(
                                'https://fgtracker.fgmanpower.com/terms/'),
                        ),
                        const TextSpan(text: ' and '),
                        TextSpan(
                          text: 'Privacy Policy',
                          style: TextStyle(
                            color: AppColors.authGradientTop,
                            fontFamily: FontFamily.interBold,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.authGradientTop,
                          ),
                          recognizer: TapGestureRecognizer()
                            ..onTap = () => _openPolicyUrl(
                                'https://fgtracker.fgmanpower.com/privacy-policy/'),
                        ),
                        const TextSpan(text: '.'),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (hasError)
            Padding(
              padding: EdgeInsets.only(left: 10.w, top: 6.h),
              child: Text(
                controller.termsErrorText.value,
                style: TextStyle(
                  color: AppColors.darkRed,
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interMedium,
                ),
              ),
            ),
        ],
      );
    });
  }

  Future<void> _openPolicyUrl(String urlString) async {
    try {
      final Uri url = Uri.parse(urlString);
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        AppLog.d('Could not launch $url');
      }
    } catch (e) {
      AppLog.d(e.toString());
    }
  }

  static Widget _buildAuthWatermarkImage() {
    return Assets.images.authArcBg.image(
      fit: BoxFit.contain,
      alignment: Alignment.topRight,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }
}
