import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only design tokens for Safety A4 redesign.
class SafetyA4Colors {
  SafetyA4Colors._();

  static const Color primary = Color(0xFF6B4DFF);
  static const Color primaryDark = Color(0xFF5338EE);
  static const Color primarySoft = Color(0xFFEEEAFF);
  static const Color plansBorder = Color(0xFFD9D1FF);
  static const Color background = Color(0xFFF4F3FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFE7E4F3);
  static const Color divider = Color(0xFFEFEDF6);
  static const Color textPrimary = Color(0xFF17142B);
  static const Color textSecondary = Color(0xFF5E5A73);
  static const Color textBody = Color(0xFF3B3753);
  static const Color chevronMuted = Color(0xFF9A95B0);
  static const Color listTileBg = Color(0xFFF1EFF6);
  static const Color dragHandle = Color(0xFFD6D2E6);

  static const Color success = Color(0xFF12805C);
  static const Color successLight = Color(0xFF1A9A70);

  static const Color danger = Color(0xFFC8323C);
  static const Color dangerLight = Color(0xFFD94A54);
  static const Color dangerSoft = Color(0xFFFCE9EA);
  static const Color messageCardBg = Color(0xFFFDF4F4);
  static const Color messageCardBorder = Color(0xFFF2CDD0);

  static const Color routeBlue = Color(0xFF1D6FE0);
  static const Color routeDark = Color(0xFF14529E);
  static const Color routeSoft = Color(0xFFE6F0FD);

  static const Color infoTileBg = Color(0xFFFAFAFD);
  static const Color dark = Color(0xFF17142B);
  static const Color darkMuted = Color(0xFFC9C5E0);
  static const Color scrim = Color.fromRGBO(15, 12, 36, 0.55);
}

/// Scales child down to 0.97 on press (150 ms), respecting reduce-motion.
class SafetyPressableScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const SafetyPressableScale({
    super.key,
    required this.child,
    this.onTap,
  });

  @override
  State<SafetyPressableScale> createState() => _SafetyPressableScaleState();
}

class _SafetyPressableScaleState extends State<SafetyPressableScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null || reduceMotion
          ? null
          : (_) => setState(() => _pressed = true),
      onTapUp: widget.onTap == null || reduceMotion
          ? null
          : (_) => setState(() => _pressed = false),
      onTapCancel: widget.onTap == null || reduceMotion
          ? null
          : () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Fade + slide-up entrance animation, respecting MediaQuery.disableAnimations.
class SafetyStaggerReveal extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double offsetY;
  final Duration duration;

  const SafetyStaggerReveal({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 16,
    this.duration = const Duration(milliseconds: 550),
  });

  @override
  State<SafetyStaggerReveal> createState() => _SafetyStaggerRevealState();
}

class _SafetyStaggerRevealState extends State<SafetyStaggerReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: widget.duration,
  );
  late final Animation<double> _curved = CurvedAnimation(
    parent: _ctrl,
    curve: const Cubic(0.2, 0.8, 0.2, 1),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context) || widget.delayMs == 0) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _ctrl.value = 1;
      } else {
        _ctrl.forward();
      }
    } else {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    return AnimatedBuilder(
      animation: _curved,
      builder: (context, child) {
        return Opacity(
          opacity: _curved.value,
          child: Transform.translate(
            offset: Offset(0, widget.offsetY * (1 - _curved.value)),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Soft pulsing ring behind the Alerts icon (scale 0.8 -> 1.9, opacity 0.55 -> 0, 2.2s loop).
class SafetyPulsingIcon extends StatefulWidget {
  final Widget child;
  final Color ringColor;

  const SafetyPulsingIcon({
    super.key,
    required this.child,
    this.ringColor = Colors.white,
  });

  @override
  State<SafetyPulsingIcon> createState() => _SafetyPulsingIconState();
}

class _SafetyPulsingIconState extends State<SafetyPulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ctrl.stop();
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        if (!reduceMotion)
          AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) {
              final t = Curves.easeOut.transform(_ctrl.value);
              final scale = 0.8 + (1.9 - 0.8) * t;
              final opacity = (0.55 * (1 - t)).clamp(0.0, 0.55);
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.ringColor.withValues(alpha: opacity),
                      width: 2,
                    ),
                  ),
                ),
              );
            },
          ),
        widget.child,
      ],
    );
  }
}

/// A4 restyled Alert Detail bottom sheet showing ONLY existing alert fields & actions.
class SafetyA4AlertSheet extends StatelessWidget {
  final SafetyAlert alert;
  final VoidCallback onClose;
  final Future<void> Function()? onMarkAsRead;
  final VoidCallback? onViewAllLogs;

