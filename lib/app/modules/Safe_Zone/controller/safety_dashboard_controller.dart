import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:get/get.dart';

class SafeQuotaCheckResult {
  final bool hasEntitlement;
  final bool isTrial;
  final String? blockingReason;
  final String summaryText;
  final int? maxZones;
  final int usedZones;
  final int? maxRoutes;
  final int usedRoutes;
  final int? maxMonitors;
  final int usedMonitors;
  final int? maxSeats;
  final int remainingSeats;

  const SafeQuotaCheckResult({
    required this.hasEntitlement,
    this.isTrial = false,
    this.blockingReason,
    required this.summaryText,
    this.maxZones,
    this.usedZones = 0,
    this.maxRoutes,
    this.usedRoutes = 0,
    this.maxMonitors,
    this.usedMonitors = 0,
    this.maxSeats,
    this.remainingSeats = 0,
  });

  bool get isBlocked => blockingReason != null && blockingReason!.isNotEmpty;
}

class SafetyAlert {
  final int? id;
  final String type;
  final String desc;
  final String location;
  final String time;
  final bool isZone;
  final double? latitude;
  final double? longitude;
  final bool isRead;

  SafetyAlert({
    this.id,
    required this.type,
    required this.desc,
    required this.location,
    required this.time,
    required this.isZone,
    this.latitude,
    this.longitude,
    this.isRead = false,
  });
}

class SafetyDashboardController extends GetxController {
  final RxInt safeNowCount = 0.obs;
  final RxInt alertsCount = 0.obs;
  final RxBool isLoading = false.obs;

