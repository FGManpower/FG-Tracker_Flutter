import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/modules/banners/Views/my_banners_screen.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class BannerPaymentSuccessScreen extends StatelessWidget {
  const BannerPaymentSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          Get.offAllNamed(Routes.Home_Screen);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.primarySecondaryBackground,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 28.w),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Success icon
                Container(
                  width: 90.w,
                  height: 90.w,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF7E7DE8),
                        Color(0xFF5045B9),
                      ],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryDarkblue.withValues(alpha: 0.30),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 46.sp,
                    color: AppColors.white,
                  ),
                ),
                SizedBox(height: 28.h),

                // Heading
                Text(
                  context.l10n.banner_paymentSuccessTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w800,
                    color: AppColors.authTextNavy,
                  ),
                ),
                SizedBox(height: 10.h),

                // Subtitle
                Text(
                  context.l10n.banner_paymentSuccessSubtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontFamily: FontFamily.interRegular,
                    color: AppColors.primarySecondaryElementText,
                    height: 1.55,
                  ),
                ),
                SizedBox(height: 36.h),

                // Status pill
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: AppColors.authIconBgCircle,
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(
                      color: AppColors.primaryDarkblue.withValues(alpha: 0.20),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8.w,
                        height: 8.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEA7D3F),
                          shape: BoxShape.circle,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        context.l10n.banner_statusPendingReview,
                        style: TextStyle(
                          fontSize: 12.sp,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primaryDarkblue,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 40.h),

                // View in My Ads (primary)
                SizedBox(
                  width: double.infinity,
                  height: 50.h,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDarkblue,
                      foregroundColor: AppColors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    onPressed: () => Get.offAll(() => const MyBannersScreen()),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.campaign_rounded, size: 18.sp),
                        SizedBox(width: 8.w),
                        Text(
                          context.l10n.banner_viewInMyAds,
                          style: TextStyle(
                            fontSize: 15.sp,
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 12.h),

                // Back to Home (outline)
                SizedBox(
                  width: double.infinity,
                  height: 50.h,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.authTextNavy,
                      side: BorderSide(
                        color: ToggleThemeData.GreyShade,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    onPressed: () => Get.offAllNamed(Routes.Home_Screen),
                    child: Text(
                      context.l10n.banner_backToHome,
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: AppColors.authTextNavy,
                      ),
                    ),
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
