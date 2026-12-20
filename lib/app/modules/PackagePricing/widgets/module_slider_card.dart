import 'dart:math' as math;

import 'package:fgtracker/app/Model/package_pricing_model.dart';
import 'package:fgtracker/gen/assets.gen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Colors and fallback icon for each module.
class ModuleSliderTheme {
  final Color main;
  final Color dark;
  final IconData icon;
  final AssetGenImage? assetImage;

  const ModuleSliderTheme({
    required this.main,
    required this.dark,
    required this.icon,
    this.assetImage,
  });

  static final ModuleSliderTheme _fallback = ModuleSliderTheme(
    main: const Color(0xFF4F2BFF),
    dark: const Color(0xFF2E1A9E),
    icon: Icons.workspace_premium_outlined,
    assetImage: Assets.icons.appIcon,
  );

  static final Map<String, ModuleSliderTheme> _byModule = {
    PackageModuleKey.bannerAds: ModuleSliderTheme(
      main: const Color(0xFF4F2BFF),
      dark: const Color(0xFF2E1A9E),
      icon: Icons.campaign_outlined,
      assetImage: Assets.icons.alart,
    ),
    PackageModuleKey.walkieTalkie: ModuleSliderTheme(
      main: const Color(0xFF1D6FE0),
      dark: const Color(0xFF14529E),
      icon: Icons.radio_outlined,
      assetImage: Assets.walkieTalkie.walkieDevice,
    ),
    PackageModuleKey.attendance: ModuleSliderTheme(
      main: const Color(0xFF12805C),
      dark: const Color(0xFF0B5A40),
      icon: Icons.how_to_reg_outlined,
      assetImage: Assets.images.userAvatar,
    ),
    PackageModuleKey.safeZoneRoute: ModuleSliderTheme(
      main: const Color(0xFFC2410C),
      dark: const Color(0xFF8A2D08),
      icon: Icons.shield_outlined,
      assetImage: Assets.icons.safeZone,
    ),
  };

  static ModuleSliderTheme of(String moduleKey) =>
      _byModule[moduleKey] ?? _fallback;
}

/// Tall animated slider card for the Packages & Pricing screen.
class ModuleSliderCard extends StatefulWidget {
  final PackageItem item;
  final bool isActive;
  final double height;
  final VoidCallback onTap;
  final String? statusLabel;
  final Color? statusColor;

  const ModuleSliderCard({
    super.key,
    required this.item,
    required this.isActive,
    required this.height,
    required this.onTap,
    this.statusLabel,
    this.statusColor,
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

    if (MediaQuery.disableAnimationsOf(context)) {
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

  Widget _buildRingInnerArtwork(ModuleSliderTheme theme, double ringSize) {
    final artworkSize = (ringSize * 0.52).clamp(84.0, 112.0).toDouble();
    final moduleKey = widget.item.moduleKey;

    // These four modules use custom-drawn, theme-matched illustrations.
    if (_ModuleArtworkPainter.supports(moduleKey)) {
      return SizedBox(
        width: artworkSize,
        height: artworkSize,
        child: CustomPaint(
          painter: _ModuleArtworkPainter(
            theme: theme,
            moduleKey: moduleKey,
          ),
        ),
      );
    }

    // Keep the original asset/icon fallback for any future module.
    return SizedBox(
      width: artworkSize,
      height: artworkSize,
      child: Center(
        child: theme.assetImage?.image(
          width: artworkSize * 0.70,
          height: artworkSize * 0.70,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            theme.icon,
            size: artworkSize * 0.55,
            color: Colors.white,
          ),
        ) ??
            Icon(
              theme.icon,
              size: artworkSize * 0.55,
              color: Colors.white,
            ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ModuleSliderTheme.of(widget.item.moduleKey);

    const animDuration = Duration(milliseconds: 500);
    const animCurve = Cubic(0.2, 0.8, 0.2, 1);
    const double ringSize = 210;

    return AnimatedContainer(
      duration: animDuration,
      curve: animCurve,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.main.withValues(alpha: 0.88),
            theme.dark,
          ],
        ),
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
              // Solid theme-colored circle behind the illustration.
              Positioned(
                top: -36,
                right: -36,
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    color: theme.main,
                    shape: BoxShape.circle,
                  ),
                ),
              ),

              // Rotating dashed ring; illustration stays upright.
              Positioned(
                top: -42,
                right: -42,
                child: SizedBox(
                  width: ringSize,
                  height: ringSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      RotationTransition(
                        turns: _ringCtrl,
                        child: CustomPaint(
                          size: const Size(ringSize, ringSize),
                          painter: _DashedRingPainter(
                            color: Colors.white.withValues(alpha: 0.18),
                            strokeWidth: 22,
                          ),
                        ),
                      ),
                      _buildRingInnerArtwork(theme, ringSize),
                    ],
                  ),
                ),
              ),

              // Darker bottom for readable text.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        theme.dark.withValues(alpha: 0.25),
                        theme.dark.withValues(alpha: 0.90),
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),

