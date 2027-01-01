import 'dart:async';

import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:flutter/foundation.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_live_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_zone_view.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skeletonizer/skeletonizer.dart';

class SafeSavedItemsScreen extends StatefulWidget {
  final int initialTabIndex;

  const SafeSavedItemsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<SafeSavedItemsScreen> createState() => _SafeSavedItemsScreenState();
}

class _SafeSavedItemsScreenState extends State<SafeSavedItemsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = true;
  bool _isRefreshing = false;
  int _activeTabIndex = 0;
  String _roleFilter = 'all'; // 'all' | 'created_by_me' | 'assigned_to_me'
  String _searchQuery = '';
  bool _alertsUnreadOnly = false;

  List<SafeZoneModel> _zones = [];
  List<SafeRouteModel> _routes = [];
  List<SafeAlertModel> _alerts = [];
  final Map<int, String> _zoneAddresses = {};
  final Set<int> _togglingZoneIds = <int>{};
  final Set<String> _togglingSoundKeys = <String>{};
  final Map<int, bool> _zoneSoundOverrides = <int, bool>{};
  final Map<int, bool> _routeSoundOverrides = <int, bool>{};
  final Map<int, int> _zoneTimerOverrides = <int, int>{};
  final Map<int, int> _routeTimerOverrides = <int, int>{};
  StreamSubscription<Map<String, dynamic>>? _consentSub;

  List<SafeZoneModel> get _standaloneZones =>
      _zones.where((z) => !z.isCombo).toList();
  List<SafeRouteModel> get _standaloneRoutes =>
      _routes.where((r) => !r.isCombo).toList();
  List<SafeZoneModel> get _comboZones =>
      _zones.where((z) => z.isCombo).toList();
  List<SafeRouteModel> get _comboRoutes =>
      _routes.where((r) => r.isCombo).toList();

  @override
  void initState() {
    super.initState();
    _activeTabIndex = widget.initialTabIndex.clamp(0, 3);
    _tabController = TabController(
      length: 4,
      vsync: this,
      initialIndex: _activeTabIndex,
    );
    _tabController.addListener(_onTabChanged);
    _consentSub = SocketService.instance.safeConsentUpdateStream.listen((_) {
      if (mounted) {
        _loadAll(showSkeleton: false);
      }
    });
    _loadAll();
  }

  bool _isZoneSoundOn(SafeZoneModel z) =>
      _zoneSoundOverrides[z.id] ?? z.notificationSoundEnabled;

  bool _isRouteSoundOn(SafeRouteModel r) =>
      _routeSoundOverrides[r.id] ?? r.notificationSoundEnabled;

  int _zoneTimerMinutes(SafeZoneModel z) =>
      _zoneTimerOverrides[z.id] ?? z.notificationTimerMinutes;

  int _routeTimerMinutes(SafeRouteModel r) =>
      _routeTimerOverrides[r.id] ?? r.notificationTimerMinutes;

  Future<void> _showAlertTimerSheet({
    required String itemName,
    required int currentMinutes,
    required Future<void> Function(int minutes) onSave,
  }) async {
    const options = <int>[5, 10, 15, 30, 60];
    int selected = options.contains(currentMinutes) ? currentMinutes : 5;
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(18.w, 14.h, 18.w, 18.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.border,
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  'Alert Reminder Interval',
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Choose how often you receive repeat alerts for "$itemName".',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
                SizedBox(height: 14.h),
                Wrap(
                  spacing: 8.w,
                  runSpacing: 8.h,
                  children: options.map((mins) {
                    final isSelected = selected == mins;
                    return ChoiceChip(
                      label: Text(formatNotificationTimer(mins)),
                      selected: isSelected,
                      selectedColor: SafetyA4Colors.primarySoft,
                      labelStyle: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                        color: isSelected
                            ? SafetyA4Colors.primaryDark
                            : SafetyA4Colors.textPrimary,
                      ),
                      side: BorderSide(
                        color: isSelected
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.border,
                      ),
                      onSelected: saving
                          ? null
                          : (_) => setSheetState(() => selected = mins),
                    );
                  }).toList(),
                ),
                SizedBox(height: 18.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            setSheetState(() => saving = true);
                            try {
                              await onSave(selected);
                              if (ctx.mounted) Navigator.of(ctx).pop();
                            } catch (e) {
                              if (ctx.mounted) {
                                setSheetState(() => saving = false);
                              }
                              _showSoundSnack(
                                'Could not update alert interval: $e',
                                isError: true,
                              );
                            }
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primary,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(vertical: 13.h),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: saving
                        ? SizedBox(
                            width: 18.w,
                            height: 18.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Alert Time'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _updateZoneAlertTimer(SafeZoneModel z) async {
    await _showAlertTimerSheet(
      itemName: z.name,
      currentMinutes: _zoneTimerMinutes(z),
      onSave: (mins) async {
        await SafeModuleRepo.updateSafeZone(
          z.id,
          {'notificationTimerMinutes': mins},
        );
        if (mounted) {
          setState(() => _zoneTimerOverrides[z.id] = mins);
        }
        _showSoundSnack('Alert reminder set to every $mins min for ${z.name}');
        unawaited(_loadAll(showSkeleton: false));
      },
    );
  }

  Future<void> _updateRouteAlertTimer(SafeRouteModel r) async {
    await _showAlertTimerSheet(
      itemName: r.name,
      currentMinutes: _routeTimerMinutes(r),
      onSave: (mins) async {
        await SafeModuleRepo.updateSafeRoute(
          r.id,
          {'notificationTimerMinutes': mins},
        );
        if (mounted) {
          setState(() => _routeTimerOverrides[r.id] = mins);
        }
        _showSoundSnack('Alert reminder set to every $mins min for ${r.name}');
        unawaited(_loadAll(showSkeleton: false));
      },
    );
  }

  Future<void> _updateComboAlertTimer(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes,
    String title,
  ) async {
    final current = zones.isNotEmpty
        ? _zoneTimerMinutes(zones.first)
        : (routes.isNotEmpty ? _routeTimerMinutes(routes.first) : 5);
    await _showAlertTimerSheet(
      itemName: title,
      currentMinutes: current,
      onSave: (mins) async {
        await Future.wait([
          ...zones.map(
            (z) => SafeModuleRepo.updateSafeZone(
              z.id,
              {'notificationTimerMinutes': mins},
            ),
          ),
          ...routes.map(
            (r) => SafeModuleRepo.updateSafeRoute(
              r.id,
              {'notificationTimerMinutes': mins},
            ),
          ),
        ]);
        if (mounted) {
          setState(() {
            for (final z in zones) {
              _zoneTimerOverrides[z.id] = mins;
            }
            for (final r in routes) {
              _routeTimerOverrides[r.id] = mins;
            }
          });
        }
        _showSoundSnack('Alert reminder set to every $mins min for $title');
        unawaited(_loadAll(showSkeleton: false));
      },
    );
  }

  void _showSoundSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade700 : null,
        content: Text(message),
      ),
    );
  }

  Future<void> _toggleZoneSound(SafeZoneModel z) async {
    final key = 'zone_${z.id}';
    if (_togglingSoundKeys.contains(key)) return;
    final prevSound = _isZoneSoundOn(z);
    final nextSound = !prevSound;
    setState(() {
      _togglingSoundKeys.add(key);
      _zoneSoundOverrides[z.id] = nextSound;
    });
    try {
      await SafeModuleRepo.updateSafeZone(
        z.id,
        {'notificationSoundEnabled': nextSound},
      );
      _showSoundSnack(
        nextSound
            ? 'Notification sound ON for ${z.name}'
            : 'Notification sound OFF for ${z.name} (alerts still arrive silently)',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _zoneSoundOverrides[z.id] = prevSound;
        });
      }
      _showSoundSnack('Could not update sound setting: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _togglingSoundKeys.remove(key));
      }
    }
  }

  Future<void> _toggleRouteSound(SafeRouteModel r) async {
    final key = 'route_${r.id}';
    if (_togglingSoundKeys.contains(key)) return;
    final prevSound = _isRouteSoundOn(r);
    final nextSound = !prevSound;
    setState(() {
      _togglingSoundKeys.add(key);
      _routeSoundOverrides[r.id] = nextSound;
    });
    try {
      await SafeModuleRepo.updateSafeRoute(
        r.id,
        {'notificationSoundEnabled': nextSound},
      );
      _showSoundSnack(
        nextSound
            ? 'Notification sound ON for ${r.name}'
            : 'Notification sound OFF for ${r.name} (alerts still arrive silently)',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _routeSoundOverrides[r.id] = prevSound;
        });
      }
      _showSoundSnack('Could not update sound setting: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _togglingSoundKeys.remove(key));
      }
    }
  }

  Future<void> _toggleComboSound(
    String comboKey,
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes,
    String title,
  ) async {
    if (_togglingSoundKeys.contains(comboKey)) return;
    final prevZoneMap = {for (final z in zones) z.id: _isZoneSoundOn(z)};
    final prevRouteMap = {for (final r in routes) r.id: _isRouteSoundOn(r)};
    final allSoundOn = prevZoneMap.values.every((v) => v) &&
        prevRouteMap.values.every((v) => v);
    final nextSound = !allSoundOn;

    setState(() {
      _togglingSoundKeys.add(comboKey);
      for (final z in zones) {
        _zoneSoundOverrides[z.id] = nextSound;
      }
      for (final r in routes) {
        _routeSoundOverrides[r.id] = nextSound;
      }
    });
    try {
      await Future.wait([
        ...zones.map(
          (z) => SafeModuleRepo.updateSafeZone(
            z.id,
            {'notificationSoundEnabled': nextSound},
          ),
        ),
        ...routes.map(
          (r) => SafeModuleRepo.updateSafeRoute(
            r.id,
            {'notificationSoundEnabled': nextSound},
          ),
        ),
      ]);
      _showSoundSnack(
        nextSound
            ? 'Notification sound ON for $title'
            : 'Notification sound OFF for $title (alerts still arrive silently)',
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _zoneSoundOverrides.addAll(prevZoneMap);
          _routeSoundOverrides.addAll(prevRouteMap);
        });
      }
      _showSoundSnack('Could not update combo sound setting: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _togglingSoundKeys.remove(comboKey));
      }
    }
  }

  Widget _buildSoundTogglePill({
    required bool isSoundOn,
    required bool isBusy,
    required VoidCallback onTap,
  }) {
    final isMuted = !isSoundOn;
    return Tooltip(
      message: isMuted
          ? 'Notification sound OFF (tap to turn ON)'
          : 'Notification sound ON (tap to mute)',
      child: InkWell(
        onTap: isBusy ? null : onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 5.h),
          decoration: BoxDecoration(
            color: isMuted ? SafetyA4Colors.primarySoft : SafetyA4Colors.listTileBg,
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(
              color: isMuted ? SafetyA4Colors.primary : SafetyA4Colors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isBusy)
                SizedBox(
                  width: 13.sp,
                  height: 13.sp,
                  child: const CircularProgressIndicator(strokeWidth: 1.8),
                )
              else
                Icon(
                  isMuted
                      ? Icons.notifications_off_rounded
                      : Icons.notifications_active_outlined,
                  size: 14.sp,
                  color: isMuted
                      ? SafetyA4Colors.primaryDark
                      : SafetyA4Colors.textSecondary,
                ),
              if (isMuted) ...[
                SizedBox(width: 3.w),
                Text(
                  'Silent',
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 10.sp,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.primaryDark,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _onTabChanged() {
    if (_tabController.index != _activeTabIndex && mounted) {
      setState(() => _activeTabIndex = _tabController.index);
    }
  }

  @override
  void dispose() {
    _consentSub?.cancel();
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool _canOpenZoneMap(SafeZoneModel z) {
    if (z.subscriptionStatus == 'expired') return false;
    if (!z.isActive) return false;
    if (z.myConsentStatus == 'rejected') return false;
    if (z.isCreatedByMe && z.targetType == 'single' && z.consentStatus == 'rejected') {
      return false;
    }
    if (z.isCreatedByMe &&
        z.targetType == 'group' &&
        z.acceptedCount == 0 &&
        z.pendingCount == 0 &&
        z.rejectedCount > 0) {
      return false;
    }
    return true;
  }

  bool _canOpenRouteMap(SafeRouteModel r) {
    if (r.subscriptionStatus == 'expired') return false;
    if (r.status.toLowerCase() != 'active') return false;
    if (r.myConsentStatus == 'rejected') return false;
    if (r.isCreatedByMe && r.targetType == 'single' && r.consentStatus == 'rejected') {
      return false;
    }
    if (r.isCreatedByMe &&
        r.targetType == 'group' &&
        r.acceptedCount == 0 &&
        r.pendingCount == 0 &&
        r.rejectedCount > 0) {
      return false;
    }
    return true;
  }

  ({String badge, String message, Color bg, Color fg, IconData icon})
      _resolveZoneDisplayStatus(SafeZoneModel z) {
    final target = (z.targetName ?? 'Member').trim();
    final admin = (z.adminName ?? 'Creator').trim();

    if (z.subscriptionStatus == 'expired') {
      return (
        badge: 'Plan Expired',
        message: z.isCreatedByMe
            ? 'Your plan expired — renew to reactivate tracking for $target'
            : '$admin\'s plan expired — ask $admin to renew',
        bg: SafetyA4Colors.dangerSoft,
        fg: SafetyA4Colors.danger,
        icon: Icons.credit_card_off_rounded,
      );
    }
    if (!z.isActive) {
      return (
        badge: 'Paused',
        message: z.isCreatedByMe
            ? 'You paused this Safe Zone — turn Active ON to resume'
            : 'Paused by $admin — tracking is currently off',
        bg: SafetyA4Colors.listTileBg,
        fg: SafetyA4Colors.textSecondary,
        icon: Icons.pause_circle_outline_rounded,
      );
    }
    if (!z.isCreatedByMe) {
      final c = z.myConsentStatus.toLowerCase();
      if (c == 'rejected') {
        return (
          badge: 'Rejected',
          message: 'You rejected this request from $admin',
          bg: SafetyA4Colors.dangerSoft,
          fg: SafetyA4Colors.danger,
          icon: Icons.cancel_outlined,
        );
      }
      if (c == 'pending') {
        return (
          badge: 'Pending',
          message: '$admin sent you a request — Accept or Reject',
          bg: const Color(0xFFFFF3CD),
          fg: const Color(0xFF975A16),
          icon: Icons.hourglass_top_rounded,
        );
      }
      return (
        badge: 'Active',
        message: 'Active — sharing live location with $admin',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    }

    if (z.targetType == 'single') {
      final c = z.consentStatus.toLowerCase();
      if (c == 'rejected') {
        return (
          badge: 'Rejected',
          message: '$target rejected your request — tap Edit & Resend',
          bg: SafetyA4Colors.dangerSoft,
          fg: SafetyA4Colors.danger,
          icon: Icons.cancel_outlined,
        );
      }
      if (c == 'pending') {
        return (
          badge: 'Pending',
          message: 'Waiting for $target to accept',
          bg: const Color(0xFFFFF3CD),
          fg: const Color(0xFF975A16),
          icon: Icons.hourglass_top_rounded,
        );
      }
      return (
        badge: 'Active',
        message: 'Active — monitoring $target',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    }

    if (z.acceptedCount == 0 && z.pendingCount == 0 && z.rejectedCount > 0) {
      final who = z.rejectedNames.isNotEmpty ? z.rejectedNames.join(', ') : target;
      return (
        badge: 'Rejected',
        message: '$who rejected your request — tap Edit & Resend',
        bg: SafetyA4Colors.dangerSoft,
        fg: SafetyA4Colors.danger,
        icon: Icons.cancel_outlined,
      );
    }
    if (z.acceptedCount == 0 && z.pendingCount > 0) {
      final who = z.pendingNames.isNotEmpty && z.pendingNames.length <= 2
          ? z.pendingNames.join(', ')
          : '$target members';
      return (
        badge: 'Pending',
        message: 'Waiting for $who to accept',
        bg: const Color(0xFFFFF3CD),
        fg: const Color(0xFF975A16),
        icon: Icons.hourglass_top_rounded,
      );
    }
    if (z.pendingCount > 0 || z.rejectedCount > 0) {
      final parts = <String>[
        '${z.acceptedCount} active',
        if (z.pendingCount > 0) '${z.pendingCount} pending',
        if (z.rejectedCount > 0)
          '${z.rejectedCount} rejected${z.rejectedNames.isNotEmpty ? ' (${z.rejectedNames.first})' : ''}',
      ];
      return (
        badge: 'Active',
        message: '$target: ${parts.join(' · ')}',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.group_outlined,
      );
    }
    return (
      badge: 'Active',
      message: 'Active — monitoring $target',
      bg: const Color(0xFFE3F4EB),
      fg: SafetyA4Colors.success,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  ({String badge, String message, Color bg, Color fg, IconData icon})
      _resolveRouteDisplayStatus(SafeRouteModel r) {
    final target = (r.targetName ?? 'Member').trim();
    final admin = (r.adminName ?? 'Creator').trim();
    final st = r.status.toLowerCase();

    if (r.subscriptionStatus == 'expired') {
      return (
        badge: 'Plan Expired',
        message: r.isCreatedByMe
            ? 'Your plan expired — renew to reactivate route for $target'
            : '$admin\'s plan expired — ask $admin to renew',
        bg: SafetyA4Colors.dangerSoft,
        fg: SafetyA4Colors.danger,
        icon: Icons.credit_card_off_rounded,
      );
    }
    if (st == 'completed') {
      return (
        badge: 'Completed',
        message: r.isCreatedByMe
            ? 'Route completed for $target'
            : 'Route from $admin is completed',
        bg: SafetyA4Colors.routeSoft,
        fg: SafetyA4Colors.routeBlue,
        icon: Icons.flag_rounded,
      );
    }
    if (st == 'cancelled') {
      return (
        badge: 'Cancelled',
        message: r.isCreatedByMe
            ? 'You cancelled this Safe Route'
            : 'Cancelled by $admin',
        bg: SafetyA4Colors.dangerSoft,
        fg: SafetyA4Colors.danger,
        icon: Icons.cancel_outlined,
      );
    }
    if (st == 'paused') {
      return (
        badge: 'Paused',
        message: r.isCreatedByMe
            ? 'You paused this Safe Route — resume to track $target'
            : 'Paused by $admin',
        bg: SafetyA4Colors.listTileBg,
        fg: SafetyA4Colors.textSecondary,
        icon: Icons.pause_circle_outline_rounded,
      );
    }
    if (!r.isCreatedByMe) {
      final c = r.myConsentStatus.toLowerCase();
      if (c == 'rejected') {
        return (
          badge: 'Rejected',
          message: 'You rejected this request from $admin',
          bg: SafetyA4Colors.dangerSoft,
          fg: SafetyA4Colors.danger,
          icon: Icons.cancel_outlined,
        );
      }
      if (c == 'pending') {
        return (
          badge: 'Pending',
          message: '$admin sent you a request — Accept or Reject',
          bg: const Color(0xFFFFF3CD),
          fg: const Color(0xFF975A16),
          icon: Icons.hourglass_top_rounded,
        );
      }
      return (
        badge: 'Active',
        message: 'Active — sharing route with $admin',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    }

    if (r.targetType == 'single') {
      final c = r.consentStatus.toLowerCase();
      if (c == 'rejected') {
        return (
          badge: 'Rejected',
          message: '$target rejected your request — tap Edit & Resend',
          bg: SafetyA4Colors.dangerSoft,
          fg: SafetyA4Colors.danger,
          icon: Icons.cancel_outlined,
        );
      }
      if (c == 'pending') {
        return (
          badge: 'Pending',
          message: 'Waiting for $target to accept',
          bg: const Color(0xFFFFF3CD),
          fg: const Color(0xFF975A16),
          icon: Icons.hourglass_top_rounded,
        );
      }
      return (
        badge: 'Active',
        message: 'Active — monitoring $target',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    }

    if (r.acceptedCount == 0 && r.pendingCount == 0 && r.rejectedCount > 0) {
      final who = r.rejectedNames.isNotEmpty ? r.rejectedNames.join(', ') : target;
      return (
        badge: 'Rejected',
        message: '$who rejected your request — tap Edit & Resend',
        bg: SafetyA4Colors.dangerSoft,
        fg: SafetyA4Colors.danger,
        icon: Icons.cancel_outlined,
      );
    }
    if (r.acceptedCount == 0 && r.pendingCount > 0) {
      final who = r.pendingNames.isNotEmpty && r.pendingNames.length <= 2
          ? r.pendingNames.join(', ')
          : '$target members';
      return (
        badge: 'Pending',
        message: 'Waiting for $who to accept',
        bg: const Color(0xFFFFF3CD),
        fg: const Color(0xFF975A16),
        icon: Icons.hourglass_top_rounded,
      );
    }
    if (r.pendingCount > 0 || r.rejectedCount > 0) {
      final parts = <String>[
        '${r.acceptedCount} active',
        if (r.pendingCount > 0) '${r.pendingCount} pending',
        if (r.rejectedCount > 0)
          '${r.rejectedCount} rejected${r.rejectedNames.isNotEmpty ? ' (${r.rejectedNames.first})' : ''}',
      ];
      return (
        badge: 'Active',
        message: '$target: ${parts.join(' · ')}',
        bg: const Color(0xFFE3F4EB),
        fg: SafetyA4Colors.success,
        icon: Icons.group_outlined,
      );
    }
    return (
      badge: 'Active',
      message: 'Active — monitoring $target',
      bg: const Color(0xFFE3F4EB),
      fg: SafetyA4Colors.success,
      icon: Icons.check_circle_outline_rounded,
    );
  }

  Future<void> _showBlockedMapDialog({
    required String title,
    required String message,
    bool showEditResend = false,
    VoidCallback? onEditResend,
    bool showPlans = false,
    String featureType = 'safe_zone',
  }) async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final bgColor = isDark ? const Color(0xFF1F2937) : SafetyA4Colors.surface;
        final titleColor = isDark ? Colors.white : SafetyA4Colors.textPrimary;
        final messageColor =
            isDark ? const Color(0xFFD1D5DB) : SafetyA4Colors.textSecondary;
        final borderColor =
            isDark ? const Color(0xFF374151) : SafetyA4Colors.border;
        final iconBgColor = isDark
            ? SafetyA4Colors.primary.withValues(alpha: 0.2)
            : SafetyA4Colors.primary.withValues(alpha: 0.12);
        final hasSecondaryAction =
            showPlans || (showEditResend && onEditResend != null);

        return Dialog(
          backgroundColor: bgColor,
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22.r),
            side: isDark ? BorderSide(color: borderColor) : BorderSide.none,
          ),
          child: Padding(
            padding: EdgeInsets.all(20.w),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 50.w,
                  height: 50.w,
                  decoration: BoxDecoration(
                    color: iconBgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_off_rounded,
                    color: SafetyA4Colors.primary,
                    size: 26.sp,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 16.sp.clamp(15.0, 18.0),
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 13.sp.clamp(12.0, 14.0),
                    color: messageColor,
                    height: 1.4,
                  ),
                ),
                SizedBox(height: 18.h),
                if (!hasSecondaryAction)
                  SizedBox(
                    width: double.infinity,
                    height: 44.h.clamp(40.0, 48.0),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafetyA4Colors.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        'Close',
                        style: TextStyle(
                          fontFamily: FontFamily.interSemiBold,
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44.h.clamp(40.0, 48.0),
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: titleColor,
                              side: BorderSide(color: borderColor),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              'Close',
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (showPlans) ...[
                        SizedBox(width: 10.w),
                        Expanded(
                          child: SizedBox(
                            height: 44.h.clamp(40.0, 48.0),
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                Get.to(
                                  () => SafePlansScreen(
                                    initialFeatureType: featureType,
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SafetyA4Colors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: Text(
                                'View Plans',
                                style: TextStyle(
                                  fontFamily: FontFamily.interSemiBold,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (showEditResend && onEditResend != null) ...[
                        SizedBox(width: 10.w),
                        Expanded(
                          child: SizedBox(
                            height: 44.h.clamp(40.0, 48.0),
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(ctx).pop();
                                onEditResend();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SafetyA4Colors.primary,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r),
                                ),
                              ),
                              child: Text(
                                'Edit & Resend',
                                style: TextStyle(
                                  fontFamily: FontFamily.interSemiBold,
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleZoneTap(SafeZoneModel z) {
    if (_canOpenZoneMap(z)) {
      Get.to(
        () => SafeLiveTrackScreen(
          zone: z,
          onEditPressed: z.isCreatedByMe ? () => _openZoneEditWizard(z) : null,
        ),
      );
      return;
    }
    final info = _resolveZoneDisplayStatus(z);
    _showBlockedMapDialog(
      title: 'Map Unavailable (${info.badge})',
      message: info.message,
      showEditResend: z.isCreatedByMe && info.badge == 'Rejected',
      onEditResend: () => _openZoneEditWizard(z),
      showPlans: z.isCreatedByMe && z.subscriptionStatus == 'expired',
      featureType: z.isCombo ? 'combo' : 'safe_zone',
    );
  }

  void _handleRouteTap(SafeRouteModel r) {
    if (_canOpenRouteMap(r)) {
      Get.to(
        () => SafeLiveTrackScreen(
          route: r,
          onEditPressed: r.isCreatedByMe ? () => _openRouteEditWizard(r) : null,
        ),
      );
      return;
    }
    final info = _resolveRouteDisplayStatus(r);
    _showBlockedMapDialog(
      title: 'Map Unavailable (${info.badge})',
      message: info.message,
      showEditResend: r.isCreatedByMe && info.badge == 'Rejected',
      onEditResend: () => _openRouteEditWizard(r),
      showPlans: r.isCreatedByMe && r.subscriptionStatus == 'expired',
      featureType: r.isCombo ? 'combo' : 'safe_route',
    );
  }

  Widget _buildStatusReasonBanner(
    ({String badge, String message, Color bg, Color fg, IconData icon}) info,
  ) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(top: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
      decoration: BoxDecoration(
        color: info.bg.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        children: [
          Icon(info.icon, size: 14.sp, color: info.fg),
          SizedBox(width: 6.w),
          Expanded(
            child: Text(
              info.message,
              style: TextStyle(
                fontFamily: FontFamily.interMedium,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w600,
                color: info.fg,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadAll({bool showSkeleton = true}) async {
    if (showSkeleton) {
      setState(() => _isLoading = true);
    } else {
      setState(() => _isRefreshing = true);
    }
    try {
      final results = await Future.wait([
        SafeModuleRepo.getSafeZones().catchError((_) => <SafeZoneModel>[]),
        SafeModuleRepo.getSafeRoutes().catchError((_) => <SafeRouteModel>[]),
        SafeModuleRepo.getAlerts().catchError((_) => <SafeAlertModel>[]),
      ]);
      if (!mounted) return;
      final zones = results[0] as List<SafeZoneModel>;
      final routes = results[1] as List<SafeRouteModel>;
      SafeModuleRepo.syncPendingMarkerFromLists(zones, routes);
      setState(() {
        _zones = zones;
        _routes = routes;
        _alerts = results[2] as List<SafeAlertModel>;
        _isLoading = false;
        _isRefreshing = false;
      });
      unawaited(_resolveZoneAddresses(zones));
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  Future<void> _resolveZoneAddresses(List<SafeZoneModel> zones) async {
    for (final z in zones) {
      if (!mounted) return;
      if (z.zoneShape == 'polygon' ||
          z.centerLat == null ||
          z.centerLng == null ||
          _zoneAddresses.containsKey(z.id)) {
        continue;
      }
      final addr = await resolveSafeAddressFromLatLng(z.centerLat!, z.centerLng!);
      if (!mounted) return;
      if (addr != 'Current Location' && addr.isNotEmpty) {
        setState(() => _zoneAddresses[z.id] = addr);
      }
    }
  }

  Future<void> _toggleZone(SafeZoneModel z) async {
    if (_togglingZoneIds.contains(z.id)) return;
    if (!z.isActive && Get.isRegistered<SafetyDashboardController>()) {
      final quota = Get.find<SafetyDashboardController>().checkPlanQuota(
        featureType: z.isCombo ? 'combo' : 'safe_zone',
        planType: z.targetType,
        groupId: z.groupId,
        extraZones: z.isCombo ? 1 : 0,
      );
      if (quota.isBlocked) {
        await SafeFeedbackDialog.showError(
          'Plan Limit Reached',
          quota.blockingReason ?? quota.summaryText,
        );
        return;
      }
    }
    setState(() => _togglingZoneIds.add(z.id));
    try {
      await SafeModuleRepo.updateSafeZone(z.id, {
        'isActive': !z.isActive,
        if (z.isCombo) 'isCombo': true,
      });
      await _loadAll();
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safeZone_updatedTitle,
        !z.isActive
            ? context.l10n.safeZone_activatedStatusMsg(z.name)
            : context.l10n.safeZone_pausedStatusMsg(z.name),
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    } finally {
      if (mounted) {
        setState(() => _togglingZoneIds.remove(z.id));
      }
    }
  }

  Future<bool> _confirmActionDialog({
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    IconData icon = Icons.delete_outline_rounded,
  }) async {
    final resolvedCancelLabel = cancelLabel ?? context.l10n.common_cancel;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: SafetyA4Colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(18.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48.w,
                height: 48.w,
                decoration: const BoxDecoration(
                  color: SafetyA4Colors.dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: SafetyA4Colors.danger,
                  size: 24.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp.clamp(15.0, 18.0),
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 12.5.sp.clamp(11.5, 13.5),
                  color: SafetyA4Colors.textSecondary,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 18.h),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44.h.clamp(40.0, 48.0),
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SafetyA4Colors.textPrimary,
                          side: const BorderSide(color: SafetyA4Colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          resolvedCancelLabel,
                          style: TextStyle(
                            fontFamily: FontFamily.interSemiBold,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: SizedBox(
                      height: 44.h.clamp(40.0, 48.0),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafetyA4Colors.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          confirmLabel,
                          style: TextStyle(
                            fontFamily: FontFamily.interSemiBold,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  Future<void> _deleteZone(SafeZoneModel z) async {
    final confirm = await _confirmActionDialog(
      title: context.l10n.safeZone_deleteTitle,
      message: context.l10n.safeZone_deleteConfirmMsg(z.name),
      confirmLabel: context.l10n.common_delete,
      icon: Icons.delete_outline_rounded,
    );
    if (!confirm) return;
    try {
      await SafeModuleRepo.deleteSafeZone(z.id);
      await _loadAll();
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safeZone_deletedTitle,
        context.l10n.safeZone_deletedMsg(z.name),
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    }
  }

  Future<void> _cancelRouteWithConfirm(SafeRouteModel r) async {
    final confirm = await _confirmActionDialog(
      title: context.l10n.safety_cancelRouteTitle,
      message: context.l10n.safety_cancelRouteConfirmMsg(r.name),
      confirmLabel: context.l10n.safety_cancelRouteBtn,
      icon: Icons.cancel_outlined,
    );
    if (!confirm) return;
    await _updateRouteStatus(r, 'cancelled');
  }

  Future<void> _updateRouteStatus(SafeRouteModel r, String status) async {
    if (status == 'active' &&
        r.status != 'active' &&
        Get.isRegistered<SafetyDashboardController>()) {
      final quota = Get.find<SafetyDashboardController>().checkPlanQuota(
        featureType: r.isCombo ? 'combo' : 'safe_route',
        planType: r.targetType,
        groupId: r.groupId,
        extraRoutes: r.isCombo ? 1 : 0,
      );
      if (quota.isBlocked) {
        await SafeFeedbackDialog.showError(
          'Plan Limit Reached',
          quota.blockingReason ?? quota.summaryText,
        );
        return;
      }
    }
    try {
      await SafeModuleRepo.updateSafeRoute(r.id, {
        'status': status,
        if (r.isCombo) 'isCombo': true,
      });
      await _loadAll();
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safety_routeUpdatedTitle,
        context.l10n.safety_routeMarkedAsMsg(r.name, status),
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    }
  }

  Future<void> _markAlertRead(SafeAlertModel a) async {
    try {
      await SafeModuleRepo.markAlertRead(a.id);
      await _loadAll();
    } catch (_) {}
  }

  Future<void> _markAllAlertsRead() async {
    final unread = _alerts.where((a) => !a.isRead).toList();
    if (unread.isEmpty) return;
    try {
      await Future.wait(
        unread.map((a) => SafeModuleRepo.markAlertRead(a.id).catchError((_) {})),
      );
      await _loadAll();
    } catch (_) {}
  }

  Future<void> _respondToZone(SafeZoneModel z, String action) async {
    try {
      await SafeModuleRepo.respondToSafeZone(z.id, action);
      await _loadAll();
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        action == 'accept'
            ? context.l10n.safety_acceptedTitle
            : context.l10n.safety_declinedTitle,
        action == 'accept'
            ? context.l10n.safety_acceptedTrackingMsg(z.name)
            : context.l10n.safety_declinedTrackingMsg(z.name),
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    }
  }

  Future<void> _respondToRoute(SafeRouteModel r, String action) async {
    try {
      await SafeModuleRepo.respondToSafeRoute(r.id, action);
      await _loadAll();
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        action == 'accept'
            ? context.l10n.safety_acceptedTitle
            : context.l10n.safety_declinedTitle,
        action == 'accept'
            ? context.l10n.safety_acceptedTrackingMsg(r.name)
            : context.l10n.safety_declinedTrackingMsg(r.name),
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    }
  }

  Future<void> _openZoneEditWizard(SafeZoneModel z) async {
    final updated = await Get.to(
      () => z.isCombo ? SafeComboView(editingZone: z) : SafeZoneView(editingZone: z),
    );
    if (updated == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _openRouteEditWizard(SafeRouteModel r) async {
    final updated = await Get.to(
      () => r.isCombo ? SafeComboView(editingRoute: r) : SafeRouteView(editingRoute: r),
    );
    if (updated == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _openCreateZone() async {
    await Get.to(() => const SafeZoneView());
    if (mounted) await _loadAll();
  }

  Future<void> _openCreateRoute() async {
    await Get.to(() => const SafeRouteView());
    if (mounted) await _loadAll();
  }

  Future<void> _openCreateCombo() async {
    await Get.to(() => const SafeComboView());
    if (mounted) await _loadAll();
  }

  void _openAlertDetailSheet(SafeAlertModel a) {
    final isZone = a.alertCategory == 'safe_zone';
    final alert = SafetyAlert(
      id: a.id,
      type: isZone
          ? context.l10n.safeZone_alertTitle
          : context.l10n.safeRoute_alertTitle,
      desc: a.message,
      location:
          '${a.latitude.toStringAsFixed(4)}, ${a.longitude.toStringAsFixed(4)}',
      time: _formatAlertTime(a.createdAt),
      isZone: isZone,
      latitude: a.latitude,
      longitude: a.longitude,
      isRead: a.isRead,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: SafetyA4Colors.scrim,
      builder: (_) => SafetyA4AlertSheet(
        alert: alert,
        onClose: () => Navigator.of(context).pop(),
        onMarkAsRead: !a.isRead
            ? () async {
                Navigator.of(context).pop();
                await _markAlertRead(a);
              }
            : null,
        onViewAllLogs: () => Navigator.of(context).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _alerts.where((a) => !a.isRead).length;

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                _buildHeader(context, unreadCount),
                _buildTabBar(context, unreadCount),
                Expanded(
                  child: _isLoading
                      ? _buildSavedItemsSkeleton()
                      : TabBarView(
                          controller: _tabController,
                          children: [
                            _buildZonesList(),
                            _buildRoutesList(),
                            _buildComboList(),
                            _buildAlertsList(),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, int unreadCount) {
    Widget? trailingAction;
    if (_activeTabIndex == 0) {
      trailingAction = _headerActionPill(
        icon: Icons.add_rounded,
        label: 'Zone',
        color: SafetyA4Colors.primary,
        bgColor: SafetyA4Colors.primarySoft,
        onTap: _openCreateZone,
      );
    } else if (_activeTabIndex == 1) {
      trailingAction = _headerActionPill(
        icon: Icons.add_rounded,
        label: 'Route',
        color: SafetyA4Colors.routeBlue,
        bgColor: SafetyA4Colors.routeSoft,
        onTap: _openCreateRoute,
      );
    } else if (_activeTabIndex == 2) {
      trailingAction = _headerActionPill(
        icon: Icons.add_rounded,
        label: 'Combo',
        color: const Color(0xFF7C3AED),
        bgColor: const Color(0xFFF3E8FF),
        onTap: _openCreateCombo,
      );
    } else if (_activeTabIndex == 3 && unreadCount > 0) {
      trailingAction = _headerActionPill(
        icon: Icons.done_all_rounded,
        label: 'Read all',
        color: SafetyA4Colors.primary,
        bgColor: SafetyA4Colors.primarySoft,
        onTap: _markAllAlertsRead,
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        10.h,
        14.w.clamp(12.0, 20.0),
        10.h,
      ),
      child: Row(
        children: [
          AppBackButton(onTap: () => Get.back()),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.safety_manageSafety,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.5.sp.clamp(16.5, 19.5),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  context.l10n.safety_savedItemsSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 11.5.sp.clamp(10.5, 12.5),
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 8.w),
          Material(
            color: SafetyA4Colors.surface,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: (_isLoading || _isRefreshing)
                  ? null
                  : () => _loadAll(showSkeleton: false),
              child: Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: (_isLoading || _isRefreshing)
                    ? Center(
                        child: SizedBox(
                          width: 15.w,
                          height: 15.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: SafetyA4Colors.primary,
                          ),
                        ),
                      )
                    : Icon(
                        Icons.refresh_rounded,
                        size: 18.sp,
                        color: SafetyA4Colors.primary,
                      ),
              ),
            ),
          ),
          if (trailingAction != null) ...[
            SizedBox(width: 8.w),
            trailingAction,
          ],
        ],
      ),
    );
  }

  Widget _headerActionPill({
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(20.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16.sp, color: color),
              SizedBox(width: 4.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 11.5.sp.clamp(11.0, 13.0),
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(BuildContext context, int unreadCount) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 18.0),
        0,
        14.w.clamp(12.0, 18.0),
        6.h,
      ),
      child: Container(
        padding: EdgeInsets.all(4.w),
        decoration: BoxDecoration(
          color: SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: TabBar(
          controller: _tabController,
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          indicator: BoxDecoration(
            color: SafetyA4Colors.primary,
            borderRadius: BorderRadius.circular(10.r),
          ),
          labelColor: Colors.white,
          unselectedLabelColor: SafetyA4Colors.textSecondary,
          labelPadding: EdgeInsets.symmetric(horizontal: 4.w),
          labelStyle: TextStyle(
            fontSize: 11.sp.clamp(10.0, 12.0),
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 11.sp.clamp(10.0, 12.0),
            fontFamily: FontFamily.interMedium,
            fontWeight: FontWeight.w500,
          ),
          tabs: [
            Tab(
              height: 36,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.shield_outlined, size: 13.sp),
                  SizedBox(width: 3.w),
                  Flexible(
                    child: Text(
                      context.l10n.safeZone_tabZonesCount(
                        _standaloneZones.length,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Tab(
              height: 36,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.alt_route_rounded, size: 13.sp),
                  SizedBox(width: 3.w),
                  Flexible(
                    child: Text(
                      context.l10n.safety_tabRoutesCount(
                        _standaloneRoutes.length,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Tab(
              height: 36,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.layers_rounded, size: 13.sp),
                  SizedBox(width: 3.w),
                  Flexible(
                    child: Text(
                      'Combo (${_comboZones.length + _comboRoutes.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            Tab(
              height: 36,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_rounded, size: 13.sp),
                  SizedBox(width: 3.w),
                  Flexible(
                    child: Text(
                      context.l10n.safety_tabAlertsCount(unreadCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (unreadCount > 0 && _activeTabIndex != 3) ...[
                    SizedBox(width: 4.w),
                    Container(
                      width: 6.w,
                      height: 6.w,
                      decoration: const BoxDecoration(
                        color: SafetyA4Colors.danger,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar({required String hint}) {
    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 4.h),
      child: Container(
        height: 40.h.clamp(38.0, 44.0),
        decoration: BoxDecoration(
          color: SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _searchQuery = v.trim()),
          style: TextStyle(
            fontFamily: FontFamily.interRegular,
            fontSize: 12.5.sp.clamp(12.0, 13.5),
            color: SafetyA4Colors.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              fontFamily: FontFamily.interRegular,
              fontSize: 12.sp.clamp(11.5, 13.0),
              color: SafetyA4Colors.chevronMuted,
            ),
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 18.sp,
              color: SafetyA4Colors.textSecondary,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 17.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _searchQuery = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 10.h),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleFilterBar({
    required int allCount,
    required int createdCount,
    required int assignedCount,
    required int pendingCount,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 4.h),
          child: Row(
            children: [
              Expanded(
                child: _filterChip(
                  '${context.l10n.safety_filterAll} ($allCount)',
                  'all',
                ),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: _filterChip(
                  '${context.l10n.safety_filterCreatedByMe} ($createdCount)',
                  'created_by_me',
                ),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: _filterChip(
                  '${context.l10n.safety_filterAssignedToMe} ($assignedCount)',
                  'assigned_to_me',
                ),
              ),
            ],
          ),
        ),
        if (pendingCount > 0 && _roleFilter != 'assigned_to_me')
          Padding(
            padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 2.h),
            child: InkWell(
              onTap: () => setState(() => _roleFilter = 'assigned_to_me'),
              borderRadius: BorderRadius.circular(12.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E6),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFF3D48A)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.pending_actions_rounded,
                      size: 16.sp,
                      color: const Color(0xFFB7791F),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        '$pendingCount pending request${pendingCount > 1 ? 's' : ''} awaiting your response',
                        style: TextStyle(
                          fontFamily: FontFamily.interSemiBold,
                          fontSize: 11.5.sp.clamp(11.0, 12.5),
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF975A16),
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18.sp,
                      color: const Color(0xFF975A16),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _filterChip(String label, String val) {
    final selected = _roleFilter == val;
    return GestureDetector(
      onTap: () => setState(() => _roleFilter = val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(vertical: 7.h, horizontal: 6.w),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: selected
                  ? SafetyA4Colors.primary
                  : SafetyA4Colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        SizedBox(height: 56.h),
        Center(
          child: Container(
            width: 58.w,
            height: 58.w,
            decoration: const BoxDecoration(
              color: SafetyA4Colors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26.sp, color: SafetyA4Colors.primary),
          ),
        ),
        SizedBox(height: 14.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5.sp.clamp(13.5, 16.0),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.textPrimary,
            ),
          ),
        ),
        SizedBox(height: 6.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.sp.clamp(11.5, 13.0),
              fontFamily: FontFamily.interRegular,
              color: SafetyA4Colors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null) ...[
          SizedBox(height: 16.h),
          Center(
            child: ElevatedButton.icon(
              onPressed: onAction,
              icon: Icon(Icons.add_rounded, size: 18.sp),
              label: Text(
                actionLabel,
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 12.5.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: SafetyA4Colors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 10.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSavedItemsSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 20.h),
        itemCount: 4,
        separatorBuilder: (_, __) => SizedBox(height: 10.h),
        itemBuilder: (_, __) => Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: SafetyA4Colors.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.primarySoft,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Safe Zone / Route Name'),
                        SizedBox(height: 4.h),
                        const Text('Monitoring Member • Active'),
                      ],
                    ),
                  ),
                  Container(
                    width: 56.w,
                    height: 24.h,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.primarySoft,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Container(
                width: double.infinity,
                height: 44.h,
                decoration: BoxDecoration(
                  color: SafetyA4Colors.infoTileBg,
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusPill({
    required String label,
    required Color bgColor,
    required Color fgColor,
    bool showDot = true,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6.w,
              height: 6.w,
              decoration: BoxDecoration(
                color: fgColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 5.w),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentBanner({
    required String description,
    required VoidCallback onReject,
    required VoidCallback onAccept,
  }) {
    return Container(
      margin: EdgeInsets.only(top: 10.h),
      padding: EdgeInsets.all(11.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFF3D48A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16.sp,
                color: const Color(0xFFB7791F),
              ),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  description,
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 11.5.sp.clamp(11.0, 12.5),
                    color: const Color(0xFF744210),
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36.h.clamp(34.0, 40.0),
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SafetyA4Colors.danger,
                      side: const BorderSide(color: SafetyA4Colors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.safety_reject,
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: SizedBox(
                  height: 36.h.clamp(34.0, 40.0),
                  child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.safety_accept,
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 12.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildConsentStatusPill(String consentStatus) {
    final normalized = consentStatus.toLowerCase();
    if (normalized == 'pending') {
      return _buildStatusPill(
        label: 'Pending',
        bgColor: const Color(0xFFFFF3CD),
        fgColor: const Color(0xFF975A16),
      );
    }
    if (normalized == 'rejected') {
      return _buildStatusPill(
        label: context.l10n.safety_declinedTitle,
        bgColor: SafetyA4Colors.dangerSoft,
        fgColor: SafetyA4Colors.danger,
      );
    }
    return _buildStatusPill(
      label: 'Active',
      bgColor: const Color(0xFFE3F4EB),
      fgColor: SafetyA4Colors.success,
    );
  }

  Widget _buildZonesList() {
    final zones = _standaloneZones;
    final createdCount = zones.where((z) => z.isCreatedByMe).length;
    final assignedCount = zones.where((z) => !z.isCreatedByMe).length;
    final pendingCount =
        zones.where((z) => !z.isCreatedByMe && z.isConsentPending).length;

    final q = _searchQuery.toLowerCase();
    final filtered = zones.where((z) {
      if (_roleFilter != 'all' && z.ownershipRole != _roleFilter) return false;
      if (q.isEmpty) return true;
      final addr = (_zoneAddresses[z.id] ?? '').toLowerCase();
      return z.name.toLowerCase().contains(q) ||
          (z.targetName ?? '').toLowerCase().contains(q) ||
          (z.adminName ?? '').toLowerCase().contains(q) ||
          addr.contains(q);
    }).toList();

    return Column(
      children: [
        _buildSearchBar(hint: 'Search zones by name, member or place...'),
        _buildRoleFilterBar(
          allCount: zones.length,
          createdCount: createdCount,
          assignedCount: assignedCount,
          pendingCount: pendingCount,
        ),
        Expanded(
          child: RefreshIndicator(
            color: SafetyA4Colors.primary,
            onRefresh: () => _loadAll(showSkeleton: false),
            child: filtered.isEmpty
                ? _emptyState(
                    icon: Icons.shield_outlined,
                    title: _searchQuery.isNotEmpty
                        ? 'No matching zones'
                        : 'No Safe Zones yet',
                    message: _searchQuery.isNotEmpty
                        ? 'Try clearing your search or switching the filter.'
                        : context.l10n.safeZone_noneForFilter,
                    actionLabel:
                        _searchQuery.isEmpty ? 'Create Safe Zone' : null,
                    onAction: _searchQuery.isEmpty ? _openCreateZone : null,
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 20.h),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (_, i) => _buildZoneCard(filtered[i]),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildZoneCard(SafeZoneModel z) {
    final isPolygon = z.zoneShape == 'polygon';
    final targetDisplay = z.targetName ??
        (z.targetType == 'group' ? 'Group' : 'Single Member');
    final locationLabel = isPolygon
        ? '${context.l10n.safeZone_polygon} (${z.polygonCoords?.length ?? 0} pts)'
        : (_zoneAddresses[z.id] ??
            (z.centerLat != null && z.centerLng != null
                ? '${z.centerLat!.toStringAsFixed(4)}, ${z.centerLng!.toStringAsFixed(4)}'
                : 'Location set'));
    final scheduleLabel =
        z.scheduleEnabled && z.startTime != null && z.endTime != null
            ? '${formatSafeTime12h(z.startTime)} – ${formatSafeTime12h(z.endTime)}'
            : 'Active 24/7';

    return Container(
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: !z.isCreatedByMe && z.isConsentPending
              ? const Color(0xFFF3D48A)
              : SafetyA4Colors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: SafetyA4Colors.dark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: () => _handleZoneTap(z),
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header: Icon + Title + Target/Role + Status/Toggle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: z.isActive
                            ? SafetyA4Colors.primarySoft
                            : SafetyA4Colors.listTileBg,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        isPolygon
                            ? Icons.polyline_rounded
                            : Icons.shield_outlined,
                        size: 20.sp,
                        color: z.isActive
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            z.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFamily: FontFamily.interBold,
                              fontSize: 14.5.sp.clamp(13.5, 16.0),
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Row(
                            children: [
                              Icon(
                                z.isCreatedByMe
                                    ? (z.targetType == 'group'
                                        ? Icons.group_outlined
                                        : Icons.person_outline_rounded)
                                    : Icons.admin_panel_settings_outlined,
                                size: 13.sp,
                                color: SafetyA4Colors.textSecondary,
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: Text(
                                  z.isCreatedByMe
                                      ? 'Monitoring: $targetDisplay'
                                      : 'Assigned by ${z.adminName ?? context.l10n.safety_admin}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FontFamily.interMedium,
                                    fontSize: 11.5.sp.clamp(11.0, 12.5),
                                    color: SafetyA4Colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    if (z.isCreatedByMe)
                      Builder(
                        builder: (_) {
                          final zInfo = _resolveZoneDisplayStatus(z);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildStatusPill(
                                label: zInfo.badge,
                                bgColor: zInfo.bg,
                                fgColor: zInfo.fg,
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildSoundTogglePill(
                                    isSoundOn: _isZoneSoundOn(z),
                                    isBusy: _togglingSoundKeys
                                        .contains('zone_${z.id}'),
                                    onTap: () => _toggleZoneSound(z),
                                  ),
                                  SizedBox(width: 4.w),
                                  SizedBox(
                                    height: 28.h,
                                    width: 44.w,
                                    child: _togglingZoneIds.contains(z.id)
                                        ? Center(
                                            child: SizedBox(
                                              width: 18.w,
                                              height: 18.w,
                                              child:
                                                  const CircularProgressIndicator(
                                                strokeWidth: 2.2,
                                                color: SafetyA4Colors.primary,
                                              ),
                                            ),
                                          )
                                        : Transform.scale(
                                            scale: 0.82,
                                            alignment: Alignment.centerRight,
                                            child: Switch.adaptive(
                                              value: z.isActive,
                                              activeThumbColor:
                                                  SafetyA4Colors.primary,
                                              onChanged: (_) => _toggleZone(z),
                                            ),
                                          ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      )
                    else
                      _buildConsentStatusPill(z.myConsentStatus),
                  ],
                ),

                _buildStatusReasonBanner(_resolveZoneDisplayStatus(z)),

                SizedBox(height: 10.h),

                // 2. Where & Schedule Info Box
                Container(
                  width: double.infinity,
                  padding:
                      EdgeInsets.symmetric(horizontal: 11.w, vertical: 9.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.infoTileBg,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: SafetyA4Colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isPolygon
                                ? Icons.pentagon_outlined
                                : Icons.location_on_outlined,
                            size: 14.sp,
                            color: SafetyA4Colors.primary,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              locationLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 12.sp.clamp(11.0, 13.0),
                                color: SafetyA4Colors.textBody,
                              ),
                            ),
                          ),
                          if (!isPolygon && z.radiusMeters != null) ...[
                            SizedBox(width: 8.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: SafetyA4Colors.primarySoft,
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                '${z.radiusMeters}m radius',
                                style: TextStyle(
                                  fontFamily: FontFamily.interSemiBold,
                                  fontSize: 10.sp,
                                  fontWeight: FontWeight.w600,
                                  color: SafetyA4Colors.primary,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 5.h),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 13.sp,
                            color: SafetyA4Colors.textSecondary,
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            scheduleLabel,
                            style: TextStyle(
                              fontFamily: FontFamily.interRegular,
                              fontSize: 11.sp.clamp(10.5, 12.0),
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 3. Consent Action Banner (if assigned & pending)
                if (!z.isCreatedByMe && z.isConsentPending)
                  _buildConsentBanner(
                    description:
                        'Accept to share your live location for this Safe Zone.',
                    onReject: () => _respondToZone(z, 'reject'),
                    onAccept: () => _respondToZone(z, 'accept'),
                  ),

                // 4. Management Action Bar (if created by me)
                if (z.isCreatedByMe) ...[
                  SizedBox(height: 10.h),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_canOpenZoneMap(z))
                        _primaryMapChip(
                          color: SafetyA4Colors.primary,
                          bgColor: SafetyA4Colors.primarySoft,
                          onTap: () => Get.to(
                            () => SafeLiveTrackScreen(
                              zone: z,
                              onEditPressed: () => _openZoneEditWizard(z),
                            ),
                          ),
                        ),
                      _secondaryActionBtn(
                        icon: Icons.timer_outlined,
                        label: formatNotificationTimer(_zoneTimerMinutes(z)),
                        color: SafetyA4Colors.primaryDark,
                        onTap: () => _updateZoneAlertTimer(z),
                      ),
                      _secondaryActionBtn(
                        icon: Icons.edit_outlined,
                        label: _resolveZoneDisplayStatus(z).badge == 'Rejected'
                            ? 'Edit & Resend'
                            : context.l10n.common_edit,
                        color: SafetyA4Colors.textPrimary,
                        onTap: () => _openZoneEditWizard(z),
                      ),
                      _iconActionBtn(
                        icon: Icons.delete_outline_rounded,
                        color: SafetyA4Colors.danger,
                        bgColor: SafetyA4Colors.dangerSoft,
                        tooltip: context.l10n.common_delete,
                        onTap: () => _deleteZone(z),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComboList() {
    final zones = _comboZones;
    final routes = _comboRoutes;
    final createdCount = zones.where((z) => z.isCreatedByMe).length +
        routes.where((r) => r.isCreatedByMe).length;
    final assignedCount = zones.where((z) => !z.isCreatedByMe).length +
        routes.where((r) => !r.isCreatedByMe).length;
    final pendingCount =
        zones.where((z) => !z.isCreatedByMe && z.isConsentPending).length +
            routes.where((r) => !r.isCreatedByMe && r.isConsentPending).length;

    final q = _searchQuery.toLowerCase();
    final filteredZones = zones.where((z) {
      if (_roleFilter != 'all' && z.ownershipRole != _roleFilter) return false;
      if (q.isEmpty) return true;
      final addr = (_zoneAddresses[z.id] ?? '').toLowerCase();
      return z.name.toLowerCase().contains(q) ||
          (z.targetName ?? '').toLowerCase().contains(q) ||
          (z.adminName ?? '').toLowerCase().contains(q) ||
          addr.contains(q);
    }).toList();
    final filteredRoutes = routes.where((r) {
      if (_roleFilter != 'all' && r.ownershipRole != _roleFilter) return false;
      if (q.isEmpty) return true;
      return r.name.toLowerCase().contains(q) ||
          (r.targetName ?? '').toLowerCase().contains(q) ||
          (r.adminName ?? '').toLowerCase().contains(q) ||
          (r.originName ?? '').toLowerCase().contains(q) ||
          (r.destinationName ?? '').toLowerCase().contains(q);
    }).toList();

    // Group Zones + Routes into unified Combo cards by subscription + target
    final Map<String, ({List<SafeZoneModel> zones, List<SafeRouteModel> routes})>
        grouped = {};
    for (final z in filteredZones) {
      final key =
          '${z.subscriptionId}_${z.targetType}_${z.groupId ?? z.targetUserId ?? 0}_${z.ownershipRole}';
      grouped.putIfAbsent(key, () => (zones: [], routes: []));
      grouped[key]!.zones.add(z);
    }
    for (final r in filteredRoutes) {
      final key =
          '${r.subscriptionId}_${r.targetType}_${r.groupId ?? r.targetUserId ?? 0}_${r.ownershipRole}';
      grouped.putIfAbsent(key, () => (zones: [], routes: []));
      grouped[key]!.routes.add(r);
    }
    final bundles = grouped.values.toList();

    return Column(
      children: [
        _buildSearchBar(hint: 'Search combo zones & routes...'),
        _buildRoleFilterBar(
          allCount: zones.length + routes.length,
          createdCount: createdCount,
          assignedCount: assignedCount,
          pendingCount: pendingCount,
        ),
        Expanded(
          child: RefreshIndicator(
            color: SafetyA4Colors.primary,
            onRefresh: () => _loadAll(showSkeleton: false),
            child: bundles.isEmpty
                ? _emptyState(
                    icon: Icons.layers_rounded,
                    title: _searchQuery.isNotEmpty
                        ? 'No matching combo items'
                        : 'No Combo schedules yet',
                    message: _searchQuery.isNotEmpty
                        ? 'Try clearing your search or switching the filter.'
                        : (!kIsWeb &&
                                defaultTargetPlatform == TargetPlatform.iOS)
                            ? 'Combo (Zone + Route) is coming soon on iOS.'
                            : 'Create a Combo Zone + Route schedule to manage them here.',
                    actionLabel: _searchQuery.isEmpty ? 'Create Combo' : null,
                    onAction: _searchQuery.isEmpty ? _openCreateCombo : null,
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 20.h),
                    itemCount: bundles.length,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (_, i) => _buildUnifiedComboCard(
                      bundles[i].zones,
                      bundles[i].routes,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildUnifiedComboCard(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes,
  ) {
    final firstZ = zones.isNotEmpty ? zones.first : null;
    final firstR = routes.isNotEmpty ? routes.first : null;
    final isCreatedByMe = firstZ?.isCreatedByMe ?? firstR?.isCreatedByMe ?? true;
    final targetName =
        firstZ?.targetName ?? firstR?.targetName ?? 'Combo Schedule';
    final adminName = firstZ?.adminName ?? firstR?.adminName ?? '';
    final title = isCreatedByMe
        ? targetName
        : (adminName.isNotEmpty ? '$adminName → $targetName' : targetName);

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38.w,
                height: 38.w,
                decoration: BoxDecoration(
                  color: SafetyA4Colors.primarySoft,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: const Icon(Icons.layers_rounded,
                    color: SafetyA4Colors.primary, size: 20),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    Text(
                      'Combo · ${zones.length} Zone${zones.length == 1 ? '' : 's'} · ${routes.length} Route${routes.length == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (isCreatedByMe) ...[
                _buildSoundTogglePill(
                  isSoundOn: zones.every(_isZoneSoundOn) &&
                      routes.every(_isRouteSoundOn),
                  isBusy: _togglingSoundKeys.contains(
                    'combo_${firstZ?.subscriptionId ?? firstR?.subscriptionId ?? 0}_${firstZ?.groupId ?? firstZ?.targetUserId ?? firstR?.groupId ?? firstR?.targetUserId ?? 0}',
                  ),
                  onTap: () => _toggleComboSound(
                    'combo_${firstZ?.subscriptionId ?? firstR?.subscriptionId ?? 0}_${firstZ?.groupId ?? firstZ?.targetUserId ?? firstR?.groupId ?? firstR?.targetUserId ?? 0}',
                    zones,
                    routes,
                    title,
                  ),
                ),
                SizedBox(width: 6.w),
              ],
              _buildStatusPill(
                label: () {
                  final hasOpen = zones.any(_canOpenZoneMap) || routes.any(_canOpenRouteMap);
                  final allZonesExpired = zones.isNotEmpty && zones.every((z) => z.subscriptionStatus == 'expired');
                  final allRoutesExpired = routes.isNotEmpty && routes.every((r) => r.subscriptionStatus == 'expired');
                  if (allZonesExpired && allRoutesExpired) return 'Plan Expired';
                  final anyPending = zones.any((z) => _resolveZoneDisplayStatus(z).badge == 'Pending') ||
                      routes.any((r) => _resolveRouteDisplayStatus(r).badge == 'Pending');
                  final anyRejected = zones.any((z) => _resolveZoneDisplayStatus(z).badge == 'Rejected') ||
                      routes.any((r) => _resolveRouteDisplayStatus(r).badge == 'Rejected');
                  if (!hasOpen && anyRejected) return 'Rejected';
                  if (hasOpen && (anyPending || anyRejected)) return 'Partial';
                  if (anyPending) return 'Pending';
                  if (!hasOpen) return 'Paused';
                  return 'Active';
                }(),
                bgColor: SafetyA4Colors.primarySoft,
                fgColor: SafetyA4Colors.primary,
              ),
            ],
          ),
          _buildStatusReasonBanner(() {
            final itemStatuses = [
              ...zones.map(_resolveZoneDisplayStatus),
              ...routes.map(_resolveRouteDisplayStatus),
            ];
            if (itemStatuses.isEmpty) {
              return (
                badge: 'Paused',
                message: 'No zones or routes in this Combo',
                bg: SafetyA4Colors.listTileBg,
                fg: SafetyA4Colors.textSecondary,
                icon: Icons.info_outline_rounded,
              );
            }
            if (itemStatuses.length == 1) return itemStatuses.first;
            final activeCount = itemStatuses.where((s) => s.badge == 'Active').length;
            final pendingCount = itemStatuses.where((s) => s.badge == 'Pending').length;
            final rejectedCount = itemStatuses.where((s) => s.badge == 'Rejected').length;
            if (activeCount == itemStatuses.length) {
              return itemStatuses.first;
            }
            if (rejectedCount == itemStatuses.length || (activeCount == 0 && pendingCount == 0 && rejectedCount > 0)) {
              return itemStatuses.firstWhere((s) => s.badge == 'Rejected');
            }
            if (pendingCount == itemStatuses.length) {
              return itemStatuses.firstWhere((s) => s.badge == 'Pending');
            }
            final parts = <String>[
              if (activeCount > 0) '$activeCount active',
              if (pendingCount > 0) '$pendingCount pending',
              if (rejectedCount > 0) '$rejectedCount rejected',
            ];
            return (
              badge: 'Partial',
              message: '$targetName: ${parts.join(' · ')}',
              bg: const Color(0xFFFFF3CD),
              fg: const Color(0xFF975A16),
              icon: Icons.layers_outlined,
            );
          }()),
          SizedBox(height: 10.h),
          ...zones.map((z) => InkWell(
                onTap: () => _handleZoneTap(z),
                borderRadius: BorderRadius.circular(10.r),
                child: Container(
                  margin: EdgeInsets.only(bottom: 6.h),
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.background,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24.w,
                        height: 24.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: SafetyA4Colors.primarySoft,
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text('Z',
                            style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w800,
                                color: SafetyA4Colors.primary)),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(z.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              z.scheduleEnabled
                                  ? '${formatSafeTime12h(z.startTime ?? '09:00')} – ${formatSafeTime12h(z.endTime ?? '18:00')}'
                                  : '24/7 Active',
                              style: TextStyle(
                                  fontSize: 10.5.sp,
                                  color: SafetyA4Colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      if (isCreatedByMe)
                        Switch.adaptive(
                          value: z.isActive,
                          activeTrackColor: SafetyA4Colors.primary,
                          onChanged: (_) => _toggleZone(z),
                        ),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              )),
          ...routes.map((r) => InkWell(
                onTap: () => _handleRouteTap(r),
                borderRadius: BorderRadius.circular(10.r),
                child: Container(
                  margin: EdgeInsets.only(bottom: 6.h),
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.background,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 24.w,
                        height: 24.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFEDD5),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text('R',
                            style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFEA580C))),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w700)),
                            Text(
                              r.scheduleEnabled
                                  ? '${formatSafeTime12h(r.startTime ?? '08:15')} – ${formatSafeTime12h(r.endTime ?? '09:00')}'
                                  : '24/7 Active',
                              style: TextStyle(
                                  fontSize: 10.5.sp,
                                  color: SafetyA4Colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      if (isCreatedByMe)
                        Switch.adaptive(
                          value: r.status == 'active',
                          activeTrackColor: SafetyA4Colors.primary,
                          onChanged: (v) =>
                              _updateRouteStatus(r, v ? 'active' : 'paused'),
                        ),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              )),
          if (!isCreatedByMe &&
              (zones.any((z) => z.isConsentPending) ||
                  routes.any((r) => r.isConsentPending))) ...[
            SizedBox(height: 8.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _respondToComboBundle(
                      zones: zones,
                      routes: routes,
                      action: 'reject',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SafetyA4Colors.danger,
                      side: const BorderSide(color: SafetyA4Colors.danger),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _respondToComboBundle(
                      zones: zones,
                      routes: routes,
                      action: 'accept',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: const Text('Accept'),
                  ),
                ),
              ],
            ),
          ],
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (zones.any(_canOpenZoneMap) || routes.any(_canOpenRouteMap)) {
                      Get.to(
                        () => SafeComboLiveScreen(
                          targetTitle: targetName,
                          initialZoneId: zones.firstWhereOrNull(_canOpenZoneMap)?.id,
                          initialRouteId: routes.firstWhereOrNull(_canOpenRouteMap)?.id,
                        ),
                      );
                    } else if (zones.isNotEmpty) {
                      _handleZoneTap(zones.first);
                    } else if (routes.isNotEmpty) {
                      _handleRouteTap(routes.first);
                    }
                  },
                  icon: const Icon(Icons.map_outlined, size: 16),
                  label: const Text('Live Map'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SafetyA4Colors.primary,
                    side: const BorderSide(color: SafetyA4Colors.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              ),
              if (isCreatedByMe) ...[
                SizedBox(width: 8.w),
                _secondaryActionBtn(
                  icon: Icons.timer_outlined,
                  label: formatNotificationTimer(
                    zones.isNotEmpty
                        ? _zoneTimerMinutes(zones.first)
                        : (routes.isNotEmpty
                            ? _routeTimerMinutes(routes.first)
                            : 5),
                  ),
                  color: SafetyA4Colors.primaryDark,
                  onTap: () => _updateComboAlertTimer(zones, routes, title),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final updated = await Get.to(() => SafeComboView(
                            editingZones: zones,
                            editingRoutes: routes,
                          ));
                      if (updated == true && mounted) {
                        await _loadAll();
                      }
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit Combo'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _respondToComboBundle({
    required List<SafeZoneModel> zones,
    required List<SafeRouteModel> routes,
    required String action,
  }) async {
    try {
      final pendingZones = zones.where((z) => z.isConsentPending).toList();
      final pendingRoutes = routes.where((r) => r.isConsentPending).toList();
      await Future.wait([
        ...pendingZones.map((z) => SafeModuleRepo.respondToSafeZone(z.id, action)),
        ...pendingRoutes.map((r) => SafeModuleRepo.respondToSafeRoute(r.id, action)),
      ]);
      await _loadAll();
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        action == 'accept'
            ? context.l10n.safety_acceptedTitle
            : context.l10n.safety_declinedTitle,
        action == 'accept'
            ? 'Combo schedule accepted and live tracking enabled.'
            : 'Combo schedule declined.',
      );
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError(context.l10n.common_error, e);
      }
    }
  }

  Widget _buildRoutesList() {
    final routes = _standaloneRoutes;
    final createdCount = routes.where((r) => r.isCreatedByMe).length;
    final assignedCount = routes.where((r) => !r.isCreatedByMe).length;
    final pendingCount =
        routes.where((r) => !r.isCreatedByMe && r.isConsentPending).length;

    final q = _searchQuery.toLowerCase();
    final filtered = routes.where((r) {
      if (_roleFilter != 'all' && r.ownershipRole != _roleFilter) return false;
      if (q.isEmpty) return true;
      return r.name.toLowerCase().contains(q) ||
          (r.targetName ?? '').toLowerCase().contains(q) ||
          (r.adminName ?? '').toLowerCase().contains(q) ||
          (r.originName ?? '').toLowerCase().contains(q) ||
          (r.destinationName ?? '').toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        _buildSearchBar(
          hint: 'Search routes by name, member, or destination...',
        ),
        _buildRoleFilterBar(
          allCount: routes.length,
          createdCount: createdCount,
          assignedCount: assignedCount,
          pendingCount: pendingCount,
        ),
        Expanded(
          child: RefreshIndicator(
            color: SafetyA4Colors.primary,
            onRefresh: () => _loadAll(showSkeleton: false),
            child: filtered.isEmpty
                ? _emptyState(
                    icon: Icons.alt_route_rounded,
                    title: _searchQuery.isNotEmpty
                        ? 'No matching routes'
                        : 'No Safe Routes yet',
                    message: _searchQuery.isNotEmpty
                        ? 'Try clearing your search or switching the filter.'
                        : context.l10n.safety_noRoutesForFilter,
                    actionLabel:
                        _searchQuery.isEmpty ? 'Create Safe Route' : null,
                    onAction: _searchQuery.isEmpty ? _openCreateRoute : null,
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 20.h),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => SizedBox(height: 12.h),
                    itemBuilder: (_, i) => _buildRouteCard(filtered[i]),
                  ),
          ),
        ),
      ],
    );
  }

  IconData _routeModeIcon(String mode) {
    switch (mode.toLowerCase()) {
      case 'walking':
        return Icons.directions_walk_rounded;
      case 'bike':
        return Icons.two_wheeler_rounded;
      case 'cycling':
        return Icons.directions_bike_rounded;
      case 'custom':
        return Icons.tune_rounded;
      case 'driving':
      default:
        return Icons.directions_car_rounded;
    }
  }

  String _routeModeLabel(BuildContext context, String mode) {
    switch (mode.toLowerCase()) {
      case 'walking':
        return context.l10n.safeRoute_modeWalking;
      case 'bike':
        return context.l10n.safeRoute_modeBike;
      case 'cycling':
        return context.l10n.safeRoute_modeCycling;
      case 'custom':
        return context.l10n.safeRoute_modeCustom;
      case 'driving':
      default:
        return context.l10n.safeRoute_modeDriving;
    }
  }

  ({String label, Color bg, Color fg}) _routeStatusStyle(
    BuildContext context,
    String status,
  ) {
    switch (status.toLowerCase()) {
      case 'active':
        return (
          label: context.l10n.safety_active,
          bg: const Color(0xFFE3F4EB),
          fg: SafetyA4Colors.success,
        );
      case 'completed':
        return (
          label: context.l10n.safety_statusCompleted,
          bg: SafetyA4Colors.routeSoft,
          fg: SafetyA4Colors.routeBlue,
        );
      case 'cancelled':
        return (
          label: context.l10n.safety_statusCancelled,
          bg: SafetyA4Colors.dangerSoft,
          fg: SafetyA4Colors.danger,
        );
      default:
        return (
          label: status,
          bg: SafetyA4Colors.listTileBg,
          fg: SafetyA4Colors.textSecondary,
        );
    }
  }

  Widget _buildRouteCard(SafeRouteModel r) {
    final isActive = r.status.toLowerCase() == 'active';
    final statusStyle = _routeStatusStyle(context, r.status);
    final targetDisplay = r.targetName ??
        (r.targetType == 'group' ? 'Group' : 'Single Member');
    final originText = (r.originName ?? '').trim().isNotEmpty
        ? r.originName!.trim()
        : '${r.originLat.toStringAsFixed(4)}, ${r.originLng.toStringAsFixed(4)}';
    final destText = (r.destinationName ?? '').trim().isNotEmpty
        ? r.destinationName!.trim()
        : '${r.destinationLat.toStringAsFixed(4)}, ${r.destinationLng.toStringAsFixed(4)}';
    final scheduleLabel =
        r.scheduleEnabled && r.startTime != null && r.endTime != null
            ? '${formatSafeTime12h(r.startTime)} – ${formatSafeTime12h(r.endTime)}'
            : '24/7';

    return Container(
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: !r.isCreatedByMe && r.isConsentPending
              ? const Color(0xFFF3D48A)
              : SafetyA4Colors.border,
        ),
        boxShadow: [
          BoxShadow(
            color: SafetyA4Colors.dark.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18.r),
        child: InkWell(
          borderRadius: BorderRadius.circular(18.r),
          onTap: () => _handleRouteTap(r),
          child: Padding(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Header: Mode Icon + Name + Target/Role + Status
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40.w,
                      height: 40.w,
                      decoration: BoxDecoration(
                        color: isActive
                            ? SafetyA4Colors.routeSoft
                            : SafetyA4Colors.listTileBg,
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                      child: Icon(
                        _routeModeIcon(r.routeMode),
                        size: 20.sp,
                        color: isActive
                            ? SafetyA4Colors.routeBlue
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontFamily: FontFamily.interBold,
                              fontSize: 14.5.sp.clamp(13.5, 16.0),
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          SizedBox(height: 3.h),
                          Row(
                            children: [
                              Icon(
                                r.isCreatedByMe
                                    ? (r.targetType == 'group'
                                        ? Icons.group_outlined
                                        : Icons.person_outline_rounded)
                                    : Icons.admin_panel_settings_outlined,
                                size: 13.sp,
                                color: SafetyA4Colors.textSecondary,
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: Text(
                                  r.isCreatedByMe
                                      ? 'Monitoring: $targetDisplay'
                                      : 'Assigned by ${r.adminName ?? context.l10n.safety_admin}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FontFamily.interMedium,
                                    fontSize: 11.5.sp.clamp(11.0, 12.5),
                                    color: SafetyA4Colors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.w),
                    if (r.isCreatedByMe)
                      Builder(
                        builder: (_) {
                          final rInfo = _resolveRouteDisplayStatus(r);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildStatusPill(
                                label: rInfo.badge,
                                bgColor: rInfo.bg,
                                fgColor: rInfo.fg,
                              ),
                              SizedBox(height: 5.h),
                              _buildSoundTogglePill(
                                isSoundOn: _isRouteSoundOn(r),
                                isBusy: _togglingSoundKeys
                                    .contains('route_${r.id}'),
                                onTap: () => _toggleRouteSound(r),
                              ),
                            ],
                          );
                        },
                      )
                    else
                      _buildConsentStatusPill(r.myConsentStatus),
                  ],
                ),

                _buildStatusReasonBanner(_resolveRouteDisplayStatus(r)),

                SizedBox(height: 10.h),

                // 2. Origin -> Destination & Corridor Specs Box
                Container(
                  width: double.infinity,
                  padding:
                      EdgeInsets.symmetric(horizontal: 11.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.infoTileBg,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: SafetyA4Colors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Origin
                      Row(
                        children: [
                          Container(
                            width: 8.w,
                            height: 8.w,
                            decoration: const BoxDecoration(
                              color: SafetyA4Colors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              originText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 11.8.sp.clamp(11.0, 13.0),
                                color: SafetyA4Colors.textBody,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Padding(
                        padding: EdgeInsets.only(left: 3.5.w),
                        child: Container(
                          width: 1.5,
                          height: 10.h,
                          color: SafetyA4Colors.dragHandle,
                        ),
                      ),
                      // Destination
                      Row(
                        children: [
                          Icon(
                            Icons.location_on_rounded,
                            size: 11.sp,
                            color: SafetyA4Colors.routeBlue,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              destText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 11.8.sp.clamp(11.0, 13.0),
                                fontWeight: FontWeight.w600,
                                color: SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      const Divider(height: 1, color: SafetyA4Colors.divider),
                      SizedBox(height: 7.h),
                      Wrap(
                        spacing: 8.w,
                        runSpacing: 4.h,
                        children: [
                          _specTag(
                            icon: _routeModeIcon(r.routeMode),
                            label: _routeModeLabel(context, r.routeMode),
                          ),
                          _specTag(
                            icon: Icons.swap_horiz_rounded,
                            label: context.l10n
                                .safety_corridorMeters(r.corridorRadiusMeters),
                          ),
                          _specTag(
                            icon: Icons.schedule_rounded,
                            label: scheduleLabel,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 3. Consent Action Banner
                if (!r.isCreatedByMe && r.isConsentPending)
                  _buildConsentBanner(
                    description:
                        'Accept to share your live location along this Safe Route.',
                    onReject: () => _respondToRoute(r, 'reject'),
                    onAccept: () => _respondToRoute(r, 'accept'),
                  ),

                // 4. Management Action Bar
                if (r.isCreatedByMe) ...[
                  SizedBox(height: 10.h),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  SizedBox(height: 8.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (_canOpenRouteMap(r))
                        _primaryMapChip(
                          color: SafetyA4Colors.routeBlue,
                          bgColor: SafetyA4Colors.routeSoft,
                          onTap: () => Get.to(
                            () => SafeLiveTrackScreen(
                              route: r,
                              onEditPressed: () => _openRouteEditWizard(r),
                            ),
                          ),
                        ),
                      _secondaryActionBtn(
                        icon: Icons.timer_outlined,
                        label: formatNotificationTimer(_routeTimerMinutes(r)),
                        color: SafetyA4Colors.primaryDark,
                        onTap: () => _updateRouteAlertTimer(r),
                      ),
                      _secondaryActionBtn(
                        icon: Icons.edit_outlined,
                        label: _resolveRouteDisplayStatus(r).badge == 'Rejected'
                            ? 'Edit & Resend'
                            : context.l10n.common_edit,
                        color: SafetyA4Colors.textPrimary,
                        onTap: () => _openRouteEditWizard(r),
                      ),
                      if (isActive) ...[
                        _secondaryActionBtn(
                          icon: Icons.check_circle_outline_rounded,
                          label: context.l10n.safety_completeBtn,
                          color: SafetyA4Colors.success,
                          onTap: () => _updateRouteStatus(r, 'completed'),
                        ),
                        _secondaryActionBtn(
                          icon: Icons.cancel_outlined,
                          label: context.l10n.common_cancel,
                          color: SafetyA4Colors.danger,
                          onTap: () => _cancelRouteWithConfirm(r),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _specTag({required IconData icon, required String label}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(7.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.sp, color: SafetyA4Colors.textSecondary),
          SizedBox(width: 4.w),
          Text(
            label,
            style: TextStyle(
              fontFamily: FontFamily.interMedium,
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              color: SafetyA4Colors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _primaryMapChip({
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 11.w, vertical: 7.h),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.my_location_rounded, size: 14.sp, color: color),
              SizedBox(width: 5.w),
              Text(
                'Live Map',
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 11.5.sp.clamp(11.0, 12.5),
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _secondaryActionBtn({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: SafetyA4Colors.infoTileBg,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14.sp, color: color),
              SizedBox(width: 4.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 11.5.sp.clamp(11.0, 12.5),
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconActionBtn({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(10.r),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10.r),
          child: Padding(
            padding: EdgeInsets.all(7.w),
            child: Icon(icon, size: 16.sp, color: color),
          ),
        ),
      ),
    );
  }

  String _formatAlertTime(DateTime? dt) {
    if (dt == null) return '';
    return appDayTime(dt, l10n: context.l10n);
  }

  Widget _buildAlertsList() {
    final unreadCount = _alerts.where((a) => !a.isRead).length;
    final filtered = _alertsUnreadOnly
        ? _alerts.where((a) => !a.isRead).toList()
        : _alerts;

    if (_alerts.isEmpty) {
      return _emptyState(
        icon: Icons.notifications_none_rounded,
        title: 'No Alert Logs',
        message: context.l10n.safety_noAlertLogs,
      );
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 4.h),
          child: Row(
            children: [
              _alertFilterPill(
                label: '${context.l10n.safety_filterAll} (${_alerts.length})',
                selected: !_alertsUnreadOnly,
                onTap: () => setState(() => _alertsUnreadOnly = false),
              ),
              SizedBox(width: 8.w),
              _alertFilterPill(
                label: 'Unread ($unreadCount)',
                selected: _alertsUnreadOnly,
                onTap: () => setState(() => _alertsUnreadOnly = true),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: SafetyA4Colors.primary,
            onRefresh: () => _loadAll(showSkeleton: false),
            child: filtered.isEmpty
                ? _emptyState(
                    icon: Icons.mark_email_read_outlined,
                    title: 'All caught up',
                    message: 'You have no unread safety alerts.',
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: EdgeInsets.fromLTRB(14.w, 8.h, 14.w, 16.h),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => SizedBox(height: 9.h),
                    itemBuilder: (_, i) {
                    final a = filtered[i];
                    final isZone = a.alertCategory == 'safe_zone';
                    final isDanger = a.alertType.contains('exit') ||
                        a.alertType.contains('deviation');
                    final timeStr = _formatAlertTime(a.createdAt);
                    return InkWell(
                      onTap: () => _openAlertDetailSheet(a),
                      borderRadius: BorderRadius.circular(18.r),
                      child: Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          color: a.isRead
                              ? SafetyA4Colors.surface
                              : SafetyA4Colors.messageCardBg,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(
                            color: a.isRead
                                ? SafetyA4Colors.border
                                : SafetyA4Colors.messageCardBorder,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  SafetyA4Colors.dark.withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: BoxDecoration(
                                color: isDanger
                                    ? SafetyA4Colors.dangerSoft
                                    : SafetyA4Colors.routeSoft,
                                borderRadius: BorderRadius.circular(11.r),
                              ),
                              child: Icon(
                                isZone
                                    ? Icons.gpp_maybe_outlined
                                    : Icons.alt_route_rounded,
                                size: 19.sp,
                                color: isDanger
                                    ? SafetyA4Colors.danger
                                    : SafetyA4Colors.routeBlue,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          isZone
                                              ? context.l10n.safeZone_alertTitle
                                              : context
                                                  .l10n.safeRoute_alertTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5.sp.clamp(11.5, 13.5),
                                            color: isDanger
                                                ? SafetyA4Colors.danger
                                                : SafetyA4Colors.routeBlue,
                                          ),
                                        ),
                                      ),
                                      if (timeStr.isNotEmpty) ...[
                                        SizedBox(width: 6.w),
                                        Text(
                                          timeStr,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interMedium,
                                            fontSize: 10.5.sp.clamp(9.5, 11.5),
                                            color: SafetyA4Colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                      if (!a.isRead) ...[
                                        SizedBox(width: 6.w),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 7.w,
                                            vertical: 2.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: SafetyA4Colors.dangerSoft,
                                            borderRadius:
                                                BorderRadius.circular(20.r),
                                          ),
                                          child: Text(
                                            context.l10n.safety_unreadCaps,
                                            style: TextStyle(
                                              fontSize: 9.sp,
                                              fontFamily: FontFamily.interBold,
                                              color: SafetyA4Colors.danger,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  SizedBox(height: 4.h),
                                  Text(
                                    a.message,
                                    style: TextStyle(
                                      fontSize: 12.sp.clamp(11.0, 13.0),
                                      height: 1.35,
                                      color: SafetyA4Colors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 7.h),
                                  Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.w,
                                      vertical: 4.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: SafetyA4Colors.background,
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 12.sp,
                                          color: SafetyA4Colors.textSecondary,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          '${a.latitude.toStringAsFixed(4)}, ${a.longitude.toStringAsFixed(4)}',
                                          style: TextStyle(
                                            fontSize: 10.5.sp,
                                            fontFamily:
                                                FontFamily.interSemiBold,
                                            fontWeight: FontWeight.w600,
                                            color: SafetyA4Colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
        ),
      ],
    );
  }

  Widget _alertFilterPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: FontFamily.interSemiBold,
            fontSize: 11.sp.clamp(10.5, 12.0),
            fontWeight: FontWeight.w600,
            color:
                selected ? SafetyA4Colors.primary : SafetyA4Colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
