import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Settings row with 36x36 tinted icon tile, title + subtitle, and custom 52x32 switch.
class SettingToggleRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const SettingToggleRow({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Row(
      children: [
        Container(
          width: 36.w,
          height: 36.w,
          decoration: BoxDecoration(
            color: iconBgColor,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, size: 19.sp, color: iconColor),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AttendanceTokens.textStyle(
                  size: 14,
                  weight: FontWeight.w600,
                  color: AttendanceTokens.textPrimary,
                ),
              ),
              SizedBox(height: 2.h),
              Text(
                subtitle,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w400,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 12.w),
        Semantics(
          toggled: value,
          enabled: enabled,
          label: title,
          child: GestureDetector(
            onTap: enabled ? () => onChanged!(!value) : null,
            child: Opacity(
              opacity: enabled ? 1.0 : 0.55,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 52.w,
                height: 32.h,
                padding: EdgeInsets.all(3.w),
                decoration: BoxDecoration(
                  color: value
                      ? AttendanceTokens.primary
                      : AttendanceTokens.toggleOff,
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusPill),
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment:
                      value ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    width: 26.w,
                    height: 26.w,
                    decoration: BoxDecoration(
                      color: AttendanceTokens.surface,
                      shape: BoxShape.circle,
                      boxShadow: AttendanceTokens.subtleShadow,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
