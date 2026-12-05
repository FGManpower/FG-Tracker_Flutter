import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_period_colors.dart';
import 'package:flutter/material.dart';

/// Page indicator dots. Active dot widens to 24 px in [activeColor].
class PlanPageDots extends StatelessWidget {
  final int count;
  final int activeIndex;
  final Color activeColor;
  final String Function(int index) semanticLabel;
  final ValueChanged<int> onTapDot;
  final bool disableAnimations;

  const PlanPageDots({
    super.key,
    required this.count,
    required this.activeIndex,
    required this.activeColor,
    required this.semanticLabel,
    required this.onTapDot,
    required this.disableAnimations,
  });

  @override
  Widget build(BuildContext context) {
    final dur =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 350);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(count, (i) {
          final active = i == activeIndex;
          return Semantics(
            button: true,
            selected: active,
            label: semanticLabel(i),
            excludeSemantics: true,
            onTap: () => onTapDot(i),
            child: InkResponse(
              onTap: () => onTapDot(i),
              radius: 18,
              child: SizedBox(
                width: active ? 36 : 28,
                height: 28,
                child: Center(
                  child: AnimatedContainer(
                    duration: dur,
                    curve: Curves.easeOutCubic,
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? activeColor : PlanSwipeColors.inactiveDot,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
