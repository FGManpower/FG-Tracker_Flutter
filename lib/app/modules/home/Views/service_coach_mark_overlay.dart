import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Global route observer used to dismiss transient overlays on any navigation,
/// dialog, or bottom sheet push.
final RouteObserver<ModalRoute<void>> appRouteObserver =
    RouteObserver<ModalRoute<void>>();

/// Cutout shape for a coach mark step.
enum ServiceCoachShape {
  circle,
  roundedRect,
}

/// A single step in the Home Screen Coach Mark tour.
class ServiceCoachStep {
  const ServiceCoachStep({
    required this.targetKey,
    required this.title,
    required this.message,
    this.shape = ServiceCoachShape.circle,
  });

  final GlobalKey targetKey;
  final String title;
  final String message;
  final ServiceCoachShape shape;
}

/// Coach mark overlay in Material Tap Target Prompt style supporting step-by-step
/// navigation (Back, Next/Done, Skip), automatic above/below placement, and
/// circular or rounded-rect target cutouts.
class ServiceCoachMarkOverlay extends StatefulWidget {
  const ServiceCoachMarkOverlay({
    super.key,
    required this.steps,
    required this.backLabel,
    required this.nextLabel,
    required this.doneLabel,
    required this.skipLabel,
    required this.onDone,
    required this.onSkip,
    this.layoutTrigger,
  });

  final List<ServiceCoachStep> steps;
  final String backLabel;
  final String nextLabel;
  final String doneLabel;
  final String skipLabel;
  final VoidCallback onDone;
  final VoidCallback onSkip;
  final Listenable? layoutTrigger;

  /// Returns true when the tour should be shown for [currentVersion] given the
  /// locally persisted [savedVersion].
  static bool shouldShowTour({
    required String? savedVersion,
    required String currentVersion,
  }) {
    if (savedVersion == null || savedVersion.trim().isEmpty) {
      return true;
    }
    return savedVersion.trim() != currentVersion.trim();
  }

  /// Computes the highlighted rect. If the full [targetRect] is too tall to
  /// leave [minBubbleSpace] above it inside [viewportRect], it clamps the
  /// highlight to [fallbackHeight] (header + first row).
  static Rect computeHighlightRect({
    required Rect targetRect,
    required Rect viewportRect,
    required double minBubbleSpace,
    double? fallbackHeight,
  }) {
    final double spaceAbove = targetRect.top - viewportRect.top;
    if (spaceAbove >= minBubbleSpace ||
        fallbackHeight == null ||
        fallbackHeight >= targetRect.height) {
      return targetRect;
    }
    return Rect.fromLTWH(
      targetRect.left,
      targetRect.top,
      targetRect.width,
      fallbackHeight,
    );
  }

  /// Estimates the height of the QuickActionsSection header + first row.
  static double estimateHeaderAndFirstRowHeight(double sectionWidth) {
    final double cellWidth = ((sectionWidth - 36.0) / 3.0).clamp(60.0, 220.0);
    final double cellHeight = cellWidth / 0.98;
    return 74.0 + cellHeight;
  }

  @override
  State<ServiceCoachMarkOverlay> createState() =>
      _ServiceCoachMarkOverlayState();
}

