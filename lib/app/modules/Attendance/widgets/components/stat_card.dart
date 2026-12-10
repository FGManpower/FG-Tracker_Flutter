import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Compact summary metric card for the Monthly Report tab.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
        border: Border.all(color: AttendanceTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 11,
              weight: FontWeight.w600,
              color: AttendanceTokens.textSecondary,
              height: 1.25,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 24,
              weight: FontWeight.w700,
              color: valueColor ?? AttendanceTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
