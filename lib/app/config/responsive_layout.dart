import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Single shared responsive breakpoint helper used across the entire UI.
///
/// Rules:
/// - Touch devices (iOS / Android, including mobile browsers):
///   large UI when `shortestSide >= 600` AND available `width >= 600`.
///   - Phone portrait & phone landscape -> App UI (`shortestSide < 600`)
///   - Foldable closed -> App UI; Foldable open (>= 600) -> Large UI
///   - Tablet / iPad full screen -> Large UI; iPad split view (< 600) -> App UI
/// - Desktop (macOS / Windows / Linux):
///   large UI when available `width >= 600`.
class ResponsiveLayout {
  ResponsiveLayout._();

  static const double breakpoint = 600.0;

  static bool isTouchPlatform(BuildContext context) {
    final platform = defaultTargetPlatform;
    return platform == TargetPlatform.iOS || platform == TargetPlatform.android;
  }

  static bool isLargeScreen(BuildContext context, {double? maxWidth}) {
    final size = MediaQuery.sizeOf(context);
    final width = maxWidth ?? size.width;
    if (isTouchPlatform(context)) {
      return size.shortestSide >= breakpoint && width >= breakpoint;
    }
    return width >= breakpoint;
  }

  static bool isTabletWidth(BuildContext context, {double? maxWidth}) {
    final width = maxWidth ?? MediaQuery.sizeOf(context).width;
    return isLargeScreen(context, maxWidth: width) && width < 1024;
  }
}
