import 'package:fgtracker/l10n/l10n.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

enum AppPlanStatusType {
  active,
  expiringSoon,
  trialActive,
  trialAvailable,
  starterAvailable,
  expired,
  revoked,
  subscribe,
}

/// Single source of truth for Plan / Subscription / Trial status labels,
/// colors, and icons across the entire application.
class AppPlanStatusInfo {
  final AppPlanStatusType type;
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const AppPlanStatusInfo({
    required this.type,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  static AppPlanStatusInfo resolve({
    bool hasActiveSubscription = false,
    bool isExpiringSoon = false,
    bool isTrialActive = false,
    bool canStartTrial = false,
    bool isStarterAvailable = false,
    String? starterLabel,
    bool isExpired = false,
    bool isRevoked = false,
    int daysRemaining = 0,
  }) {
    if (isRevoked) {
      return AppPlanStatusInfo(
        type: AppPlanStatusType.revoked,
        label: appL10n.att_revoked,
        color: const Color(0xFFDC2626),
        bgColor: const Color(0xFFFEE2E2),
        icon: Icons.block_rounded,
      );
    }
    if (hasActiveSubscription && isExpiringSoon) {
      final label = daysRemaining > 0
          ? appL10n.att_expiringDays(daysRemaining)
          : appL10n.att_expiringSoon;
      return AppPlanStatusInfo(
        type: AppPlanStatusType.expiringSoon,
        label: label,
        color: const Color(0xFFD97706),
        bgColor: const Color(0xFFFEF3C7),
        icon: Icons.schedule_rounded,
      );
    }
    if (hasActiveSubscription) {
      final label = daysRemaining > 0
          ? appL10n.att_activeDays(daysRemaining)
          : appL10n.att_active;
      return AppPlanStatusInfo(
        type: AppPlanStatusType.active,
        label: label,
        color: const Color(0xFF16A34A),
        bgColor: const Color(0xFFDCFCE7),
        icon: Icons.verified_rounded,
      );
    }
    if (isTrialActive) {
      final label = daysRemaining > 0
          ? appL10n.att_trialDays(daysRemaining)
          : appL10n.att_trialActive;
      return AppPlanStatusInfo(
        type: AppPlanStatusType.trialActive,
        label: label,
        color: const Color(0xFF16A34A),
        bgColor: const Color(0xFFDCFCE7),
        icon: Icons.bolt_rounded,
      );
    }
    if (isExpired) {
      return AppPlanStatusInfo(
        type: AppPlanStatusType.expired,
        label: appL10n.att_expired,
        color: const Color(0xFFDC2626),
        bgColor: const Color(0xFFFEE2E2),
        icon: Icons.history_toggle_off_rounded,
      );
    }
    if (isStarterAvailable) {
      return AppPlanStatusInfo(
        type: AppPlanStatusType.starterAvailable,
        label: starterLabel ?? (Platform.isIOS ? appL10n.att_startAtNine : 'Start @ ₹2'),
        color: const Color(0xFF5A3EFE),
        bgColor: const Color(0xFFEDE9FE),
        icon: Icons.auto_awesome_rounded,
      );
    }
    if (canStartTrial) {
      return AppPlanStatusInfo(
        type: AppPlanStatusType.trialAvailable,
        label: appL10n.att_sevenDayFreeTrial,
        color: const Color(0xFF5A3EFE),
        bgColor: const Color(0xFFEDE9FE),
        icon: Icons.auto_awesome_rounded,
      );
    }
    return AppPlanStatusInfo(
      type: AppPlanStatusType.subscribe,
      label: appL10n.att_subscribe,
      color: const Color(0xFF5A3EFE),
      bgColor: const Color(0xFFEDE9FE),
      icon: Icons.workspace_premium_rounded,
    );
  }

  static AppPlanStatusInfo fromStatusString(
    String? rawStatus, {
    int daysRemaining = 0,
  }) {
    final s = (rawStatus ?? '').trim().toLowerCase();
    if (s == 'removed' || s == 'revoked') {
      return resolve(isRevoked: true);
    }
    if (s == 'expired') {
      return resolve(isExpired: true);
    }
    if (s == 'expiring_soon' || s == 'expiring') {
      return resolve(
        hasActiveSubscription: true,
        isExpiringSoon: true,
        daysRemaining: daysRemaining,
      );
    }
    if (s == 'trial_active' || s == 'trial') {
      return resolve(isTrialActive: true, daysRemaining: daysRemaining);
    }
    if (s == 'trial_available') {
      return resolve(canStartTrial: true);
    }
    if (s == 'active' || s == 'subscribed') {
      return resolve(
        hasActiveSubscription: true,
        daysRemaining: daysRemaining,
      );
    }
    return resolve();
  }
}

class AppPlanStatusBadge extends StatelessWidget {
  final AppPlanStatusInfo info;
  final bool showIcon;

  const AppPlanStatusBadge({
    super.key,
    required this.info,
    this.showIcon = false,
  });

  factory AppPlanStatusBadge.fromStatus(
    String? status, {
    Key? key,
    int daysRemaining = 0,
    bool showIcon = false,
  }) {
    return AppPlanStatusBadge(
      key: key,
      info: AppPlanStatusInfo.fromStatusString(
        status,
        daysRemaining: daysRemaining,
      ),
      showIcon: showIcon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: info.bgColor,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(info.icon, size: 12.sp, color: info.color),
            SizedBox(width: 4.w),
          ],
          Text(
            info.label,
            style: TextStyle(
              color: info.color,
              fontWeight: FontWeight.w600,
              fontSize: 11.5.sp,
            ),
          ),
        ],
      ),
    );
  }
}
