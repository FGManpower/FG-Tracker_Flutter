import 'package:flutter/material.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

/// Pure UI card container for the Attendance chat card.
class AttendanceCard extends StatelessWidget {
  final Widget? header;
  final Widget child;
  final EdgeInsetsGeometry? padding;

  const AttendanceCard({
    super.key,
    this.header,
    required this.child,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusCard),
        border: Border.all(color: AttendanceTokens.border, width: 1),
        boxShadow: AttendanceTokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (header != null) ...[
            header!,
            SizedBox(height: AttendanceTokens.cardGap),
          ],
          child,
        ],
      ),
    );
  }
}
