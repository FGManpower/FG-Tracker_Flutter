import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

enum StatusChipTone { live, scheduled, closed, custom }

/// Pill status badge used on Attendance cards and Schedule tiles.
class StatusChip extends StatelessWidget {
  final String label;
  final StatusChipTone tone;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final bool showDot;
  final IconData? icon;

  const StatusChip({
    super.key,
    required this.label,
    this.tone = StatusChipTone.closed,
    this.foregroundColor,
    this.backgroundColor,
    this.showDot = false,
    this.icon,
  });

  factory StatusChip.live({String label = 'Live'}) => StatusChip(
        label: label,
        tone: StatusChipTone.live,
        showDot: true,
      );

  factory StatusChip.scheduled({String label = 'Scheduled'}) => StatusChip(
        label: label,
        tone: StatusChipTone.scheduled,
      );

  factory StatusChip.closed({String label = 'Closed'}) => StatusChip(
        label: label,
        tone: StatusChipTone.closed,
      );

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    switch (tone) {
      case StatusChipTone.live:
        bg = backgroundColor ?? AttendanceTokens.successSoft;
        fg = foregroundColor ?? AttendanceTokens.successText;
      case StatusChipTone.scheduled:
        bg = backgroundColor ?? AttendanceTokens.primarySoft;
        fg = foregroundColor ?? AttendanceTokens.primaryTextOnSoft;
      case StatusChipTone.closed:
        bg = backgroundColor ?? AttendanceTokens.chipNeutral;
        fg = foregroundColor ?? AttendanceTokens.textSecondary;
      case StatusChipTone.custom:
        bg = backgroundColor ?? AttendanceTokens.chipNeutral;
        fg = foregroundColor ?? AttendanceTokens.textSecondary;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                color: fg,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 5.w),
          ] else if (icon != null) ...[
            Icon(icon, size: 12.sp, color: fg),
            SizedBox(width: 4.w),
          ],
          Text(
            label,
            style: AttendanceTokens.textStyle(
              size: 11.5,
              weight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
