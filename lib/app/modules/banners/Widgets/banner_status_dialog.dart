import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum _BannerDialogTone { error, success, info }

class BannerStatusDialog {
  BannerStatusDialog._();

  static String cleanMessage(Object raw) {
    var msg = raw.toString().trim();
    if (msg.startsWith('Exception:')) {
      msg = msg.substring('Exception:'.length).trim();
    }
    return msg.isEmpty ? appL10n.common_somethingWentWrong : msg;
  }

  static Future<void> showError(
    BuildContext context, {
    String? title,
    required Object message,
    String? buttonText,
  }) {
    return _show(
      context,
      tone: _BannerDialogTone.error,
      title: title ?? context.l10n.banner_somethingWentWrongTitle,
      message: cleanMessage(message),
      buttonText: buttonText ?? context.l10n.common_ok,
    );
  }

  static Future<void> showSuccess(
    BuildContext context, {
    String? title,
    required String message,
    String? buttonText,
  }) {
    return _show(
      context,
      tone: _BannerDialogTone.success,
      title: title ?? context.l10n.common_success,
      message: cleanMessage(message),
      buttonText: buttonText ?? context.l10n.common_done,
    );
  }

  static Future<void> showInfo(
    BuildContext context, {
    String? title,
    required String message,
    String? buttonText,
  }) {
    return _show(
      context,
      tone: _BannerDialogTone.info,
      title: title ?? context.l10n.banner_noticeTitle,
      message: cleanMessage(message),
      buttonText: buttonText ?? context.l10n.common_gotIt,
    );
  }

  static Future<void> _show(
    BuildContext context, {
    required _BannerDialogTone tone,
    required String title,
    required String message,
    required String buttonText,
  }) {
    if (!context.mounted) return Future.value();

    final Color accent;
    final Color bgTint;
    final IconData icon;

    switch (tone) {
      case _BannerDialogTone.error:
        accent = const Color(0xFFD92D20);
        bgTint = const Color(0xFFFEE4E2);
        icon = Icons.error_outline_rounded;
        break;
      case _BannerDialogTone.success:
        accent = const Color(0xFF039855);
        bgTint = const Color(0xFFD1FADF);
        icon = Icons.check_circle_outline_rounded;
        break;
      case _BannerDialogTone.info:
        accent = ToggleThemeData.darkPurple;
        bgTint = ToggleThemeData.darkPurple.withValues(alpha: 0.12);
        icon = Icons.info_outline_rounded;
        break;
    }

    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56.w,
                height: 56.w,
                decoration: BoxDecoration(
                  color: bgTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: accent, size: 30.sp),
              ),
              SizedBox(height: 14.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16.5.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: AppColors.authTextNavy,
                ),
              ),
              SizedBox(height: 8.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 200.h),
                child: SingleChildScrollView(
                  child: Text(
                    message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontFamily: FontFamily.interRegular,
                      color: AppColors.primarySecondaryElementText,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 18.h),
              SizedBox(
                width: double.infinity,
                height: 44.h,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    buttonText,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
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