              Padding(
                padding: EdgeInsets.all(
                  18.r.clamp(16.0, 22.0).toDouble(),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.statusLabel != null &&
                        widget.statusLabel!.isNotEmpty)
                      _ModuleStatusBadge(
                        label: widget.statusLabel!,
                        accentColor: widget.statusColor ?? Colors.white,
                        cardDarkColor: theme.dark,
                      ),
                    const Spacer(),
                    Text(
                      widget.item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19.sp.clamp(17.5, 22.0).toDouble(),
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
                          fontSize: 12.5.sp.clamp(11.5, 14.0).toDouble(),
                          height: 1.4,
                          fontFamily: FontFamily.interRegular,
                          color: Colors.white.withValues(alpha: 0.90),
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

class _ModuleStatusBadge extends StatelessWidget {
  final String label;
  final Color accentColor;
  final Color cardDarkColor;

  const _ModuleStatusBadge({
    required this.label,
    required this.accentColor,
    required this.cardDarkColor,
  });

  IconData _resolveIcon() {
    final lower = label.toLowerCase();
    if (lower.contains('expired')) return Icons.history_toggle_off_rounded;
    if (lower.contains('expiring')) return Icons.schedule_rounded;
    if (lower.contains('trial')) {
      return lower.contains('free trial')
          ? Icons.auto_awesome_rounded
          : Icons.bolt_rounded;
    }
    if (lower.contains('active')) return Icons.verified_rounded;
    return Icons.workspace_premium_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final surface = Color.lerp(
      cardDarkColor,
      const Color(0xFF0B0F19),
      0.58,
    )!
        .withValues(alpha: 0.72);
    final brightAccent = Color.lerp(accentColor, Colors.white, 0.38)!;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: 152.w.clamp(136.0, 170.0)),
      child: Container(
        padding: EdgeInsets.fromLTRB(5.w, 4.h, 10.w, 4.h),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: brightAccent.withValues(alpha: 0.55),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.26),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _resolveIcon(),
                size: 12.5,
                color: brightAccent,
              ),
            ),
            SizedBox(width: 6.w),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.sp.clamp(10.0, 12.5).toDouble(),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.15,
                  color: Colors.white,
                ),
              ),
            ),
          ],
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

    for (var i = 0; i < dashCount; i++) {
      canvas.drawArc(
        rect,
        i * sweep,
        dashSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) =>
      oldDelegate.color != color ||
          oldDelegate.strokeWidth != strokeWidth;
}

/// Custom vector artwork: carousel banner, PTT voice, ID card, and safe-zone pin.
class _ModuleArtworkPainter extends CustomPainter {
  final ModuleSliderTheme theme;
  final String moduleKey;

  const _ModuleArtworkPainter({
    required this.theme,
    required this.moduleKey,
  });

  static bool supports(String key) =>
      key == PackageModuleKey.bannerAds ||
          key == PackageModuleKey.walkieTalkie ||
          key == PackageModuleKey.attendance ||
          key == PackageModuleKey.safeZoneRoute;

  Color get _light => Color.lerp(theme.main, Colors.white, 0.82)!;
  Color get _soft => Color.lerp(theme.main, Colors.white, 0.42)!;

