import 'dart:math' as math;
import 'package:fgtracker/features/coming_soon/coming_soon_bottom_card.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AttendanceComingSoonScreen extends StatefulWidget {
  const AttendanceComingSoonScreen({super.key});

  @override
  State<AttendanceComingSoonScreen> createState() =>
      _AttendanceComingSoonScreenState();
}

class _AttendanceComingSoonScreenState extends State<AttendanceComingSoonScreen>
    with TickerProviderStateMixin {
  late final AnimationController _ringsController;
  late final AnimationController _breathController;
  late final Animation<double> _breathAnimation;
  late final AnimationController _chipPulseController;

  bool _isAnimationRunning = false;

  @override
  void initState() {
    super.initState();

    _ringsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );

    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    _breathAnimation = CurvedAnimation(
      parent: _breathController,
      curve: Curves.easeInOut,
    );

    _chipPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _startAnimations();
  }

  void _startAnimations() {
    if (_isAnimationRunning) return;
    _isAnimationRunning = true;
    _ringsController.repeat();
    _breathController.repeat(reverse: true);
    _chipPulseController.repeat();
  }

  void _stopAnimations() {
    if (!_isAnimationRunning) return;
    _isAnimationRunning = false;
    _ringsController.stop();
    _breathController.stop();
    _chipPulseController.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      _stopAnimations();
    } else {
      _startAnimations();
    }
  }

  @override
  void dispose() {
    _ringsController.dispose();
    _breathController.dispose();
    _chipPulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double statusBarHeight = MediaQuery.paddingOf(context).top;
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double topBarTop = math.max(statusBarHeight + 8.h, 48.h);
    final double cardBottom = math.max(20.h, bottomInset + 8.h);

    return Scaffold(
      backgroundColor: const Color(0xFFEEF0F5),
      body: SizedBox.expand(
        child: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _AttendanceBgPainter(
                    ringsAnimation: _ringsController,
                    breathAnimation: _breathAnimation,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              bottom: 185.h,
              child: Center(
                child: AnimatedBuilder(
                  animation: _breathAnimation,
                  builder: (context, child) {
                    final double dy = (_breathAnimation.value - 0.5) * 8.h;
                    return Transform.translate(
                      offset: Offset(0, dy),
                      child: child,
                    );
                  },
                  child: Container(
                    width: 108.w,
                    height: 108.w,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF704AFA).withValues(alpha: 0.22),
                          blurRadius: 28.r,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 78.w,
                        height: 78.w,
                        decoration: const BoxDecoration(
                          color: Color(0xFFEEEBFF),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.event_available_rounded,
                          size: 40.w,
                          color: const Color(0xFF704AFA),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: topBarTop,
              left: 16.w,
              right: 16.w,
              child: ComingSoonTopBar(title: context.l10n.comingSoon_attendanceTitle),
            ),
            Positioned(
              left: 16.w,
              right: 16.w,
              bottom: cardBottom,
              child: ComingSoonBottomCard(
                chipPulseAnimation: _chipPulseController,
                description: context.l10n.comingSoon_attendanceDescription,
                features: [
                  ComingSoonFeatureItem(
                    title: context.l10n.comingSoon_attendanceFeatureGpsTitle,
                    subtitle: context.l10n.comingSoon_attendanceFeatureGpsSubtitle,
                    icon: Icons.verified_user_rounded,
                    iconColor: const Color(0xFF704AFA),
                  ),
                  ComingSoonFeatureItem(
                    title: context.l10n.comingSoon_attendanceFeatureReportsTitle,
                    subtitle: context.l10n.comingSoon_attendanceFeatureReportsSubtitle,
                    icon: Icons.bar_chart_rounded,
                    iconColor: const Color(0xFF5B5FEF),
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

class _AttendanceBgPainter extends CustomPainter {
  final Animation<double> ringsAnimation;
  final Animation<double> breathAnimation;

  _AttendanceBgPainter({
    required this.ringsAnimation,
    required this.breathAnimation,
  }) : super(repaint: Listenable.merge([ringsAnimation, breathAnimation]));

  @override
  void paint(Canvas canvas, Size size) {
    final Paint gridPaint = Paint()
      ..color = const Color(0xFFE0E3EE)
      ..strokeWidth = 1.0;

    const double step = 36.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final Offset center = Offset(size.width * 0.5, (size.height - 185) * 0.5);
    final double maxRadius = math.min(size.width, size.height) * 0.44;

    final Paint breathFill = Paint()
      ..color = const Color(0xFF704AFA)
          .withValues(alpha: 0.05 + 0.05 * breathAnimation.value);
    canvas.drawCircle(center, maxRadius * 0.62, breathFill);

    for (int i = 0; i < 3; i++) {
      final double progress = (ringsAnimation.value + i / 3.0) % 1.0;
      final double radius = maxRadius * (0.28 + progress * 0.72);
      final double opacity = (1.0 - progress) * 0.30;
      final Paint ringPaint = Paint()
        ..color = const Color(0xFF704AFA).withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(center, radius, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AttendanceBgPainter oldDelegate) => false;
}
