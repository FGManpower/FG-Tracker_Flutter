import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_period_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// "Number of Member Seats" card with −/+ pill stepper (UI only).
/// A null callback renders that button disabled (existing min/max rules).
class SeatStepperCard extends StatelessWidget {
  final int seats;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final bool disableAnimations;

  const SeatStepperCard({
    super.key,
    required this.seats,
    required this.onDecrement,
    required this.onIncrement,
    required this.disableAnimations,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 16.w),
      padding: EdgeInsets.symmetric(vertical: 14.h, horizontal: 16.w),
      decoration: BoxDecoration(
        color: PlanSwipeColors.surface,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.att_numberOfMemberSeats,
                  style: planInter(
                      size: planFs(14, 13, 15), weight: FontWeight.w700),
                ),
                SizedBox(height: 2.h),
                Text(
                  context.l10n.att_assignToAnyGroupMembersAfterPayment,
                  style: planInter(
                    size: planFs(11, 10, 12),
                    color: PlanSwipeColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          SeatStepper(
            seats: seats,
            onDecrement: onDecrement,
            onIncrement: onIncrement,
            disableAnimations: disableAnimations,
          ),
        ],
      ),
    );
  }
}

class SeatStepper extends StatelessWidget {
  final int seats;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;
  final bool disableAnimations;

  const SeatStepper({
    super.key,
    required this.seats,
    required this.onDecrement,
    required this.onIncrement,
    required this.disableAnimations,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: PlanSwipeColors.stepperTrack,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            semanticLabel: context.l10n.att_removeSeat,
            onTap: onDecrement,
            filled: false,
          ),
          SizedBox(
            width: 40,
            child: Center(
              child: AnimatedSwitcher(
                duration: disableAnimations
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1).animate(anim),
                    child: child,
                  ),
                ),
                child: Text(
                  '$seats',
                  key: ValueKey<int>(seats),
                  style: planInter(
                      size: planFs(17, 15, 19), weight: FontWeight.w700),
                ),
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            semanticLabel: context.l10n.att_addSeat,
            onTap: onIncrement,
            filled: true,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onTap;
  final bool filled;

  const _StepButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    required this.filled,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    // Disabled (existing min/max rule → null callback) shows grey.
    final bg = !enabled
        ? PlanSwipeColors.disabledBg
        : (filled ? PlanSwipeColors.primary : PlanSwipeColors.surface);
    final fg = !enabled
        ? PlanSwipeColors.disabledFg
        : (filled ? Colors.white : PlanSwipeColors.textPrimary);
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(2),
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          elevation: 0,
          shadowColor: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow:
                  (!filled && enabled) ? PlanSwipeColors.tinyShadow : null,
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: Icon(icon, size: 20, color: fg),
            ),
          ),
        ),
      ),
    );
  }
}