  static RRect _rounded(
      double x,
      double y,
      double width,
      double height,
      double radius,
      ) {
    return RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, width, height),
      Radius.circular(radius),
    );
  }

  Paint _gradient(Rect bounds, Color start, Color end) {
    return Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end],
      ).createShader(bounds);
  }

  Paint _stroke(Color color, double width) {
    return Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
  }

  void _sparkle(Canvas canvas, Offset center, double radius) {
    final paint = _stroke(
      Colors.white.withValues(alpha: 0.90),
      2,
    );

    canvas.drawLine(
      Offset(center.dx - radius, center.dy),
      Offset(center.dx + radius, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - radius),
      Offset(center.dx, center.dy + radius),
      paint,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // All illustrations use the same 120 x 120 design area.
    canvas.save();
    canvas.scale(size.width / 120, size.height / 120);

    if (moduleKey == PackageModuleKey.bannerAds) {
      _paintBannerAds(canvas);
    } else if (moduleKey == PackageModuleKey.walkieTalkie) {
      _paintWalkieTalkie(canvas);
    } else if (moduleKey == PackageModuleKey.attendance) {
      _paintAttendance(canvas);
    } else if (moduleKey == PackageModuleKey.safeZoneRoute) {
      _paintSafeZone(canvas);
    }

    canvas.restore();
  }

  void _paintBannerAds(Canvas canvas) {
    _sparkle(canvas, const Offset(17, 22), 3.5);

    canvas.save();
    canvas.translate(60, 60);
    canvas.rotate(-0.07);
    canvas.translate(-60, -60);

    // Peeking background slide to convey a multi-slide carousel.
    final backSlide = _rounded(14, 30, 68, 56, 11);
    canvas.drawRRect(
      backSlide,
      Paint()..color = Colors.white.withValues(alpha: 0.24),
    );
    canvas.drawRRect(
      backSlide,
      _stroke(Colors.white.withValues(alpha: 0.38), 1.2),
    );

    // Main foreground banner card.
    final card = _rounded(22, 22, 76, 68, 12);
    canvas.drawShadow(
      Path()..addRRect(card),
      theme.dark.withValues(alpha: 0.42),
      9,
      false,
    );
    canvas.drawRRect(
      card,
      _gradient(
        const Rect.fromLTWH(22, 22, 76, 68),
        Colors.white,
        _light,
      ),
    );

    // Featured banner graphic inside the card.
    final heroRect = _rounded(28, 28, 64, 32, 8);
    canvas.drawRRect(
      heroRect,
      _gradient(
        const Rect.fromLTWH(28, 28, 64, 32),
        theme.main,
        theme.dark,
      ),
    );

    canvas.drawCircle(
      const Offset(41, 38),
      4.2,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );

    final hills = Path()
      ..moveTo(30, 58)
      ..lineTo(47, 43)
      ..lineTo(59, 52)
      ..lineTo(73, 39)
      ..lineTo(90, 58)
      ..close();
    canvas.drawPath(
      hills,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );

    // Spotlight pill.
    canvas.drawRRect(
      _rounded(73, 32, 14, 6.5, 3.2),
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );

    // Card copy lines.
    canvas.drawRRect(
      _rounded(29, 66, 36, 4.5, 2.2),
      Paint()..color = theme.dark.withValues(alpha: 0.72),
    );
    canvas.drawRRect(
      _rounded(29, 74, 24, 3.5, 1.8),
      Paint()..color = _soft,
    );

    // Carousel slide indicator dots.
    canvas.drawRRect(
      _rounded(29, 81, 12, 3.8, 1.9),
      Paint()..color = theme.main,
    );
    canvas.drawCircle(
      const Offset(45.5, 82.9),
      2,
      Paint()..color = _soft,
    );
    canvas.drawCircle(
      const Offset(52.5, 82.9),
      2,
      Paint()..color = _soft,
    );

    canvas.restore();

    // Floating featured-ad star badge.
    canvas.drawCircle(
      const Offset(91, 86),
      16,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(91, 86),
      13,
      Paint()..color = theme.main,
    );

    final star = Path()
      ..moveTo(91, 77.5)
      ..quadraticBezierTo(92.4, 84.6, 99.5, 86)
      ..quadraticBezierTo(92.4, 87.4, 91, 94.5)
      ..quadraticBezierTo(89.6, 87.4, 82.5, 86)
      ..quadraticBezierTo(89.6, 84.6, 91, 77.5)
      ..close();
    canvas.drawPath(star, Paint()..color = Colors.white);
  }

  void _paintWalkieTalkie(Canvas canvas) {
    _sparkle(canvas, const Offset(18, 26), 3.5);

    // Live broadcast signal arcs.
    canvas.drawArc(
      const Rect.fromLTWH(64, 10, 26, 26),
      -math.pi / 2.2,
      math.pi / 2.2,
      false,
      _stroke(Colors.white.withValues(alpha: 0.88), 2.6),
    );
    canvas.drawArc(
      const Rect.fromLTWH(64, 2, 42, 42),
      -math.pi / 2.2,
      math.pi / 2.2,
      false,
      _stroke(Colors.white.withValues(alpha: 0.46), 2.4),
    );

    canvas.save();
    canvas.translate(56, 62);
    canvas.rotate(-0.06);
    canvas.translate(-56, -62);

    // Sleek antenna.
    canvas.drawRRect(
      _rounded(38, 12, 8, 24, 4),
      _gradient(
        const Rect.fromLTWH(38, 12, 8, 24),
        theme.main,
        theme.dark,
      ),
    );
    canvas.drawCircle(
      const Offset(42, 15.5),
      2,
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );

    // Side PTT tactile button.
    canvas.drawRRect(
      _rounded(24, 48, 8, 22, 4),
      Paint()..color = theme.dark,
    );

    // Crisp white communicator body matching Attendance & Safe Zone cards.
    final body = _rounded(30, 30, 52, 74, 14);
    canvas.drawShadow(
      Path()..addRRect(body),
      theme.dark.withValues(alpha: 0.42),
      9,
      false,
    );
    canvas.drawRRect(
      body,
      _gradient(
        const Rect.fromLTWH(30, 30, 52, 74),
        Colors.white,
        _light,
      ),
    );
    canvas.drawRRect(
      body,
      _stroke(Colors.white.withValues(alpha: 0.72), 1.4),
    );

    // Voice waveform display.
    canvas.drawRRect(
      _rounded(37, 38, 38, 24, 7),
      _gradient(
        const Rect.fromLTWH(37, 38, 38, 24),
        theme.main,
        theme.dark,
      ),
    );

    const barHeights = [7.0, 13.0, 16.0, 11.0, 6.0];
    for (var i = 0; i < barHeights.length; i++) {
      final h = barHeights[i];
      canvas.drawRRect(
        _rounded(
          44.0 + i * 5.5,
          50.0 - h / 2,
          3.2,
          h,
          1.6,
        ),
        Paint()..color = Colors.white,
      );
    }

    // Push-to-talk circular speaker ring.
    canvas.drawCircle(
      const Offset(56, 82),
      12,
      Paint()..color = _soft.withValues(alpha: 0.45),
    );
    canvas.drawCircle(
      const Offset(56, 82),
      8.5,
      _gradient(
        Rect.fromCircle(center: const Offset(56, 82), radius: 8.5),
        theme.main,
        theme.dark,
      ),
    );
    canvas.drawCircle(
      const Offset(56, 82),
      2.6,
      Paint()..color = Colors.white,
    );

    canvas.restore();

    // Floating live-voice microphone badge.
    canvas.drawCircle(
      const Offset(88, 88),
      16,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(88, 88),
      13,
      Paint()..color = theme.main,
    );

    canvas.drawRRect(
      _rounded(85, 79.5, 6, 9.5, 3),
      Paint()..color = Colors.white,
    );
    canvas.drawArc(
      const Rect.fromLTWH(82.5, 81.5, 11, 10.5),
      0,
      math.pi,
      false,
      _stroke(Colors.white, 1.8),
    );
    canvas.drawLine(
      const Offset(88, 92),
      const Offset(88, 95.5),
      _stroke(Colors.white, 1.8),
    );
    canvas.drawLine(
      const Offset(85, 95.5),
      const Offset(91, 95.5),
      _stroke(Colors.white, 1.8),
    );
  }

  void _paintAttendance(Canvas canvas) {
    // Slight tilt makes the ID card feel like an illustration.
    canvas.save();
    canvas.translate(60, 60);
    canvas.rotate(-0.09);
    canvas.translate(-60, -60);

    final card = _rounded(18, 25, 84, 73, 13);

    canvas.drawShadow(
      Path()..addRRect(card),
      theme.dark.withValues(alpha: 0.40),
      9,
      false,
    );
    canvas.drawRRect(
      card,
      _gradient(
        const Rect.fromLTWH(18, 25, 84, 73),
        Colors.white,
        _light,
      ),
    );

    // Colored header.
    canvas.drawRRect(
      _rounded(19, 26, 82, 20, 10),
      _gradient(
        const Rect.fromLTWH(19, 26, 82, 20),
        theme.main,
        theme.dark,
      ),
    );
    canvas.drawRRect(
      _rounded(29, 33, 31, 3, 2),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      _rounded(29, 39, 19, 2, 1),
      Paint()..color = Colors.white.withValues(alpha: 0.70),
    );

    // Avatar.
    canvas.drawCircle(
      const Offset(42, 69),
      15,
      Paint()..color = _soft,
    );
    canvas.drawCircle(
      const Offset(42, 64),
      4.5,
      Paint()..color = Colors.white,
    );

    final shoulders = Path()
      ..moveTo(32, 78)
      ..quadraticBezierTo(42, 68, 52, 78);

    canvas.drawPath(
      shoulders,
      _stroke(Colors.white, 3),
    );

    // ID details.
    final detailsPaint = Paint()
      ..color = theme.dark.withValues(alpha: 0.75);

    for (final line in [
      const Rect.fromLTWH(62, 57, 27, 4),
      const Rect.fromLTWH(62, 67, 22, 3),
      const Rect.fromLTWH(62, 75, 17, 3),
    ]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          line,
          const Radius.circular(2),
        ),
        detailsPaint,
      );
    }

    // Floating verified badge.
    canvas.drawCircle(
      const Offset(91, 89),
      16,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(91, 89),
      13,
      Paint()..color = theme.main,
    );

    final check = Path()
      ..moveTo(84, 89)
      ..lineTo(89, 94)
      ..lineTo(98, 84);

    canvas.drawPath(
      check,
      _stroke(Colors.white, 3.5),
    );

    canvas.restore();
    _sparkle(canvas, const Offset(107, 25), 3);
  }

  void _paintSafeZone(Canvas canvas) {
    _sparkle(canvas, const Offset(19, 25), 3.5);

    // Geofence perimeter rings at the base.
    canvas.drawOval(
      const Rect.fromLTWH(20, 74, 72, 26),
      _stroke(Colors.white.withValues(alpha: 0.26), 2),
    );
    canvas.drawOval(
      const Rect.fromLTWH(31, 79, 50, 16),
      _stroke(Colors.white.withValues(alpha: 0.48), 2),
    );

    canvas.save();
    canvas.translate(56, 54);
    canvas.rotate(-0.05);
    canvas.translate(-56, -54);

    // Crisp white outer shield matching the unified card/badge style.
    final outerShield = Path()
      ..moveTo(56, 15)
      ..quadraticBezierTo(73, 25, 89, 25)
      ..lineTo(89, 51)
      ..quadraticBezierTo(89, 77, 56, 92)
      ..quadraticBezierTo(23, 77, 23, 51)
      ..lineTo(23, 25)
      ..quadraticBezierTo(39, 25, 56, 15)
      ..close();

    canvas.drawShadow(
      outerShield,
      theme.dark.withValues(alpha: 0.44),
      10,
      false,
    );
    canvas.drawPath(
      outerShield,
      _gradient(
        const Rect.fromLTWH(23, 15, 66, 77),
        Colors.white,
        _light,
      ),
    );
    canvas.drawPath(
      outerShield,
      _stroke(Colors.white.withValues(alpha: 0.72), 1.5),
    );

    // Inner theme-colored shield.
    final innerShield = Path()
      ..moveTo(56, 24)
      ..quadraticBezierTo(69, 32, 81, 32)
      ..lineTo(81, 51)
      ..quadraticBezierTo(81, 71, 56, 83)
      ..quadraticBezierTo(31, 71, 31, 51)
      ..lineTo(31, 32)
      ..quadraticBezierTo(43, 32, 56, 24)
      ..close();

    canvas.drawPath(
      innerShield,
      _gradient(
        const Rect.fromLTWH(31, 24, 50, 59),
        theme.main,
        theme.dark,
      ),
    );

    // Safe route path inside the shield.
    final route = Path()
      ..moveTo(42, 63)
      ..cubicTo(42, 51, 54, 56, 56, 48)
      ..cubicTo(58, 40, 68, 43, 68, 36);

    canvas.drawPath(
      route,
      _stroke(Colors.white.withValues(alpha: 0.94), 3),
    );
    canvas.drawCircle(
      const Offset(42, 63),
      3.5,
      Paint()..color = _light,
    );
    canvas.drawCircle(
      const Offset(68, 36),
      4,
      Paint()..color = Colors.white,
    );

    canvas.restore();

    // Floating location-pin badge.
    canvas.drawCircle(
      const Offset(89, 86),
      16,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(89, 86),
      13,
      Paint()..color = theme.main,
    );

    final pin = Path()
      ..moveTo(89, 77.5)
      ..cubicTo(84.8, 77.5, 82, 80.5, 82, 84.3)
      ..cubicTo(82, 88.8, 87.2, 93.4, 89, 95.4)
      ..cubicTo(90.8, 93.4, 96, 88.8, 96, 84.3)
      ..cubicTo(96, 80.5, 93.2, 77.5, 89, 77.5)
      ..close();
    canvas.drawPath(pin, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(89, 84.2),
      2.3,
      Paint()..color = theme.main,
    );
  }

  @override
  bool shouldRepaint(covariant _ModuleArtworkPainter oldDelegate) =>
      oldDelegate.moduleKey != moduleKey ||
          oldDelegate.theme.main != theme.main ||
          oldDelegate.theme.dark != theme.dark;
}
