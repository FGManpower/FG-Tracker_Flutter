import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:get/get.dart';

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
}
