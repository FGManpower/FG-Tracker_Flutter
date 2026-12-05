import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Member attendance progress row for the Monthly Report card.
class MemberProgressRow extends StatelessWidget {
  final String name;
  final String? subtitle;
  final int markedCount;
  final int totalDays;

  const MemberProgressRow({
    super.key,
    required this.name,
    this.subtitle,
    required this.markedCount,
    required this.totalDays,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = totalDays > 0 ? (markedCount / totalDays).clamp(0.0, 1.0) : 0.0;
    final pct = ratio * 100;
    final Color barColor;
    final Color avatarBg;
    final Color avatarFg;
    if (pct >= 75) {
      barColor = AttendanceTokens.success;
      avatarBg = AttendanceTokens.successSoft;
      avatarFg = AttendanceTokens.successText;
    } else if (pct >= 40) {
      barColor = AttendanceTokens.warning;
      avatarBg = AttendanceTokens.warningSoft;
      avatarFg = AttendanceTokens.warning;
    } else {
      barColor = AttendanceTokens.danger;
      avatarBg = AttendanceTokens.dangerSoft;
      avatarFg = AttendanceTokens.dangerText;
    }

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36.w,
            height: 36.w,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: avatarBg,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials,
              style: AttendanceTokens.textStyle(
                size: 13,
                weight: FontWeight.w700,
                color: avatarFg,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AttendanceTokens.textStyle(
                          size: 14,
                          weight: FontWeight.w600,
                          color: AttendanceTokens.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Text(
                      '$markedCount / $totalDays',
                      style: AttendanceTokens.textStyle(
                        size: 14,
                        weight: FontWeight.w700,
                        color: AttendanceTokens.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AttendanceTokens.textStyle(
                      size: 11.5,
                      weight: FontWeight.w400,
                      color: AttendanceTokens.textSecondary,
                    ),
                  ),
                ],
                SizedBox(height: 6.h),
                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusPill),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 6.h,
                    backgroundColor: AttendanceTokens.divider,
                    valueColor: AlwaysStoppedAnimation<Color>(barColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
