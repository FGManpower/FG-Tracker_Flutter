import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// UI-only colour + typography tokens for the "Select Attendance Plan"
/// swipe-card screen. No business logic lives here.
class PlanSwipeColors {
  PlanSwipeColors._();

  static const Color screenBg = Color(0xFFF4F3FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color stepperTrack = Color(0xFFF1EFF8);
  static const Color inactiveDot = Color(0xFFD6D2E6);
  static const Color textPrimary = Color(0xFF17142B);
  static const Color textSecondary = Color(0xFF5E5A73);
  static const Color primary = Color(0xFF4F2BFF);
  static const Color errorRed = Color(0xFFDC2626);
  static const Color disabledBg = Color(0xFFE4E2EC);
  static const Color disabledFg = Color(0xFFA19DB3);

  static const List<BoxShadow> tinyShadow = [
    BoxShadow(color: Color(0x1417142B), blurRadius: 6, offset: Offset(0, 2)),
  ];

  static const List<BoxShadow> activeCardShadow = [
    BoxShadow(color: Color(0x3817142B), blurRadius: 40, offset: Offset(0, 18)),
  ];

  static const List<BoxShadow> footerShadow = [
    BoxShadow(color: Color(0x1417142B), blurRadius: 24, offset: Offset(0, -8)),
  ];
}

/// Main + dark colour pair for a billing period (UI mapping only).
class PlanPeriodPalette {
  final Color main;
  final Color dark;
  const PlanPeriodPalette(this.main, this.dark);

  static const PlanPeriodPalette monthly =
      PlanPeriodPalette(Color(0xFF4F2BFF), Color(0xFF2E1A9E));
  static const PlanPeriodPalette quarterly =
      PlanPeriodPalette(Color(0xFF1D6FE0), Color(0xFF14529E));
  static const PlanPeriodPalette yearly =
      PlanPeriodPalette(Color(0xFF12805C), Color(0xFF0B5A40));

  static PlanPeriodPalette of(String billingInterval) {
    switch (billingInterval.trim().toLowerCase()) {
      case 'quarterly':
        return quarterly;
      case 'yearly':
      case 'annual':
      case 'annually':
        return yearly;
      default:
        return monthly;
    }
  }
}

/// Inter font helper — the app registers each weight as its own family.
TextStyle planInter({
  required double size,
  FontWeight weight = FontWeight.w400,
  Color color = PlanSwipeColors.textPrimary,
  double? letterSpacing,
  double? height,
}) {
  final String family;
  if (weight.value >= FontWeight.w700.value) {
    family = 'InterBold';
  } else if (weight == FontWeight.w600) {
    family = 'InterSemiBold';
  } else if (weight == FontWeight.w500) {
    family = 'InterMedium';
  } else {
    family = 'InterRegular';
  }
  return TextStyle(
    fontFamily: family,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
    height: height,
  );
}

/// Responsive font size, same convention as the app's SafeAppBar:
/// scales with screen width (375 design) but stays within [min, max].
double planFs(double base, double min, double max) =>
    base.sp.clamp(min, max).toDouble();