  const SafetyA4AlertSheet({
    super.key,
    required this.alert,
    required this.onClose,
    this.onMarkAsRead,
    this.onViewAllLogs,
  });

  @override
  Widget build(BuildContext context) {
    final isZone = alert.isZone;
    final alertColor = isZone ? SafetyA4Colors.danger : SafetyA4Colors.routeDark;
    final hasMarkAsRead = !alert.isRead && alert.id != null && onMarkAsRead != null;

    return Container(
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 18.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.dragHandle,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),

              // Header
              SafetyStaggerReveal(
                delayMs: 0,
                offsetY: 12,
                duration: const Duration(milliseconds: 350),
                child: Row(
                  children: [
                    Container(
                      width: 42.w.clamp(38.0, 46.0),
                      height: 42.w.clamp(38.0, 46.0),
                      decoration: BoxDecoration(
                        color: alertColor,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        isZone
                            ? Icons.warning_amber_rounded
                            : Icons.alt_route_rounded,
                        color: Colors.white,
                        size: 20.sp.clamp(18.0, 22.0),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            alert.type,
                            style: TextStyle(
                              fontSize: 15.5.sp.clamp(14.5, 17.5),
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          if (alert.time.isNotEmpty) ...[
                            SizedBox(height: 2.h),
                            Text(
                              alert.time,
                              style: TextStyle(
                                fontSize: 11.sp.clamp(10.5, 12.0),
                                fontFamily: FontFamily.interRegular,
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Semantics(
                      label: context.l10n.common_close,
                      button: true,
                      excludeSemantics: true,
                      child: Material(
                        color: SafetyA4Colors.background,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onClose,
                          customBorder: const CircleBorder(),
                          child: SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(
                              Icons.close_rounded,
                              size: 18.sp.clamp(17.0, 20.0),
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 12.h),

              // Message card (#FDF4F4, 1.5px #F2CDD0, radius 14)
              SafetyStaggerReveal(
                delayMs: 80,
                offsetY: 12,
                duration: const Duration(milliseconds: 350),
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.messageCardBg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: SafetyA4Colors.messageCardBorder,
                      width: 1.5,
                    ),
                  ),
                  child: Text(
                    alert.desc,
                    style: TextStyle(
                      fontSize: 12.sp.clamp(11.5, 13.0),
                      height: 1.4,
                      fontFamily: FontFamily.interMedium,
                      color: SafetyA4Colors.textBody,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 10.h),

              // Info tiles (#FAFAFD, 1.5px border, radius 12)
              SafetyStaggerReveal(
                delayMs: 160,
                offsetY: 12,
                duration: const Duration(milliseconds: 350),
                child: Column(
                  children: [
                    if (alert.time.isNotEmpty) ...[
                      _infoTile(
                          label: context.l10n.safety_timeLabel,
                          value: alert.time),
                      SizedBox(height: 8.h),
                    ],
                    _infoTile(
                        label: context.l10n.safety_coordinatesLabel,
                        value: alert.location),
                  ],
                ),
              ),
              SizedBox(height: 14.h),

              // Bottom action button (full width)
              SafetyStaggerReveal(
                delayMs: 240,
                offsetY: 12,
                duration: const Duration(milliseconds: 350),
                child: SizedBox(
                  width: double.infinity,
                  height: 48.h.clamp(44.0, 52.0),
                  child: hasMarkAsRead
                      ? ElevatedButton(
                          onPressed: onMarkAsRead,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: alertColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Text(
                            context.l10n.safety_markAsRead,
                            style: TextStyle(
                              fontSize: 13.5.sp.clamp(12.5, 14.5),
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      : OutlinedButton(
                          onPressed: onClose,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SafetyA4Colors.textPrimary,
                            side: const BorderSide(
                              color: SafetyA4Colors.border,
                              width: 1.5,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r),
                            ),
                          ),
                          child: Text(
                            context.l10n.common_close,
                            style: TextStyle(
                              fontSize: 13.5.sp.clamp(12.5, 14.5),
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile({required String label, required String value}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: SafetyA4Colors.infoTileBg,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: SafetyA4Colors.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.sp.clamp(11.5, 13.5),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared shimmer skeleton for Step 1 target (member/group) selection lists.
class SafeTargetListSkeleton extends StatelessWidget {
  final int itemCount;

  const SafeTargetListSkeleton({super.key, this.itemCount = 5});

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      enabled: true,
      child: Container(
        decoration: BoxDecoration(
          color: SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: Column(
          children: List.generate(itemCount, (i) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        radius: 17,
                        backgroundColor: SafetyA4Colors.primarySoft,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Team Member Name',
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 13.5.sp.clamp(12.5, 15.0),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 3.h),
                            Text(
                              '+91 98765 43210',
                              style: TextStyle(
                                fontFamily: FontFamily.interRegular,
                                fontSize: 11.5.sp.clamp(10.5, 12.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Container(
                        width: 22.w,
                        height: 22.w,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: SafetyA4Colors.border,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < itemCount - 1)
                  Divider(
                    height: 1,
                    indent: 64.w,
                    color: SafetyA4Colors.divider,
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

/// Formats a currency code (e.g. 'INR') into its display prefix (e.g. '₹').
String formatSafeCurrencyPrefix(String currency) {
  switch (currency.toUpperCase()) {
    case 'INR':
      return '₹';
    case 'USD':
      return '\$';
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    default:
      return '$currency ';
  }
}

/// Formats a notification timer interval in minutes for display.
String formatNotificationTimer(int minutes) {
  if (minutes <= 0) return '5 min';
  if (minutes >= 60 && minutes % 60 == 0) {
    final hrs = minutes ~/ 60;
    return '$hrs hr';
  }
  return '$minutes min';
}

/// Selectable preset interval card for Step 4 Notification Timer in Safe Zone & Safe Route.
class SafeNotificationTimerCard extends StatelessWidget {
  final List<int> options;
  final int selectedMinutes;
  final ValueChanged<int> onSelect;

  const SafeNotificationTimerCard({
    super.key,
    required this.options,
    required this.selectedMinutes,
    required this.onSelect,
  });

  List<int> get _validOptions {
    final filtered = options.where((m) => m > 0).toList();
    return filtered.isEmpty ? const [5, 10, 15, 30, 60, 1440] : filtered;
  }

  void _openTimerSheet(BuildContext context) {
    final validOptions = _validOptions;
    final activeValue = validOptions.contains(selectedMinutes)
        ? selectedMinutes
        : validOptions.first;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: SafetyA4Colors.surface,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Row(
                  children: [
                    Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: SafetyA4Colors.primarySoft,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: const Icon(
                        Icons.timer_outlined,
                        color: SafetyA4Colors.primary,
                        size: 18,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notification Timer',
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 15.sp.clamp(14.0, 17.0),
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          Text(
                            'Select alert repeat interval',
                            style: TextStyle(
                              fontFamily: FontFamily.interRegular,
                              fontSize: 11.5.sp.clamp(11.0, 12.5),
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                ...validOptions.map((mins) {
                  final isSelected = mins == activeValue;
                  return Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: InkWell(
                      onTap: () {
                        onSelect(mins);
                        Navigator.of(sheetCtx).pop();
                      },
                      borderRadius: BorderRadius.circular(14.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? SafetyA4Colors.primarySoft
                              : SafetyA4Colors.background,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(
                            color: isSelected
                                ? SafetyA4Colors.primary
                                : SafetyA4Colors.border,
                            width: isSelected ? 1.4 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                formatNotificationTimer(mins),
                                style: TextStyle(
                                  fontFamily: isSelected
                                      ? FontFamily.interBold
                                      : FontFamily.interMedium,
                                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? SafetyA4Colors.primary
                                      : SafetyA4Colors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              width: 22.w,
                              height: 22.w,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? SafetyA4Colors.primary
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? SafetyA4Colors.primary
                                      : SafetyA4Colors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final validOptions = _validOptions;
    final activeValue = validOptions.contains(selectedMinutes)
        ? selectedMinutes
        : validOptions.first;
    final formatted = formatNotificationTimer(activeValue);
    return InkWell(
      onTap: () => _openTimerSheet(context),
      borderRadius: BorderRadius.circular(18.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 36.w,
              height: 36.w,
              decoration: BoxDecoration(
                color: SafetyA4Colors.primarySoft,
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: const Icon(
                Icons.timer_outlined,
                color: SafetyA4Colors.primary,
                size: 19,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notification Timer',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp.clamp(12.5, 15.0),
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    'Repeat every $formatted',
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 11.5.sp.clamp(11.0, 12.5),
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
              decoration: BoxDecoration(
                color: SafetyA4Colors.primarySoft,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: SafetyA4Colors.primary.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    formatted,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 12.5.sp.clamp(11.5, 13.5),
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                  SizedBox(width: 4.w),
                  const Icon(
                    Icons.unfold_more_rounded,
                    size: 16,
                    color: SafetyA4Colors.primary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
