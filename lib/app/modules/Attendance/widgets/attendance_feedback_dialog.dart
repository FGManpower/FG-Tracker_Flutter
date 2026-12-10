import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

enum AttendanceFeedbackType { success, error, warning }

/// Professional centered dialog for Attendance success, warning, and error states.
class AttendanceFeedbackDialog {
  AttendanceFeedbackDialog._();

  static String cleanMessage(dynamic raw) {
    var msg = (raw ?? '').toString().trim();
    if (msg.startsWith('Exception: ')) {
      msg = msg.substring('Exception: '.length).trim();
    }
    if (msg.isEmpty) {
      return appL10n.common_somethingWentWrong;
    }
    return msg;
  }

  static Future<void> showSuccess({
    BuildContext? context,
    String? title,
    required String message,
    String? buttonText,
    VoidCallback? onOk,
  }) {
    return _show(
      context: context,
      type: AttendanceFeedbackType.success,
      title: title ?? appL10n.common_success,
      message: message,
      buttonText: buttonText ?? appL10n.common_ok,
      onOk: onOk,
    );
  }

  static Future<void> showError({
    BuildContext? context,
    String? title,
    required dynamic message,
    String? buttonText,
    VoidCallback? onOk,
  }) {
    return _show(
      context: context,
      type: AttendanceFeedbackType.error,
      title: title ?? appL10n.common_error,
      message: cleanMessage(message),
      buttonText: buttonText ?? appL10n.common_ok,
      onOk: onOk,
    );
  }

  static Future<void> showWarning({
    BuildContext? context,
    String? title,
    required dynamic message,
    String? buttonText,
    VoidCallback? onOk,
  }) {
    return _show(
      context: context,
      type: AttendanceFeedbackType.warning,
      title: title ?? appL10n.attendance_attention,
      message: cleanMessage(message),
      buttonText: buttonText ?? appL10n.common_gotIt,
      onOk: onOk,
    );
  }

  static Future<void> _show({
    BuildContext? context,
    required AttendanceFeedbackType type,
    required String title,
    required String message,
    required String buttonText,
    VoidCallback? onOk,
  }) async {
    final ctx = (context != null && context.mounted)
        ? context
        : (Get.overlayContext ?? Get.context);
    if (ctx == null) return;

    final Color fgColor;
    final Color bgColor;
    final IconData icon;
    switch (type) {
      case AttendanceFeedbackType.success:
        fgColor = const Color(0xFF16A34A);
        bgColor = const Color(0xFFDCFCE7);
        icon = Icons.check_circle_rounded;
        break;
      case AttendanceFeedbackType.warning:
        fgColor = const Color(0xFFD97706);
        bgColor = const Color(0xFFFEF3C7);
        icon = Icons.warning_amber_rounded;
        break;
      case AttendanceFeedbackType.error:
        fgColor = const Color(0xFFDC2626);
        bgColor = const Color(0xFFFEE2E2);
        icon = Icons.error_outline_rounded;
        break;
    }

    await showDialog<void>(
      context: ctx,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.r),
          ),
          insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
          child: Padding(
            padding: EdgeInsets.fromLTRB(22.w, 24.h, 22.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: fgColor, size: 30.sp),
                ),
                SizedBox(height: 14.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                SizedBox(height: 8.h),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 220.h),
                  child: SingleChildScrollView(
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        height: 1.45,
                        color: const Color(0xFF475569),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                SizedBox(
                  width: double.infinity,
                  height: 44.h,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(dialogCtx).pop();
                      onOk?.call();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: type == AttendanceFeedbackType.success
                          ? const Color(0xFF16A34A)
                          : const Color(0xFF5A3EFE),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      buttonText,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