class _ServiceCoachMarkOverlayState extends State<ServiceCoachMarkOverlay>
    with WidgetsBindingObserver {
  int _currentStep = 0;
  Rect? _targetRect;
  bool _postFrameScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.layoutTrigger?.addListener(_scheduleMeasure);
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant ServiceCoachMarkOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.layoutTrigger != widget.layoutTrigger) {
      oldWidget.layoutTrigger?.removeListener(_scheduleMeasure);
      widget.layoutTrigger?.addListener(_scheduleMeasure);
    }
    if (_currentStep >= widget.steps.length && widget.steps.isNotEmpty) {
      _currentStep = widget.steps.length - 1;
    }
    _scheduleMeasure();
  }

  @override
  void didChangeMetrics() {
    _scheduleMeasure();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.layoutTrigger?.removeListener(_scheduleMeasure);
    super.dispose();
  }

  void _scheduleMeasure() {
    if (_postFrameScheduled) return;
    _postFrameScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _postFrameScheduled = false;
      if (!mounted) return;
      _measureTarget();
    });
  }

  void _measureTarget() {
    if (widget.steps.isEmpty) return;
    final BuildContext? targetCtx =
        widget.steps[_currentStep].targetKey.currentContext;
    if (targetCtx == null || !targetCtx.mounted) return;
    final RenderObject? renderObject = targetCtx.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return;

    final Offset offset = renderObject.localToGlobal(Offset.zero);
    final Rect measured = offset & renderObject.size;

    if (_targetRect == null ||
        (_targetRect!.left - measured.left).abs() > 0.5 ||
        (_targetRect!.top - measured.top).abs() > 0.5 ||
        (_targetRect!.width - measured.width).abs() > 0.5 ||
        (_targetRect!.height - measured.height).abs() > 0.5) {
      setState(() {
        _targetRect = measured;
      });
    }
  }

  Future<void> _goToStep(int targetIndex) async {
    if (targetIndex < 0 || targetIndex >= widget.steps.length) return;

    final BuildContext? nextCtx =
        widget.steps[targetIndex].targetKey.currentContext;
    if (nextCtx != null && nextCtx.mounted) {
      final RenderObject? ro = nextCtx.findRenderObject();
      if (ro is RenderBox && ro.hasSize && mounted) {
        final MediaQueryData mq = MediaQuery.of(context);
        final Offset pos = ro.localToGlobal(Offset.zero);
        final double safeTop = mq.padding.top + kToolbarHeight + 16.0;
        final double safeBottom = mq.size.height - mq.padding.bottom - 84.0;
        if (pos.dy < safeTop || pos.dy + ro.size.height > safeBottom) {
          await Scrollable.ensureVisible(
            nextCtx,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: 0.5,
          );
        }
      }
    }

    if (!mounted) return;
    setState(() {
      _currentStep = targetIndex;
      _targetRect = null;
    });
    _measureTarget();
  }

  void _handleNextOrDone() {
    if (_currentStep >= widget.steps.length - 1) {
      widget.onDone();
      return;
    }
    _goToStep(_currentStep + 1);
  }

  void _handleBack() {
    if (_currentStep <= 0) return;
    _goToStep(_currentStep - 1);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.steps.isEmpty) {
      return const SizedBox.shrink();
    }

    // Re-check target rect after layout changes (e.g. banner load, rotation).
    _scheduleMeasure();

    final Rect? rawTarget = _targetRect;
    if (rawTarget == null) {
      return const SizedBox.shrink();
    }

    final ServiceCoachStep step = widget.steps[_currentStep];
    final bool isFirstStep = _currentStep == 0;
    final bool isLastStep = _currentStep >= widget.steps.length - 1;
    final MediaQueryData mq = MediaQuery.of(context);
    final Size screenSize = mq.size;
    if (screenSize.width <= 0 || screenSize.height <= 0) {
      return const SizedBox.shrink();
    }
    final EdgeInsets safe = mq.padding;
    final bool isDark = Theme.of(context).brightness == Brightness.dark;

    final double safeTop = safe.top + 8.0;
    final double safeBottom =
        math.max(safeTop + 80.0, screenSize.height - safe.bottom - 8.0);
    final double safeLeft = safe.left + 20.0;
    final double safeRight =
        math.max(safeLeft + 180.0, screenSize.width - safe.right - 20.0);

    final Offset targetCenter = rawTarget.center;
    final double targetRadius =
        (math.max(rawTarget.width, rawTarget.height) / 2.0) + 6.0;
    final Rect paddedRect = rawTarget.inflate(5.0);

    final double cutoutTop = step.shape == ServiceCoachShape.circle
        ? targetCenter.dy - targetRadius
        : paddedRect.top;
    final double cutoutBottom = step.shape == ServiceCoachShape.circle
        ? targetCenter.dy + targetRadius
        : paddedRect.bottom;

    final double spaceAbove = cutoutTop - safeTop;
    final double spaceBelow = safeBottom - cutoutBottom;
    final bool placeAbove =
        spaceAbove >= 165.0 || (spaceAbove >= spaceBelow && spaceAbove >= 110.0);

    const double contentGap = 16.0;
    final double maxContentWidth =
        math.min(328.0, (safeRight - safeLeft).clamp(180.0, 400.0));
    final double contentLeft = (targetCenter.dx - (maxContentWidth / 2.0)).clamp(
      safeLeft,
      math.max(safeLeft, safeRight - maxContentWidth),
    );

    final double maxHeightLimit = math.max(60.0, screenSize.height * 0.52);
    final double availableHeight = placeAbove
        ? (cutoutTop - contentGap - safeTop).clamp(60.0, maxHeightLimit)
        : (safeBottom - cutoutBottom - contentGap).clamp(60.0, maxHeightLimit);

    final double? contentTop = placeAbove
        ? null
        : (cutoutBottom + contentGap).clamp(safeTop, safeBottom - 60.0);
    final double? contentBottom = placeAbove
        ? screenSize.height -
            (cutoutTop - contentGap).clamp(safeTop + 60.0, safeBottom)
        : null;

    // Center the Tap Target circle between the target and the text block.
    final double textMidY = placeAbove
        ? (cutoutTop - contentGap - math.min(availableHeight, 140.0) / 2.0)
        : (cutoutBottom + contentGap + math.min(availableHeight, 140.0) / 2.0);
    final Offset promptCenter = Offset(
      (targetCenter.dx + contentLeft + maxContentWidth / 2.0) / 2.0,
      (targetCenter.dy + textMidY) / 2.0,
    );

    final double targetExtent = step.shape == ServiceCoachShape.circle
        ? targetRadius + 22.0
        : (math.max(paddedRect.width, paddedRect.height) / 2.0) + 24.0;
    final double distToTarget =
        (targetCenter - promptCenter).distance + targetExtent;
    final double textFarY = placeAbove
        ? (cutoutTop - contentGap - math.min(availableHeight, 165.0) - 24.0)
        : (cutoutBottom + contentGap + math.min(availableHeight, 165.0) + 24.0);
    final double distToTextLeft =
        (Offset(contentLeft - 16.0, textFarY) - promptCenter).distance;
    final double distToTextRight =
        (Offset(contentLeft + maxContentWidth + 16.0, textFarY) - promptCenter)
            .distance;

    final double outerRadius = math.max(
      220.0,
      math.max(distToTarget, math.max(distToTextLeft, distToTextRight)),
    );

    final Color promptColor = isDark
        ? const Color(0xFF4C3AE0).withValues(alpha: 0.94)
        : const Color(0xFF5443F5).withValues(alpha: 0.92);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: CustomPaint(
                painter: _TapTargetPromptPainter(
                  outerCenter: promptCenter,
                  outerRadius: outerRadius,
                  shape: step.shape,
                  cutoutCenter: targetCenter,
                  cutoutRadius: targetRadius,
                  cutoutRect: paddedRect,
                  promptColor: promptColor,
                ),
              ),
            ),
          ),
          Positioned(
            left: contentLeft,
            top: contentTop,
            bottom: contentBottom,
            width: maxContentWidth,
            child: ConstrainedBox(
              key: const Key('service_coach_bubble'),
              constraints: BoxConstraints(maxHeight: availableHeight),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            step.title,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_currentStep + 1} / ${widget.steps.length}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      step.message,
                      style: TextStyle(
                        fontSize: 14.5,
                        height: 1.38,
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        TextButton(
                          key: const Key('service_coach_skip_button'),
                          onPressed: widget.onSkip,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white.withValues(alpha: 0.9),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                          ),
                          child: Text(
                            widget.skipLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (!isFirstStep) ...[
                          TextButton(
                            key: const Key('service_coach_back_button'),
                            onPressed: _handleBack,
                            style: TextButton.styleFrom(
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            child: Text(
                              widget.backLabel,
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        ElevatedButton(
                          key: Key(
                            isLastStep
                                ? 'service_coach_done_button'
                                : 'service_coach_next_button',
                          ),
                          onPressed: _handleNextOrDone,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF4C3AE0),
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: Text(
                            isLastStep ? widget.doneLabel : widget.nextLabel,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TapTargetPromptPainter extends CustomPainter {
  const _TapTargetPromptPainter({
    required this.outerCenter,
    required this.outerRadius,
    required this.shape,
    required this.cutoutCenter,
    required this.cutoutRadius,
    required this.cutoutRect,
    required this.promptColor,
  });

  final Offset outerCenter;
  final double outerRadius;
  final ServiceCoachShape shape;
  final Offset cutoutCenter;
  final double cutoutRadius;
  final Rect cutoutRect;
  final Color promptColor;

  void _addCutout(Path path, {double inflate = 0.0}) {
    if (shape == ServiceCoachShape.circle) {
      path.addOval(
        Rect.fromCircle(center: cutoutCenter, radius: cutoutRadius + inflate),
      );
    } else {
      path.addRRect(
        RRect.fromRectAndRadius(
          cutoutRect.inflate(inflate),
          const Radius.circular(14),
        ),
      );
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final Path scrimPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    _addCutout(scrimPath);
    canvas.drawPath(
      scrimPath,
      Paint()..color = Colors.black.withValues(alpha: 0.24),
    );

    final Path promptPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: outerCenter, radius: outerRadius));
    _addCutout(promptPath);
    canvas.drawPath(promptPath, Paint()..color = promptColor);

    final Paint ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.58)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    if (shape == ServiceCoachShape.circle) {
      canvas.drawCircle(cutoutCenter, cutoutRadius + 2.0, ringPaint);
    } else {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          cutoutRect.inflate(2.0),
          const Radius.circular(15),
        ),
        ringPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TapTargetPromptPainter oldDelegate) {
    return oldDelegate.outerCenter != outerCenter ||
        oldDelegate.outerRadius != outerRadius ||
        oldDelegate.shape != shape ||
        oldDelegate.cutoutCenter != cutoutCenter ||
        oldDelegate.cutoutRadius != cutoutRadius ||
        oldDelegate.cutoutRect != cutoutRect ||
        oldDelegate.promptColor != promptColor;
  }
}
