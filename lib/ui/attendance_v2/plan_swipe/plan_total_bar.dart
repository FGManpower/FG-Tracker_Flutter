import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_period_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Sticky footer: breakdown line + total + Continue (UI only).
class PlanTotalBar extends StatelessWidget {
  final String breakdown;
  final String total;
  final Color accent;
  final VoidCallback onContinue;
  final bool disableAnimations;

  const PlanTotalBar({
    super.key,
    required this.breakdown,
    required this.total,
    required this.accent,
    required this.onContinue,
    required this.disableAnimations,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final dur =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 350);
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 24.h + bottomInset),
      decoration: BoxDecoration(
        color: PlanSwipeColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: PlanSwipeColors.footerShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  breakdown,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: planInter(
                    size: planFs(11, 10, 12),
                    color: PlanSwipeColors.textSecondary,
                  ),
                ),
                SizedBox(height: 2.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    layoutBuilder: (current, previous) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [...previous, if (current != null) current],
                    ),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.25),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      total,
                      key: ValueKey<String>(total),
                      style: planInter(
                          size: planFs(22, 20, 24), weight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 12.w),
          AnimatedContainer(
            duration: dur,
            height: 50.h.clamp(46.0, 54.0),
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onContinue,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 22.w),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        context.l10n.common_continue,
                        style: planInter(
                          size: planFs(15, 14, 16),
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 8.w),
                      const Icon(Icons.arrow_forward_rounded,
                          size: 18, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
