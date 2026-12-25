import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Data/Services/notification_marker_service.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:get/get.dart';

class SafeModuleRepo {
  // ── Plans, Checkout & Subscriptions ───────────────────────────────────────
  static Future<List<SafePlanModel>> getPlans({
    String? featureType,
    String? planType,
    String? currency,
  }) async {
    final query = <String, dynamic>{};
    if (featureType != null) query['featureType'] = featureType;
    if (planType != null) query['planType'] = planType;
    if (currency != null) query['currency'] = currency;

    final response = await HttpUtil().get('/safe/plans', data: query);
    final rawList = (response['data'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(SafePlanModel.fromJson)
        .toList();
  }

  static Future<SafeOrderSummaryModel> getOrderSummary({
    required int planId,
    int purchasedSeats = 1,
    String? couponCode,
    String orderPurpose = 'new_subscription',
  }) async {
    final response = await HttpUtil().Authpost(
      '/safe/orders/summary',
      data: {
        'planId': planId,
        'purchasedSeats': purchasedSeats,
        'orderPurpose': orderPurpose,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return SafeOrderSummaryModel.fromJson(data);
  }

  static Future<Map<String, dynamic>> createOrder({
    required int planId,
    int? groupId,
    int purchasedSeats = 1,
    String? couponCode,
    String orderPurpose = 'new_subscription',
    int? subscriptionId,
  }) async {
    final response = await HttpUtil().Authpost(
      '/safe/payment/create-order',
      data: {
        'planId': planId,
        if (groupId != null) 'groupId': groupId,
        'purchasedSeats': purchasedSeats,
        'orderPurpose': orderPurpose,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim(),
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await HttpUtil().Authpost(
      '/safe/payment/verify',
      data: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> startTrial({
    required String featureType,
    int? groupId,
  }) async {
    final response = await HttpUtil().Authpost(
      '/safe/trial/start',
      data: {
        'featureType': featureType,
        if (groupId != null) 'groupId': groupId,
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<({List<SafeSubscriptionModel> owned, List<dynamic> trials})> getMySubscriptions() async {
    final response = await HttpUtil().get('/safe/subscriptions/my');
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final rawOwned = (data['myOwnedSubscriptions'] as List?) ?? const [];
    final owned = rawOwned
        .whereType<Map<String, dynamic>>()
        .map(SafeSubscriptionModel.fromJson)
        .toList();
    final trials = (data['trials'] as List?) ?? const [];
    return (owned: owned, trials: trials);
  }

  // ── Safe Zones ────────────────────────────────────────────────────────────
  static Future<SafeZoneModel> createSafeZone(Map<String, dynamic> payload) async {
    final response = await HttpUtil().Authpost('/safe-zones', data: payload);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return SafeZoneModel.fromJson(data);
  }

  static Future<List<SafeZoneModel>> getSafeZones() async {
    final response = await HttpUtil().get('/safe-zones');
    final rawList = (response['data'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(SafeZoneModel.fromJson)
        .toList();
  }

  static Future<SafeZoneModel> updateSafeZone(int id, Map<String, dynamic> payload) async {
    final response = await HttpUtil().Authpatch('/safe-zones/$id', data: payload);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return SafeZoneModel.fromJson(data);
  }

  static Future<void> deleteSafeZone(int id) async {
    await HttpUtil().Authdelete('/safe-zones/$id');
  }

  // ── Safe Routes ───────────────────────────────────────────────────────────
  static Future<SafeRouteModel> createSafeRoute(Map<String, dynamic> payload) async {
    final response = await HttpUtil().Authpost('/safe-routes', data: payload);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return SafeRouteModel.fromJson(data);
  }

  static Future<List<SafeRouteModel>> getSafeRoutes() async {
    final response = await HttpUtil().get('/safe-routes');
    final rawList = (response['data'] as List?) ?? const [];
    return rawList
        .whereType<Map<String, dynamic>>()
        .map(SafeRouteModel.fromJson)
        .toList();
  }

  static Future<SafeRouteModel> updateSafeRoute(int id, Map<String, dynamic> payload) async {
    final response = await HttpUtil().Authpatch('/safe-routes/$id', data: payload);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return SafeRouteModel.fromJson(data);
  }

  // ── Alerts ────────────────────────────────────────────────────────────────
  static Future<List<SafeAlertModel>> getAlerts({
    String? category,
    bool unreadOnly = false,
  }) async {
    final query = <String, dynamic>{};
    if (category != null) query['category'] = category;
    if (unreadOnly) query['unreadOnly'] = 'true';

    final response = await HttpUtil().get('/safe/alerts', data: query);
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final rawAlerts = (data['alerts'] as List?) ?? const [];
    return rawAlerts
        .whereType<Map<String, dynamic>>()
        .map(SafeAlertModel.fromJson)
        .toList();
  }

  static Future<void> markAlertRead(int alertId) async {
    await HttpUtil().Authpatch('/safe/alerts/$alertId/read', data: {});
  }

  static Future<Map<String, dynamic>> sendManualAlert({
    required bool isZone,
    required int id,
    int? targetUserId,
  }) async {
    final path = isZone ? '/safe-zones/$id/manual-alert' : '/safe-routes/$id/manual-alert';
    final response = await HttpUtil().Authpost(
      path,
      data: {
        if (targetUserId != null) 'targetUserId': targetUserId,
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> triggerSos({
    required bool isZone,
    required int id,
    double? latitude,
    double? longitude,
  }) async {
    final path = isZone ? '/safe-zones/$id/sos' : '/safe-routes/$id/sos';
    final response = await HttpUtil().Authpost(
      path,
      data: {
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> markReachedSafely({
    required bool isZone,
    required int id,
    double? latitude,
    double? longitude,
  }) async {
    final path = isZone ? '/safe-zones/$id/reached' : '/safe-routes/$id/reached';
    final response = await HttpUtil().Authpost(
      path,
      data: {
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> getMonitorSummary({
    required bool isZone,
    required int id,
  }) async {
    final path = isZone ? '/safe-zones/$id/summary' : '/safe-routes/$id/summary';
    final response = await HttpUtil().get(path);
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<({List<SafeTargetGroupModel> groups, List<SafeTargetMemberModel> members})>
      getMonitorTargets() async {
    final response = await HttpUtil().get('/safe/targets');
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final rawGroups = (data['groups'] as List?) ?? const [];
    final rawMembers = (data['members'] as List?) ?? const [];
    return (
      groups: rawGroups.whereType<Map<String, dynamic>>().map(SafeTargetGroupModel.fromJson).toList(),
      members: rawMembers.whereType<Map<String, dynamic>>().map(SafeTargetMemberModel.fromJson).toList(),
    );
  }

  static Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    final response = await HttpUtil().get('/safe/places/search', data: {'q': query.trim()});
    final rawList = (response['data'] as List?) ?? const [];
    return rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<List<Map<String, dynamic>>> getDirections({
    required double originLat,
    required double originLng,
    required double destinationLat,
    required double destinationLng,
    String mode = 'driving',
  }) async {
    final response = await HttpUtil().get('/safe/routes/directions', data: {
      'originLat': originLat,
      'originLng': originLng,
      'destinationLat': destinationLat,
      'destinationLng': destinationLng,
      'mode': mode,
    });
    final rawList = (response['data'] as List?) ?? const [];
    return rawList.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<Map<String, dynamic>> getSafeZoneById(int id) async {
    final response = await HttpUtil().get('/safe-zones/$id');
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> getSafeRouteById(int id) async {
    final response = await HttpUtil().get('/safe-routes/$id');
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static void syncPendingMarkerFromLists(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes,
  ) {
    final bool hasPending = zones.any(
          (z) => !z.isCreatedByMe && z.isConsentPending && z.isActive,
        ) ||
        routes.any(
          (r) =>
              !r.isCreatedByMe &&
              r.isConsentPending &&
              r.status == 'active',
        );
    NotificationMarkerService.instance.setSafeZoneMarker(hasPending);
  }

  static Future<Map<String, dynamic>> respondToSafeZone(int id, String action) async {
    final response = await HttpUtil().Authpost(
      '/safe-zones/$id/respond',
      data: {'action': action},
    );
    if (Get.isRegistered<SocketService>()) {
      SocketService.instance.requestNotificationMarkers();
    }
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> respondToSafeRoute(int id, String action) async {
    final response = await HttpUtil().Authpost(
      '/safe-routes/$id/respond',
      data: {'action': action},
    );
    if (Get.isRegistered<SocketService>()) {
      SocketService.instance.requestNotificationMarkers();
    }
    return Map<String, dynamic>.from((response['data'] as Map?) ?? const {});
  }
}
