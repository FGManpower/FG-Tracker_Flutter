import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Option bar used inside [AttendanceChatCard] for voting and displaying results.
class PollOptionBar extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool showResults;
  final int count;
  final double ratio;
  final Color fillColor;
  final Color accentColor;
  final bool requiresPhoto;
  final VoidCallback? onTap;

  const PollOptionBar({
    super.key,
    required this.label,
    this.isSelected = false,
    this.showResults = false,
    this.count = 0,
    this.ratio = 0.0,
    this.fillColor = AttendanceTokens.primarySoft,
    this.accentColor = AttendanceTokens.success,
    this.requiresPhoto = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (ratio.clamp(0.0, 1.0) * 100).round();
    final borderColor = isSelected ? accentColor : AttendanceTokens.border;
    final borderWidth = isSelected ? 2.0 : 1.5;

    return Semantics(
      button: onTap != null,
      selected: isSelected,
      label: showResults ? '$label, $count votes, $pct percent' : label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
          child: Container(
            constraints: BoxConstraints(minHeight: 52.h),
            decoration: BoxDecoration(
              color: AttendanceTokens.surface,
              borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
              border: Border.all(color: borderColor, width: borderWidth),
            ),
            child: ClipRRect(
              borderRadius:
                  BorderRadius.circular(AttendanceTokens.radiusTile - 1),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  if (showResults && ratio > 0)
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: ratio.clamp(0.0, 1.0),
                        child: Container(color: fillColor),
                      ),
                    ),
                  Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                    child: Row(
                      children: [
                        _RadioIndicator(
                          isSelected: isSelected,
                          accentColor: accentColor,
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AttendanceTokens.textStyle(
                              size: 14,
                              weight: FontWeight.w600,
                              color: AttendanceTokens.textPrimary,
                            ),
                          ),
                        ),
                        if (requiresPhoto && !showResults) ...[
                          SizedBox(width: 8.w),
                          Icon(
                            Icons.photo_camera_outlined,
                            size: 18.sp,
                            color: AttendanceTokens.textSecondary,
                          ),
                        ],
                        if (showResults) ...[
                          SizedBox(width: 8.w),
                          Text(
                            '$count · $pct%',
                            style: AttendanceTokens.textStyle(
                              size: 14,
                              weight: FontWeight.w700,
                              color: isSelected
                                  ? accentColor
                                  : AttendanceTokens.textPrimary,
                            ),
                          ),
                        ],
                      ],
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

class _RadioIndicator extends StatelessWidget {
  final bool isSelected;
  final Color accentColor;

  const _RadioIndicator({
    required this.isSelected,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: 22.w,
      height: 22.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isSelected ? accentColor : Colors.transparent,
        border: Border.all(
          color: isSelected ? accentColor : AttendanceTokens.toggleOff,
          width: 2,
        ),
      ),
      child: isSelected
          ? Icon(
              Icons.check_rounded,
              size: 14.sp,
              color: AttendanceTokens.surface,
            )
          : null,
    );
  }
}
