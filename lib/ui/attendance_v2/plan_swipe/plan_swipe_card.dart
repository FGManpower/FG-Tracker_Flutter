import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/plan_swipe/plan_period_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// One swipeable plan card (UI only). Tapping calls [onTap].
class PlanSwipeCard extends StatelessWidget {
  final AttendancePlanModel plan;
  final bool isActive;
  final bool isSelected;
  final double height;
  final VoidCallback onTap;
  final bool disableAnimations;
  final bool includeSafeZoneMode;

  const PlanSwipeCard({
    super.key,
    required this.plan,
    required this.isActive,
    required this.isSelected,
    required this.height,
    required this.onTap,
    required this.disableAnimations,
    this.includeSafeZoneMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final palette = PlanPeriodPalette.of(plan.billingInterval);
    final dur =
        disableAnimations ? Duration.zero : const Duration(milliseconds: 500);
    final seatsLabel = context.l10n.att_seatsRange(
      plan.minMembers,
      plan.maxMembers?.toString() ?? context.l10n.att_unlimited,
    );
    final effectiveUnitPrice = (includeSafeZoneMode && plan.safeZoneAddonEnabled)
        ? (plan.pricePerMember + plan.safeZoneAddonPrice)
        : plan.pricePerMember;
    final price = formatAttendanceCurrency(effectiveUnitPrice, plan.currency);

    return Semantics(
      button: true,
      selected: isSelected,
      label: context.l10n.att_planPricePerMemberSemantics(plan.name, price),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedScale(
          scale: isActive ? 1 : 0.90,
          duration: dur,
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: isActive ? 1 : 0.55,
            duration: dur,
            child: AnimatedContainer(
              duration: dur,
              height: height,
              decoration: BoxDecoration(
                color: palette.dark,
                borderRadius: BorderRadius.circular(28.r),
                boxShadow: isActive ? PlanSwipeColors.activeCardShadow : null,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28.r),
                child: Stack(
                  children: [
                    Positioned(
                      top: -50.w,
                      right: -50.w,
                      child: Container(
                        width: 180.w.clamp(150.0, 210.0),
                        height: 180.w.clamp(150.0, 210.0),
                        decoration: BoxDecoration(
                          color: palette.main,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    if (includeSafeZoneMode && plan.safeZoneAddonEnabled)
                      Positioned(
                        top: isSelected ? 58.w : 20.w,
                        right: 16.w,
                        child: _safeZoneBadge(context, plan, palette.dark),
                      ),
                    Padding(
                      padding: EdgeInsets.all(20.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _pill(
                                plan.billingInterval.toUpperCase(),
                                bgAlpha: 0.18,
                                style: planInter(
                                  size: planFs(10, 9, 11),
                                  weight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: planFs(10, 9, 11) * 0.06,
                                ),
                              ),
                              const Spacer(),
                              if (isSelected)
                                _CheckBadge(
                                  color: palette.dark,
                                  disableAnimations: disableAnimations,
                                ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            plan.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: planInter(
                              size: planFs(14, 13, 16),
                              weight: FontWeight.w700,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  price,
                                  style: planInter(
                                    size: planFs(40, 34, 46),
                                    weight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.1,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Text(
                                  context.l10n.att_perMemberSlash,
                                  style: planInter(
                                    size: planFs(12, 11, 13),
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Wrap(
                            spacing: 8.w,
                            runSpacing: 6.h,
                            children: [
                              _infoPill(
                                (plan.billingInterval == 'days' &&
                                        (plan.durationDays ?? 0) > 0)
                                    ? context.l10n.att_daysCount(
                                        plan.durationDays ?? 0)
                                    : context.l10n.att_monthsCount(
                                        plan.durationMonths),
                              ),
                              _infoPill(seatsLabel),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _safeZoneBadge(
      BuildContext context, AttendancePlanModel plan, Color accentColor) {
    final hasPrice = plan.safeZoneAddonPrice > 0;
    final priceText = hasPrice
        ? '+${formatAttendanceCurrency(plan.safeZoneAddonPrice, plan.currency)}'
        : context.l10n.att_included;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.verified_user_rounded,
            size: 14.sp,
            color: accentColor,
          ),
          SizedBox(width: 5.w),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                context.l10n.att_safeZone,
                style: planInter(
                  size: planFs(10, 9, 11),
                  weight: FontWeight.w700,
                  color: accentColor,
                  height: 1.1,
                ),
              ),
              Text(
                priceText,
                style: planInter(
                  size: planFs(9.5, 9, 10.5),
                  weight: FontWeight.w600,
                  color: accentColor.withValues(alpha: 0.78),
                  height: 1.15,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoPill(String text) => _pill(
        text,
        bgAlpha: 0.16,
        style: planInter(
          size: planFs(11, 10, 12),
          weight: FontWeight.w600,
          color: Colors.white,
        ),
      );

  Widget _pill(String text,
      {required double bgAlpha, required TextStyle style}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: bgAlpha),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(text, style: style),
    );
  }
}

class _CheckBadge extends StatelessWidget {
  final Color color;
  final bool disableAnimations;
  const _CheckBadge({required this.color, required this.disableAnimations});

  static final Animatable<double> _pop = TweenSequence<double>([
    TweenSequenceItem(
      tween:
          Tween(begin: 0.4, end: 1.15).chain(CurveTween(curve: Curves.easeOut)),
      weight: 60,
    ),
    TweenSequenceItem(
      tween: Tween(begin: 1.15, end: 1.0)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 40,
    ),
  ]);

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.check_rounded, size: 18, color: color),
    );
    if (disableAnimations) return badge;
    // Built only when the card becomes selected, so it pops in each time.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      builder: (context, t, child) => Transform.scale(
        scale: _pop.transform(t),
        child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
      ),
      child: badge,
    );
  }
}