  final RxList<SafetyAlert> recentAlerts = <SafetyAlert>[].obs;
  final RxList<SafeZoneModel> activeZones = <SafeZoneModel>[].obs;
  final RxList<SafeRouteModel> activeRoutes = <SafeRouteModel>[].obs;
  final RxList<SafeZoneModel> pendingZones = <SafeZoneModel>[].obs;
  final RxList<SafeRouteModel> pendingRoutes = <SafeRouteModel>[].obs;
  final RxList<SafeSubscriptionModel> subscriptions = <SafeSubscriptionModel>[].obs;
  final RxList<dynamic> trials = <dynamic>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadDashboardData();
  }

  Future<void> loadDashboardData() async {
    try {
      isLoading.value = true;
      final results = await Future.wait([
        SafeModuleRepo.getAlerts().catchError((_) => <SafeAlertModel>[]),
        SafeModuleRepo.getSafeZones().catchError((_) => <SafeZoneModel>[]),
        SafeModuleRepo.getSafeRoutes().catchError((_) => <SafeRouteModel>[]),
        SafeModuleRepo.getMySubscriptions().catchError(
          (_) => (owned: <SafeSubscriptionModel>[], trials: <dynamic>[]),
        ),
      ]);

      final alerts = results[0] as List<SafeAlertModel>;
      final zones = results[1] as List<SafeZoneModel>;
      final routes = results[2] as List<SafeRouteModel>;
      final subs = results[3] as ({List<SafeSubscriptionModel> owned, List<dynamic> trials});

      activeZones.assignAll(zones.where((z) => z.isActive));
      activeRoutes.assignAll(routes.where((r) => r.status == 'active'));
      pendingZones.assignAll(
        zones.where((z) => !z.isCreatedByMe && z.isConsentPending && z.isActive),
      );
      pendingRoutes.assignAll(
        routes.where(
          (r) => !r.isCreatedByMe && r.isConsentPending && r.status == 'active',
        ),
      );
      SafeModuleRepo.syncPendingMarkerFromLists(zones, routes);
      subscriptions.assignAll(subs.owned);
      trials.assignAll(subs.trials);

      safeNowCount.value = activeZones.length + activeRoutes.length;
      alertsCount.value = alerts.where((a) => !a.isRead).length;

      recentAlerts.assignAll(alerts.map(_mapAlertModel));
    } catch (e) {
      AppLog.e('SafetyDashboard loadDashboardData error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  SafetyAlert _mapAlertModel(SafeAlertModel m) {
    final isZone = m.alertCategory == 'safe_zone';
    final timeStr = m.createdAt != null ? appTime(m.createdAt!.toLocal()) : '';
    final locText = m.distanceMeters != null
        ? '${m.latitude.toStringAsFixed(4)}, ${m.longitude.toStringAsFixed(4)} (${m.distanceMeters!.round()} m)'
        : '${m.latitude.toStringAsFixed(4)}, ${m.longitude.toStringAsFixed(4)}';
    return SafetyAlert(
      id: m.id,
      type: isZone ? appL10n.safeZone_alertTitle : appL10n.safeRoute_alertTitle,
      desc: m.message,
      location: locText,
      time: timeStr,
      isZone: isZone,
      latitude: m.latitude,
      longitude: m.longitude,
      isRead: m.isRead,
    );
  }

  Future<void> markAlertAsRead(int? alertId) async {
    if (alertId == null) return;
    try {
      await SafeModuleRepo.markAlertRead(alertId);
      await loadDashboardData();
    } catch (e) {
      AppLog.e('markAlertAsRead error: $e');
    }
  }

  void onIncomingSocketAlert(Map<String, dynamic> payload) {
    final data = (payload['data'] as Map<String, dynamic>?) ?? payload;
    final model = SafeAlertModel.fromJson(data);
    recentAlerts.insert(0, _mapAlertModel(model));
    alertsCount.value += 1;
  }

  Future<void> respondToZone(SafeZoneModel zone, String action) async {
    await SafeModuleRepo.respondToSafeZone(zone.id, action);
    await loadDashboardData();
  }

  Future<void> respondToRoute(SafeRouteModel route, String action) async {
    await SafeModuleRepo.respondToSafeRoute(route.id, action);
    await loadDashboardData();
  }

  bool hasActiveFeaturePlan(String featureType) {
    return subscriptions.any((s) => s.featureType == featureType && s.isActive);
  }

  SafeQuotaCheckResult checkPlanQuota({
    required String featureType, // 'safe_zone' | 'safe_route' | 'combo'
    required String planType, // 'single' | 'group'
    int? groupId,
    int extraZones = 0,
    int extraRoutes = 0,
    int selectedMembersCount = 0,
    bool isEditing = false,
  }) {
    final matchingSubs = subscriptions
        .where((s) =>
            s.isActive &&
            s.featureType == featureType &&
            s.planType == planType)
        .toList();

    SafeSubscriptionModel? sub;
    if (matchingSubs.isNotEmpty) {
      if (planType == 'group' && groupId != null) {
        sub = matchingSubs.firstWhereOrNull((s) => s.groupId == groupId) ??
            matchingSubs.firstWhereOrNull((s) => s.groupId == null) ??
            matchingSubs.first;
      } else {
        sub = matchingSubs.first;
      }
    }

    if (sub != null) {
      if (featureType == 'combo') {
        final maxZ = sub.maxZones ?? sub.maxMonitors;
        final maxR = sub.maxRoutes ?? sub.maxMonitors;
        final usedZ = sub.zonesUsed;
        final usedR = sub.routesUsed;
        String? block;

        if (!isEditing && extraZones > 0 && maxZ != null && (usedZ + extraZones) > maxZ) {
          block =
              'Your Combo plan allows up to $maxZ active Zone${maxZ == 1 ? '' : 's'} ($usedZ/$maxZ used). Pause/delete an existing one or upgrade your plan.';
        } else if (!isEditing && extraRoutes > 0 && maxR != null && (usedR + extraRoutes) > maxR) {
          block =
              'Your Combo plan allows up to $maxR active Route${maxR == 1 ? '' : 's'} ($usedR/$maxR used). Pause/delete an existing one or upgrade your plan.';
        } else if (!isEditing &&
            extraZones == 0 &&
            extraRoutes == 0 &&
            maxZ != null &&
            usedZ >= maxZ &&
            maxR != null &&
            usedR >= maxR) {
          block =
              'Your Combo plan limit is reached ($usedZ/$maxZ Zones, $usedR/$maxR Routes used).';
        } else if (planType == 'group' &&
            selectedMembersCount > 0 &&
            selectedMembersCount > sub.purchasedSeats) {
          block =
              'Seat limit exceeded: your plan covers ${sub.purchasedSeats} seat(s), but $selectedMembersCount member(s) are selected.';
        }

        return SafeQuotaCheckResult(
          hasEntitlement: true,
          blockingReason: block,
          summaryText:
              'Zones: $usedZ/${maxZ?.toString() ?? '∞'} · Routes: $usedR/${maxR?.toString() ?? '∞'}${planType == 'group' ? ' · ${sub.purchasedSeats} seats' : ''}',
          maxZones: maxZ,
          usedZones: usedZ,
          maxRoutes: maxR,
          usedRoutes: usedR,
          maxSeats: sub.purchasedSeats,
          remainingSeats: sub.seatsRemaining,
        );
      }

      final maxM = sub.maxMonitors;
      final usedM = sub.activeMonitorsCount;
      final label = featureType == 'safe_route' ? 'Safe Route' : 'Safe Zone';
      String? block;
      if (!isEditing && maxM != null && usedM >= maxM) {
        block =
            'Your ${sub.planType} plan allows up to $maxM active $label${maxM == 1 ? '' : 's'} ($usedM/$maxM used). Deactivate an existing one or upgrade your plan.';
      } else if (planType == 'group' &&
          selectedMembersCount > 0 &&
          selectedMembersCount > sub.purchasedSeats) {
        block =
            'Seat limit exceeded: your plan covers ${sub.purchasedSeats} seat(s), but $selectedMembersCount member(s) are selected.';
      }
      return SafeQuotaCheckResult(
        hasEntitlement: true,
        blockingReason: block,
        summaryText:
            '${maxM != null ? '$usedM/$maxM $label(s) used' : 'Unlimited $label(s)'}${planType == 'group' ? ' · ${sub.purchasedSeats} seats' : ''}',
        maxMonitors: maxM,
        usedMonitors: usedM,
        maxSeats: sub.purchasedSeats,
        remainingSeats: sub.seatsRemaining,
      );
    }

    if (featureType == 'combo') {
      final typeLabel = planType == 'group' ? 'Group' : 'Single';
      return SafeQuotaCheckResult(
        hasEntitlement: false,
        blockingReason:
            'No active $typeLabel Combo plan found. Please purchase a $typeLabel Combo plan first.',
        summaryText: 'No active $typeLabel Combo plan',
      );
    }

    final hasActiveTrial = trials.any((t) {
      if (t is! Map) return false;
      final ft = (t['featureType'] ?? '').toString();
      final st = (t['status'] ?? '').toString();
      return ft == featureType && st == 'active';
    });

    final label = featureType == 'safe_route' ? 'Safe Route' : 'Safe Zone';
    if (hasActiveTrial) {
      final usedTrial = featureType == 'safe_zone'
          ? activeZones.where((z) => z.subscriptionId == 0).length
          : activeRoutes.where((r) => r.subscriptionId == 0).length;
      String? block;
      if (!isEditing && usedTrial >= 1) {
        block =
            'Free trial allows 1 active $label ($usedTrial/1 used). Upgrade to a paid plan for more.';
      } else if (planType == 'group' && selectedMembersCount > 1) {
        block =
            'Free trial allows monitoring 1 member total. Upgrade to a Group plan for multiple members.';
      }
      return SafeQuotaCheckResult(
        hasEntitlement: true,
        isTrial: true,
        blockingReason: block,
        summaryText: 'Free Trial: $usedTrial/1 $label · 1 member max',
        maxMonitors: 1,
        usedMonitors: usedTrial,
        maxSeats: 1,
        remainingSeats: usedTrial >= 1 ? 0 : 1,
      );
    }

    final typeLabel = planType == 'group' ? 'Group' : 'Single';
    return SafeQuotaCheckResult(
      hasEntitlement: false,
      blockingReason:
          'Plan Required: Activate a $typeLabel $label plan or Free Trial to continue.',
      summaryText: 'No active $typeLabel $label plan',
    );
  }
}
