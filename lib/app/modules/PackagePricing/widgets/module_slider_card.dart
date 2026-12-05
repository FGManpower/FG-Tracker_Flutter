import 'dart:math' as math;

import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// UI-only visual theme (main + dark colour & outlined icon) per module key.
class ModuleSliderTheme {
  final Color main;
  final Color dark;
  final IconData icon;

  const ModuleSliderTheme({
    required this.main,
    required this.dark,
    required this.icon,
  });

  static const ModuleSliderTheme _fallback = ModuleSliderTheme(
    main: Color(0xFF4F2BFF),
    dark: Color(0xFF2E1A9E),
    icon: Icons.workspace_premium_outlined,
  );

  static const Map<String, ModuleSliderTheme> _byModule = {
    PackageModuleKey.bannerAds: ModuleSliderTheme(
      main: Color(0xFF4F2BFF),
      dark: Color(0xFF2E1A9E),
      icon: Icons.campaign_outlined,
    ),
    PackageModuleKey.walkieTalkie: ModuleSliderTheme(
      main: Color(0xFF1D6FE0),
      dark: Color(0xFF14529E),
      icon: Icons.radio_outlined,
    ),
    PackageModuleKey.attendance: ModuleSliderTheme(
      main: Color(0xFF12805C),
      dark: Color(0xFF0B5A40),
      icon: Icons.how_to_reg_outlined,
    ),
    PackageModuleKey.safeZoneRoute: ModuleSliderTheme(
      main: Color(0xFFC2410C),
      dark: Color(0xFF8A2D08),
      icon: Icons.shield_outlined,
    ),
  };

  static ModuleSliderTheme of(String moduleKey) =>
      _byModule[moduleKey] ?? _fallback;
}

/// Tall animated slider card for one module on the Packages & Pricing screen.
class ModuleSliderCard extends StatefulWidget {
  final PackageItem item;
  final bool isActive;
  final double height;
  final VoidCallback onTap;

  const ModuleSliderCard({
    super.key,
    required this.item,
    required this.isActive,
    required this.height,
    required this.onTap,
  });

  @override
  State<ModuleSliderCard> createState() => _ModuleSliderCardState();
}

class _ModuleSliderCardState extends State<ModuleSliderCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringCtrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _ringCtrl.stop();
    } else if (!_ringCtrl.isAnimating) {
      _ringCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ModuleSliderTheme.of(widget.item.moduleKey);
    const animDuration = Duration(milliseconds: 500);
    const animCurve = Cubic(0.2, 0.8, 0.2, 1);

    return AnimatedContainer(
      duration: animDuration,
      curve: animCurve,
      height: widget.height,
      decoration: BoxDecoration(
        color: theme.dark,
        borderRadius: BorderRadius.circular(28),
        boxShadow: widget.isActive
            ? [
                BoxShadow(
                  color: theme.dark.withValues(alpha: 0.34),
                  blurRadius: 24,
                  spreadRadius: -4,
                  offset: const Offset(0, 12),
                ),
                const BoxShadow(
                  color: Color.fromRGBO(23, 20, 43, 0.14),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ]
            : const [
                BoxShadow(
                  color: Color.fromRGBO(23, 20, 43, 0.08),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(28),
          child: Stack(
                children: [
                  // Solid circle 150px of module main colour at top-right (-30, -30)
                  Positioned(
                    top: -30,
                    right: -30,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        color: theme.main,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  // Slowly rotating 240px dashed ring (-70, -70)
                  Positioned(
                    top: -70,
                    right: -70,
                    child: RotationTransition(
                      turns: _ringCtrl,
                      child: CustomPaint(
                        size: const Size(240, 240),
                        painter: _DashedRingPainter(
                          color: Colors.white.withValues(alpha: 0.12),
                          strokeWidth: 28,
                        ),
                      ),
                    ),
                  ),
                  // Bottom-left aligned module content
                  Padding(
                    padding: EdgeInsets.all(18.r.clamp(16.0, 22.0)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 48.r.clamp(44.0, 56.0),
                              height: 48.r.clamp(44.0, 56.0),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(16.r),
                              ),
                              alignment: Alignment.center,
                              child: Icon(
                                theme.icon,
                                size: 24.sp.clamp(22.0, 28.0),
                                color: Colors.white,
                              ),
                            ),
                            const Spacer(),
                            if (widget.item.badge != null &&
                                widget.item.badge!.isNotEmpty)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 10.w,
                                  vertical: 4.h,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Text(
                                  widget.item.badge!,
                                  style: TextStyle(
                                    fontSize: 10.5.sp.clamp(10.0, 12.0),
                                    fontFamily: FontFamily.interBold,
                                    fontWeight: FontWeight.w700,
                                    color: theme.dark,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(height: 14.h),
                        Text(
                          widget.item.title,
                          maxLines: 2,
                          style: TextStyle(
                            fontSize: 19.sp.clamp(17.5, 22.0),
                            height: 1.2,
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        if (widget.item.tagline != null &&
                            widget.item.tagline!.isNotEmpty) ...[
                          SizedBox(height: 6.h),
                          Text(
                            widget.item.tagline!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5.sp.clamp(11.5, 14.0),
                              height: 1.4,
                              fontFamily: FontFamily.interRegular,
                              color: Colors.white.withValues(alpha: 0.88),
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
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _DashedRingPainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Rect.fromLTWH(
      strokeWidth / 2,
      strokeWidth / 2,
      size.width - strokeWidth,
      size.height - strokeWidth,
    );

    const dashCount = 12;
    const sweep = (2 * math.pi) / dashCount;
    const dashSweep = sweep * 0.52;
    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(rect, i * sweep, dashSweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
