import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// 42x42 circular weekday selector chip (M T W T F S S).
class DayChip extends StatelessWidget {
  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  const DayChip({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 42.w,
          height: 42.w,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: selected
                ? AttendanceTokens.primary
                : AttendanceTokens.surface,
            border: selected
                ? null
                : Border.all(color: AttendanceTokens.border, width: 1.5),
          ),
          child: Text(
            label,
            style: AttendanceTokens.textStyle(
              size: 13,
              weight: FontWeight.w600,
              color: selected
                  ? AttendanceTokens.surface
                  : AttendanceTokens.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
