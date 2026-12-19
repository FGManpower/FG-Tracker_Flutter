import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

/// Reusable step indicator for the Paid Banner flow.
///
/// Steps:
/// 1. Target Area
/// 2. Plan Select
/// 3. Slot Select
/// 4. Banner Upload + Form
class BannerStepIndicator extends StatelessWidget {
  /// Active step index: 1, 2, 3, or 4.
  final int currentStep;

  /// If true, renew flow omits creative upload (Area -> Plan -> Slot).
  final bool isRenew;

  const BannerStepIndicator({
    super.key,
    required this.currentStep,
    this.isRenew = false,
  });

  @override
  Widget build(BuildContext context) {
    final List<(int, String)> steps = isRenew
        ? [
            (1, 'Area'),
            (2, context.l10n.banner_stepPlan),
            (3, context.l10n.banner_stepSlot),
          ]
        : [
            (1, 'Area'),
            (2, context.l10n.banner_stepPlan),
            (3, context.l10n.banner_stepSlot),
            (4, context.l10n.banner_stepBanner),
          ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 4.h),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: steps.asMap().entries.map((entry) {
          final int index = entry.key;
          final (int stepNumber, String label) = entry.value;

          final bool isCompleted = stepNumber < currentStep;
          final bool isActive = stepNumber == currentStep;
          final bool isLast = index == steps.length - 1;

          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildChip(
                stepNumber: stepNumber,
                label: label,
                isCompleted: isCompleted,
                isActive: isActive,
              ),
              if (!isLast)
                _buildConnector(isDone: isCompleted || (isActive && stepNumber < currentStep)),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _buildChip({
    required int stepNumber,
    required String label,
    required bool isCompleted,
    required bool isActive,
  }) {
    final Color bg = isActive
        ? AppColors.primaryDarkblue
        : (isCompleted ? AppColors.authIconBgCircle : AppColors.primaryBackground);

    final Color textColor = isActive
        ? AppColors.white
        : (isCompleted ? AppColors.primaryDarkblue : AppColors.primarySecondaryElementText);

    final Color borderColor = isActive
        ? AppColors.primaryDarkblue
        : (isCompleted
            ? AppColors.primaryDarkblue.withValues(alpha: 0.35)
            : AppColors.textbordercolor);

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: borderColor, width: isActive ? 1.4 : 1),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primaryDarkblue.withValues(alpha: 0.20),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isCompleted) ...[
            Icon(
              Icons.check_rounded,
              size: 13.sp,
              color: textColor,
            ),
            SizedBox(width: 4.w),
          ] else ...[
            Container(
              width: 16.w,
              height: 16.w,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.white.withValues(alpha: 0.25)
                    : AppColors.textbordercolor.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$stepNumber',
                style: TextStyle(
                  fontSize: 10.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
            ),
            SizedBox(width: 5.w),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily: isActive ? FontFamily.interBold : FontFamily.interSemiBold,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConnector({required bool isDone}) {
    return Container(
      width: 14.w,
      height: 1.5.h,
      margin: EdgeInsets.symmetric(horizontal: 4.w),
      color: isDone
          ? AppColors.primaryDarkblue.withValues(alpha: 0.55)
          : AppColors.textbordercolor,
    );
  }
}
