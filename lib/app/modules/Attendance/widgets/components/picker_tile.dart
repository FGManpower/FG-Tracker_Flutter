import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// 2-column time/date picker tile used in the Create Attendance Schedule card.
class PickerTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;

  const PickerTile({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AttendanceTokens.inputFill,
      borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
        child: Container(
          constraints: BoxConstraints(minHeight: AttendanceTokens.minTouchTarget),
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
            border: Border.all(color: AttendanceTokens.border, width: 1.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AttendanceTokens.textStyle(
                  size: 11,
                  weight: FontWeight.w600,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AttendanceTokens.textStyle(
                  size: 16,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
