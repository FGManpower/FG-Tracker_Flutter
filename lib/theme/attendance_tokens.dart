import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fgtracker/gen/fonts.gen.dart';

/// Design tokens for the Attendance module UI redesign.
/// Pure UI constants — no business logic or state.
abstract final class AttendanceTokens {
  // ── Brand & Surface Colors ──
  static const Color primary = Color(0xFF4F2BFF);
  static const Color primarySoft = Color(0xFFEEEAFF);
  static const Color primaryTextOnSoft = Color(0xFF3A2A9E);
  static const Color headerTabText = Color(0xFF2E1A9E);

  static const Color background = Color(0xFFF4F3FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFFAFAFD);
  static const Color segmentedTrack = Color(0xFFF1EFF8);

  static const Color border = Color(0xFFE7E4F3);
  static const Color divider = Color(0xFFEFEDF6);
  static const Color chipNeutral = Color(0xFFE9E6F5);

  static const Color textPrimary = Color(0xFF17142B);
  static const Color textSecondary = Color(0xFF5E5A73);

  // ── Semantic Colors ──
  static const Color success = Color(0xFF12805C);
  static const Color successSoft = Color(0xFFE3F6EE);
  static const Color successText = Color(0xFF0E6B4C);
  static const Color presentBg = Color(0xFFF2FAF6);
  static const Color presentBorder = Color(0xFFBFE6D4);

  static const Color danger = Color(0xFFC8323C);
  static const Color dangerSoft = Color(0xFFFCE9EA);
  static const Color dangerText = Color(0xFFB02A33);
  static const Color absentBg = Color(0xFFFDF4F4);
  static const Color absentBorder = Color(0xFFF2CDD0);

  static const Color warning = Color(0xFFC77700);
  static const Color warningSoft = Color(0xFFFFF4E0);
  static const Color toggleOff = Color(0xFFD6D2E6);
  static const Color dashedBorder = Color(0xFFB9B0F2);
  static const Color dragHandle = Color(0xFFD2CEE3);

  // ── Radii ──
  static double get radiusCard => 20.r;
  static double get radiusSheetCard => 18.r;
  static double get radiusTile => 14.r;
  static double get radiusInput => 12.r;
  static double get radiusButton => 14.r;
  static double get radiusPill => 999.r;

  // ── Spacing ──
  static double get screenPadding => 16.w;
  static double get cardGap => 14.h;
  static double get cardPadding => 16.w;
  static double get minTouchTarget => 44.w;

  // ── Shadows ──
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF17142B).withValues(alpha: 0.06),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: const Color(0xFF4F2BFF).withValues(alpha: 0.08),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get subtleShadow => [
        BoxShadow(
          color: const Color(0xFF17142B).withValues(alpha: 0.06),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];

  // ── Typography (Inter) ──
  static TextStyle textStyle({
    required double size,
    FontWeight weight = FontWeight.w400,
    Color color = textPrimary,
    double? height,
  }) {
    final String family;
    if (weight == FontWeight.w700) {
      family = FontFamily.interBold;
    } else if (weight == FontWeight.w600) {
      family = FontFamily.interSemiBold;
    } else if (weight == FontWeight.w500) {
      family = FontFamily.interMedium;
    } else {
      family = FontFamily.interRegular;
    }
    return TextStyle(
      fontFamily: family,
      fontSize: size.sp,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }
}
