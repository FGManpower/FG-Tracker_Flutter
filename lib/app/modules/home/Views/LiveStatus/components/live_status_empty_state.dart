import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Consistent empty-state card/section used across the 4 Home LiveStatus tabs.
class LiveStatusEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool compact;

  const LiveStatusEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final double circleSize = compact ? 50.w : 64.w;
    final double iconSize = compact ? 22.sp : 28.sp;

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 24.w,
        vertical: compact ? 20.h : 44.h,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: circleSize,
            height: circleSize,
            decoration: const BoxDecoration(
              color: Color(0xFFEDE9FE),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: iconSize,
              color: const Color(0xFF5D47F1),
            ),
          ),
          SizedBox(height: compact ? 10.h : 14.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: compact ? 13.5.sp : 15.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1B1830),
            ),
          ),
          if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
            SizedBox(height: 5.h),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interRegular,
                color: const Color(0xFF77738C),
                height: 1.4,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
