import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Notification/Controller/Notification_Controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_saved_items_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safety_dashboard_view.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class SafeNotificationOverlay {
  static final Map<String, int> _recentShown = {};

  static bool _isDuplicate(String key) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final prev = _recentShown[key];
    if (prev != null && now - prev < 4000) {
      return true;
    }
    _recentShown[key] = now;
    return false;
  }

  static void show({
    required Map<String, dynamic> data,
    required String title,
    required String body,
  }) {
    final category = (data['category'] ?? data['alertCategory'] ?? 'safe_zone').toString();
    final refId = int.tryParse((data['referenceId'] ?? '0').toString()) ?? 0;
    final targetUserId = (data['targetUserId'] ?? '').toString();
    final eventType = (data['type'] ?? '').toString();
    final dedupeKey = '${category}_${refId}_${targetUserId}_$eventType';
    if (_isDuplicate(dedupeKey)) return;

    final isAssignment = data['isAssignment'] == 'true' ||
        eventType == 'safe-zone-assigned' ||
        eventType == 'safe-route-assigned';
    final isZone = category == 'safe_zone';
    final senderName = (data['senderName'] ??
            (isAssignment ? appL10n.safety_admin : appL10n.safety_safeMonitor))
        .toString();
    final refName = (data['referenceName'] ?? '').toString();

    final subtitle = isAssignment
        ? (isZone
            ? appL10n.safeZone_assignedYou
            : appL10n.safety_assignedRouteYou)
        : (isZone
            ? appL10n.safeZone_liveAlert
            : appL10n.safety_routeLiveAlert);

    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }

    Get.rawSnackbar(
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.transparent,
      margin: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      padding: EdgeInsets.zero,
      duration: const Duration(seconds: 7),
      isDismissible: true,
      messageText: _SafeNotificationCard(
        senderName: senderName,
        subtitle: subtitle,
        title: title,
        body: body,
        refName: refName,
        isZone: isZone,
        isAssignment: isAssignment,
        onReject: () async {
          Get.closeCurrentSnackbar();
          if (refId <= 0) return;
          try {
            if (isZone) {
              await SafeModuleRepo.respondToSafeZone(refId, 'reject');
            } else {
              await SafeModuleRepo.respondToSafeRoute(refId, 'reject');
            }
            await SafeFeedbackDialog.showSuccess(
              appL10n.safety_declinedTitle,
              appL10n.safety_declinedTrackingMsg(refName),
            );
          } catch (e) {
            await SafeFeedbackDialog.showError(appL10n.common_error, e);
          }
        },
        onAccept: () async {
          Get.closeCurrentSnackbar();
          if (refId <= 0) return;
          try {
            if (isZone) {
              await SafeModuleRepo.respondToSafeZone(refId, 'accept');
            } else {
              await SafeModuleRepo.respondToSafeRoute(refId, 'accept');
            }
            await SafeFeedbackDialog.showSuccess(
              appL10n.safety_acceptedTitle,
              appL10n.safety_acceptedTrackingMsg(refName),
            );
          } catch (e) {
            await SafeFeedbackDialog.showError(appL10n.common_error, e);
          }
        },
        onDismiss: () {
          Get.closeCurrentSnackbar();
        },
        onViewMap: () {
          Get.closeCurrentSnackbar();
          openSafeScreenFromTap(Map<String, dynamic>.from(data));
        },
      ),
    );
  }

  static Future<void> openSafeScreenFromTap(Map<String, dynamic> data) async {
    if (!Get.isRegistered<NotificationController>()) {
      Get.put(NotificationController(), permanent: true);
    }
    final typeStr =
        (data['type'] ?? data['event'] ?? '').toString().trim().toLowerCase();
    final cat = (data['category'] ?? data['alertCategory'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    final isRoute = cat == 'safe_route' ||
        typeStr.contains('route') ||
        data['safeRouteId'] != null;

    if (typeStr == 'safe_subscription_expiring' ||
        typeStr.contains('subscription') ||
        typeStr.contains('expiring')) {
      Get.to(() => SafePlansScreen(
            initialFeatureType: cat == 'combo'
                ? 'combo'
                : (isRoute ? 'safe_route' : 'safe_zone'),
          ));
      return;
    }

    final isAssignment = data['isAssignment'] == 'true' ||
        data['isAssignment'] == true ||
        typeStr == 'safe-zone-assigned' ||
        typeStr == 'safe-route-assigned';

    if (isAssignment) {
      Get.to(() => SafeSavedItemsScreen(initialTabIndex: isRoute ? 1 : 0));
      return;
    }

    final refId = int.tryParse((data['referenceId'] ??
                data['safeZoneId'] ??
                data['safeRouteId'] ??
                '0')
            .toString()) ??
        0;

    if (refId > 0) {
      try {
        if (isRoute) {
          final routes = await SafeModuleRepo.getSafeRoutes();
          for (final r in routes) {
            if (r.id == refId) {
              final blocked = r.status != 'active' ||
                  r.myConsentStatus == 'rejected' ||
                  (r.targetType == 'single' && r.consentStatus == 'rejected');
              if (!blocked) {
                Get.to(() => SafeLiveTrackScreen(route: r));
                return;
              }
              break;
            }
          }
        } else {
          final zones = await SafeModuleRepo.getSafeZones();
          for (final z in zones) {
            if (z.id == refId) {
              final blocked = !z.isActive ||
                  z.myConsentStatus == 'rejected' ||
                  (z.targetType == 'single' && z.consentStatus == 'rejected');
              if (!blocked) {
                Get.to(() => SafeLiveTrackScreen(zone: z));
                return;
              }
              break;
            }
          }
        }
      } catch (_) {}

      Get.to(() => SafeSavedItemsScreen(initialTabIndex: isRoute ? 1 : 0));
      return;
    }

    if (typeStr.contains('alert')) {
      Get.to(() => const SafeSavedItemsScreen(initialTabIndex: 3));
      return;
    }

    Get.to(() => SafetyDashboardView());
  }
}

class _SafeNotificationCard extends StatefulWidget {
  final String senderName;
  final String subtitle;
  final String title;
  final String body;
  final String refName;
  final bool isZone;
  final bool isAssignment;
  final VoidCallback onReject;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;
  final VoidCallback onViewMap;

  const _SafeNotificationCard({
    required this.senderName,
    required this.subtitle,
    required this.title,
    required this.body,
    required this.refName,
    required this.isZone,
    required this.isAssignment,
    required this.onReject,
    required this.onAccept,
    required this.onDismiss,
    required this.onViewMap,
  });

  @override
  State<_SafeNotificationCard> createState() => _SafeNotificationCardState();
}

class _SafeNotificationCardState extends State<_SafeNotificationCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final initials = widget.senderName.trim().isNotEmpty
        ? widget.senderName.trim()[0].toUpperCase()
        : 'S';

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header row matching reference card
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 20.r,
                    backgroundColor: SafeColors.primary.withOpacity(0.14),
                    child: Text(
                      initials,
                      style: TextStyle(
                        color: SafeColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16.sp,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 11.r,
                      height: 11.r,
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.senderName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF111827),
                      ),
                    ),
                    Text(
                      widget.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: const Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                context.l10n.safety_now,
                style: TextStyle(fontSize: 11.sp, color: const Color(0xFF9CA3AF)),
              ),
              SizedBox(width: 6.w),
              InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Container(
                  padding: EdgeInsets.all(4.r),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                    size: 16.r,
                    color: SafeColors.primary,
                  ),
                ),
              ),
            ],
          ),

          if (_expanded) ...[
            SizedBox(height: 12.h),
            // Inner highlighted detail box
            Container(
              padding: EdgeInsets.all(10.w),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FF),
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40.r,
                    height: 40.r,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9E7FD),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      widget.isZone ? Icons.shield_outlined : Icons.alt_route_rounded,
                      color: SafeColors.primary,
                      size: 22.r,
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          widget.body,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: const Color(0xFF4B5563),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            // Two action buttons matching reference card
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: widget.isAssignment ? widget.onReject : widget.onDismiss,
                    style: TextButton.styleFrom(
                      backgroundColor: const Color(0xFFEDEBFE),
                      foregroundColor: SafeColors.primary,
                      padding: EdgeInsets.symmetric(vertical: 11.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      widget.isAssignment
                          ? context.l10n.safety_reject
                          : context.l10n.safety_dismiss,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: widget.isAssignment ? widget.onAccept : widget.onViewMap,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafeColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.symmetric(vertical: 11.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      widget.isAssignment
                          ? context.l10n.safety_accept
                          : context.l10n.safety_viewLiveMap,
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.sp),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
