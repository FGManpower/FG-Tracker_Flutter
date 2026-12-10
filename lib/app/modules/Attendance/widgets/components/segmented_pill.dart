import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Reusable pill segmented control for Schedule presets and History tabs.
class SegmentedPill extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Color trackColor;
  final Color selectedColor;
  final Color selectedTextColor;
  final Color unselectedTextColor;
  final double height;
  final bool showSelectedShadow;

  const SegmentedPill({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.trackColor = AttendanceTokens.segmentedTrack,
    this.selectedColor = AttendanceTokens.surface,
    this.selectedTextColor = AttendanceTokens.textPrimary,
    this.unselectedTextColor = AttendanceTokens.textSecondary,
    this.height = 38,
    this.showSelectedShadow = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height.h,
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
      ),
      child: Row(
        children: List.generate(labels.length, (i) {
          final isSelected = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelected(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isSelected ? selectedColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(9.r),
                  boxShadow: isSelected && showSelectedShadow
                      ? AttendanceTokens.subtleShadow
                      : null,
                ),
                child: Text(
                  labels[i],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AttendanceTokens.textStyle(
                    size: 13,
                    weight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color:
                        isSelected ? selectedTextColor : unselectedTextColor,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
