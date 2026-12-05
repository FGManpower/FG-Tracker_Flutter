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

/// Custom vector artwork: megaphone, walkie-talkie, ID card, and safe-zone pin.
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
    _sparkle(canvas, const Offset(20, 29), 4);

    // Megaphone handle.
    final handle = Path()
      ..moveTo(45, 64)
      ..lineTo(64, 70)
      ..lineTo(59, 95)
      ..quadraticBezierTo(58, 99, 54, 98)
      ..lineTo(46, 96)
      ..close();

    canvas.drawShadow(
      handle,
      theme.dark.withValues(alpha: 0.40),
      7,
      false,
    );
    canvas.drawPath(
      handle,
      _gradient(
        const Rect.fromLTWH(45, 64, 20, 35),
        _soft,
        theme.dark,
      ),
    );

    // Main megaphone horn.
    final horn = Path()
      ..moveTo(40, 47)
      ..lineTo(83, 31)
      ..quadraticBezierTo(89, 29, 89, 35)
      ..lineTo(89, 74)
      ..quadraticBezierTo(89, 80, 83, 78)
      ..lineTo(40, 67)
      ..close();

    canvas.drawShadow(
      horn,
      theme.dark.withValues(alpha: 0.40),
      8,
      false,
    );
    canvas.drawPath(
      horn,
      _gradient(
        const Rect.fromLTWH(40, 30, 56, 50),
        Colors.white,
        _light,
      ),
    );
    canvas.drawPath(
      horn,
      _stroke(
        Colors.white.withValues(alpha: 0.60),
        1.8,
      ),
    );

    // Highlight on the horn.
    final shine = Path()
      ..moveTo(47, 50)
      ..lineTo(79, 38)
      ..lineTo(79, 44)
      ..lineTo(47, 57)
      ..close();

    canvas.drawPath(
      shine,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );

    // Rear grip.
    canvas.drawRRect(
      _rounded(27, 45, 20, 26, 7),
      Paint()..color = theme.dark,
    );
    canvas.drawRRect(
      _rounded(30, 48, 17, 20, 5),
      Paint()..color = _light,
    );

    // Front opening.
    canvas.drawOval(
      const Rect.fromLTWH(83, 33, 13, 45),
      _gradient(
        const Rect.fromLTWH(83, 33, 13, 45),
        Colors.white,
        _soft,
      ),
    );

    // Sound waves.
    final soundPaint = _stroke(
      Colors.white.withValues(alpha: 0.88),
      2.8,
    );

    canvas.drawArc(
      const Rect.fromLTWH(87, 39, 22, 31),
      -math.pi / 3,
      2 * math.pi / 3,
      false,
      soundPaint,
    );
    canvas.drawArc(
      const Rect.fromLTWH(87, 30, 32, 50),
      -math.pi / 3,
      2 * math.pi / 3,
      false,
      soundPaint,
    );
  }

  void _paintWalkieTalkie(Canvas canvas) {
    // Radio signal.
    canvas.drawArc(
      const Rect.fromLTWH(59, 6, 35, 30),
      -math.pi / 2,
      math.pi / 2,
      false,
      _stroke(
        Colors.white.withValues(alpha: 0.82),
        2.4,
      ),
    );

    // Antenna.
    canvas.drawRRect(
      _rounded(48, 8, 9, 32, 4),
      Paint()..color = theme.dark,
    );
    canvas.drawRRect(
      _rounded(50, 9, 5, 28, 3),
      Paint()..color = _light,
    );

    // Top knob and side push-to-talk button.
    canvas.drawRRect(
      _rounded(72, 26, 12, 8, 3),
      Paint()..color = _light,
    );
    canvas.drawRRect(
      _rounded(28, 49, 10, 23, 4),
      Paint()..color = theme.dark,
    );

    // Device body.
    final body = _rounded(34, 31, 54, 76, 12);

    canvas.drawShadow(
      Path()..addRRect(body),
      theme.dark.withValues(alpha: 0.45),
      9,
      false,
    );
    canvas.drawRRect(
      body,
      Paint()..color = theme.dark,
    );
    canvas.drawRRect(
      _rounded(37, 34, 48, 70, 10),
      _gradient(
        const Rect.fromLTWH(37, 34, 48, 70),
        _soft,
        theme.main,
      ),
    );

    // Screen.
    canvas.drawRRect(
      _rounded(43, 44, 35, 21, 4),
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );

    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        _rounded(
          48 + i * 6.0,
          54 - i * 3.0,
          4,
          6 + i * 3.0,
          1,
        ),
        Paint()..color = theme.main,
      );
    }

    canvas.drawLine(
      const Offset(69, 53),
      const Offset(74, 53),
      _stroke(theme.dark, 2),
    );

    // Speaker grille.
    final grillePaint = _stroke(
      Colors.white.withValues(alpha: 0.88),
      2.7,
    );

    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(47, 76 + i * 7.0),
        Offset(75, 76 + i * 7.0),
        grillePaint,
      );
    }

    canvas.drawCircle(
      const Offset(61, 99),
      2.5,
      Paint()..color = Colors.white,
    );

    _sparkle(canvas, const Offset(103, 55), 3);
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
    // Route behind the location pin.
    final route = Path()
      ..moveTo(20, 92)
      ..quadraticBezierTo(30, 75, 41, 81)
      ..quadraticBezierTo(52, 87, 60, 73);

    canvas.drawPath(
      route,
      _stroke(
        Colors.white.withValues(alpha: 0.84),
        3.5,
      ),
    );
    canvas.drawCircle(
      const Offset(20, 92),
      4,
      Paint()..color = _light,
    );

    // Location pin.
    final pin = Path()
      ..moveTo(72, 16)
      ..cubicTo(55, 16, 43, 29, 43, 46)
      ..cubicTo(43, 66, 64, 91, 72, 103)
      ..cubicTo(80, 91, 101, 66, 101, 46)
      ..cubicTo(101, 29, 89, 16, 72, 16)
      ..close();

    canvas.drawShadow(
      pin,
      theme.dark.withValues(alpha: 0.45),
      10,
      false,
    );
    canvas.drawPath(
      pin,
      _gradient(
        const Rect.fromLTWH(43, 16, 58, 87),
        Colors.white,
        _light,
      ),
    );
    canvas.drawPath(
      pin,
      _stroke(
        Colors.white.withValues(alpha: 0.65),
        1.8,
      ),
    );

    // Shield inside the pin.
    final shield = Path()
      ..moveTo(72, 31)
      ..quadraticBezierTo(80, 36, 87, 36)
      ..lineTo(87, 47)
      ..quadraticBezierTo(87, 62, 72, 69)
      ..quadraticBezierTo(57, 62, 57, 47)
      ..lineTo(57, 36)
      ..quadraticBezierTo(64, 36, 72, 31)
      ..close();

    canvas.drawPath(
      shield,
      _gradient(
        const Rect.fromLTWH(57, 31, 30, 38),
        theme.main,
        theme.dark,
      ),
    );

    final check = Path()
      ..moveTo(64, 49)
      ..lineTo(70, 55)
      ..lineTo(81, 43);

    canvas.drawPath(
      check,
      _stroke(Colors.white, 3.5),
    );

    _sparkle(canvas, const Offset(28, 30), 4);
  }

  @override
  bool shouldRepaint(covariant _ModuleArtworkPainter oldDelegate) =>
      oldDelegate.moduleKey != moduleKey ||
          oldDelegate.theme.main != theme.main ||
          oldDelegate.theme.dark != theme.dark;
}
