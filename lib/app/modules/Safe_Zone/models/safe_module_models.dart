import 'package:geocoding/geocoding.dart';

class SafePlanModel {
  final int id;
  final String name;
  final String? description;
  final String featureType; // 'safe_zone' | 'safe_route'
  final String planType; // 'single' | 'group'
  final String billingInterval;
  final int durationMonths;
  final int? durationDays;
  final double pricePerMember;
  final String currency;
  final int minMembers;
  final int? maxMembers;
  final int? maxMonitors;
  final int? maxZones;
  final int? maxRoutes;
  final List<String> features;

  int? get effectiveMaxCreations => featureType == 'safe_route'
      ? (maxRoutes ?? maxMonitors)
      : (maxZones ?? maxMonitors);

  SafePlanModel({
    required this.id,
    required this.name,
    this.description,
    required this.featureType,
    required this.planType,
    required this.billingInterval,
    required this.durationMonths,
    this.durationDays,
    required this.pricePerMember,
    required this.currency,
    required this.minMembers,
    this.maxMembers,
    this.maxMonitors,
    this.maxZones,
    this.maxRoutes,
    this.features = const [],
  });

  factory SafePlanModel.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final List<String> parsedFeatures = rawFeatures is List
        ? rawFeatures.map((e) => e.toString()).toList()
        : const [];
    return SafePlanModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      description: json['description']?.toString(),
      featureType: (json['featureType'] ?? 'safe_zone').toString(),
      planType: (json['planType'] ?? 'single').toString(),
      billingInterval: (json['billingInterval'] ?? 'monthly').toString(),
      durationMonths: (json['durationMonths'] as num?)?.toInt() ?? 1,
      durationDays: (json['durationDays'] as num?)?.toInt(),
      pricePerMember: double.tryParse(json['pricePerMember']?.toString() ?? '0') ?? 0.0,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
      minMembers: (json['minMembers'] as num?)?.toInt() ?? 1,
      maxMembers: (json['maxMembers'] as num?)?.toInt(),
      maxMonitors: (json['maxMonitors'] as num?)?.toInt(),
      maxZones: (json['maxZones'] as num?)?.toInt(),
      maxRoutes: (json['maxRoutes'] as num?)?.toInt(),
      features: parsedFeatures,
    );
  }

  SafePlanModel copyWithPrice({
    required double pricePerMember,
    required String currency,
  }) {
    return SafePlanModel(
      id: id,
      name: name,
      description: description,
      featureType: featureType,
      planType: planType,
      billingInterval: billingInterval,
      durationMonths: durationMonths,
      durationDays: durationDays,
      pricePerMember: pricePerMember,
      currency: currency,
      minMembers: minMembers,
      maxMembers: maxMembers,
      maxMonitors: maxMonitors,
      maxZones: maxZones,
      maxRoutes: maxRoutes,
      features: features,
    );
  }
}

class SafeOrderSummaryModel {
  final SafePlanModel plan;
  final String orderPurpose;
  final int purchasedSeats;
  final double subtotal;
  final double discountAmount;
  final double gstPercent;
  final double gstAmount;
  final double finalAmount;
  final String currency;

  SafeOrderSummaryModel({
    required this.plan,
    required this.orderPurpose,
    required this.purchasedSeats,
    required this.subtotal,
    required this.discountAmount,
    required this.gstPercent,
    required this.gstAmount,
    required this.finalAmount,
    required this.currency,
  });

  factory SafeOrderSummaryModel.fromJson(Map<String, dynamic> json) {
    return SafeOrderSummaryModel(
      plan: SafePlanModel.fromJson((json['plan'] as Map<String, dynamic>?) ?? const {}),
      orderPurpose: (json['orderPurpose'] ?? 'new_subscription').toString(),
      purchasedSeats: (json['purchasedSeats'] as num?)?.toInt() ?? 1,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      gstPercent: (json['gstPercent'] as num?)?.toDouble() ?? 0.0,
      gstAmount: (json['gstAmount'] as num?)?.toDouble() ?? 0.0,
      finalAmount: (json['finalAmount'] as num?)?.toDouble() ?? 0.0,
      currency: (json['currency'] ?? 'INR').toString().toUpperCase(),
    );
  }
}

class SafeSubscriptionModel {
  final int id;
  final int planId;
  final String featureType;
  final String planType;
  final int? groupId;
  final int purchasedSeats;
  final String status;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final String? planName;
  final int activeMonitorsCount;
  final int zonesUsed;
  final int routesUsed;
  final int? maxMonitors;
  final int? maxZones;
  final int? maxRoutes;
  final int? monitorsRemaining;
  final int seatsUsed;
  final int seatsRemaining;
  final int daysRemaining;
  final String? quotaSummary;

  SafeSubscriptionModel({
    required this.id,
    required this.planId,
    required this.featureType,
    required this.planType,
    this.groupId,
    required this.purchasedSeats,
    required this.status,
    this.startsAt,
    this.expiresAt,
    this.planName,
    this.activeMonitorsCount = 0,
    this.zonesUsed = 0,
    this.routesUsed = 0,
    this.maxMonitors,
    this.maxZones,
    this.maxRoutes,
    this.monitorsRemaining,
    this.seatsUsed = 0,
    this.seatsRemaining = 0,
    this.daysRemaining = 0,
    this.quotaSummary,
  });

  bool get isActive =>
      status == 'active' && expiresAt != null && expiresAt!.isAfter(DateTime.now());

  factory SafeSubscriptionModel.fromJson(Map<String, dynamic> json) {
    final planMap = json['plan'] is Map ? Map<String, dynamic>.from(json['plan'] as Map) : null;
    final purchased = (json['purchasedSeats'] as num?)?.toInt() ?? 1;
    final used = (json['seatsUsed'] as num?)?.toInt() ?? 0;
    return SafeSubscriptionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      planId: (json['planId'] as num?)?.toInt() ?? 0,
      featureType: (json['featureType'] ?? 'safe_zone').toString(),
      planType: (json['planType'] ?? 'single').toString(),
      groupId: (json['groupId'] as num?)?.toInt(),
      purchasedSeats: purchased,
      status: (json['status'] ?? 'pending').toString(),
      startsAt: json['startsAt'] != null ? DateTime.tryParse(json['startsAt'].toString()) : null,
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'].toString()) : null,
      planName: (json['planName'] ?? planMap?['name'])?.toString(),
      activeMonitorsCount: (json['activeMonitorsCount'] as num?)?.toInt() ?? 0,
      zonesUsed: (json['zonesUsed'] as num?)?.toInt() ?? 0,
      routesUsed: (json['routesUsed'] as num?)?.toInt() ?? 0,
      maxMonitors: (json['maxMonitors'] as num?)?.toInt() ?? (planMap?['maxMonitors'] as num?)?.toInt(),
      maxZones: (json['maxZones'] as num?)?.toInt() ?? (planMap?['maxZones'] as num?)?.toInt(),
      maxRoutes: (json['maxRoutes'] as num?)?.toInt() ?? (planMap?['maxRoutes'] as num?)?.toInt(),
      monitorsRemaining: (json['monitorsRemaining'] as num?)?.toInt(),
      seatsUsed: used,
      seatsRemaining: (json['seatsRemaining'] as num?)?.toInt() ?? (purchased - used).clamp(0, purchased),
      daysRemaining: (json['daysRemaining'] as num?)?.toInt() ?? 0,
      quotaSummary: json['quotaSummary']?.toString(),
    );
  }
}

class SafeZoneModel {
  final int id;
  final int adminUserId;
  final int subscriptionId;
  final String targetType;
  final int? groupId;
  final int? targetUserId;
  final String name;
  final String zoneShape; // 'circle' | 'polygon'
  final double? centerLat;
  final double? centerLng;
  final int? radiusMeters;
  final List<Map<String, double>>? polygonCoords;
  final bool scheduleEnabled;
  final String? startTime;
  final String? endTime;
  final List<int>? activeDays;
  final String timezone;
  final int notificationTimerMinutes;
  final bool notificationSoundEnabled;
  final bool isActive;
  final bool isCombo;
  final String? subscriptionStatus;
  final String ownershipRole; // 'created_by_me' | 'assigned_to_me'
  final String consentStatus; // 'pending' | 'accepted' | 'rejected'
  final String myConsentStatus; // 'pending' | 'accepted' | 'rejected'
  final int acceptedCount;
  final int pendingCount;
  final int rejectedCount;
  final List<String> rejectedNames;
  final List<String> pendingNames;
  final String? adminName;
  final String? targetName;

  bool get isCreatedByMe => ownershipRole == 'created_by_me';
  bool get isConsentPending => myConsentStatus == 'pending';

  SafeZoneModel({
    required this.id,
    required this.adminUserId,
    required this.subscriptionId,
    required this.targetType,
    this.groupId,
    this.targetUserId,
    required this.name,
    required this.zoneShape,
    this.centerLat,
    this.centerLng,
    this.radiusMeters,
    this.polygonCoords,
    this.scheduleEnabled = false,
    this.startTime,
    this.endTime,
    this.activeDays,
    this.timezone = 'Asia/Kolkata',
    this.notificationTimerMinutes = 5,
    this.notificationSoundEnabled = true,
    this.isActive = true,
    this.isCombo = false,
    this.subscriptionStatus,
    this.ownershipRole = 'created_by_me',
    this.consentStatus = 'accepted',
    this.myConsentStatus = 'accepted',
    this.acceptedCount = 0,
    this.pendingCount = 0,
    this.rejectedCount = 0,
    this.rejectedNames = const [],
    this.pendingNames = const [],
    this.adminName,
    this.targetName,
  });

  factory SafeZoneModel.fromJson(Map<String, dynamic> json) {
    List<Map<String, double>>? poly;
    if (json['polygonCoords'] is List) {
      poly = (json['polygonCoords'] as List)
          .whereType<Map>()
          .map((e) => {
                'lat': double.tryParse(e['lat']?.toString() ?? '0') ?? 0.0,
                'lng': double.tryParse(e['lng']?.toString() ?? '0') ?? 0.0,
              })
          .toList();
    }
    List<int>? days;
    if (json['activeDays'] is List) {
      days = (json['activeDays'] as List).map((e) => int.tryParse(e.toString()) ?? 0).toList();
    }

    return SafeZoneModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      adminUserId: (json['adminUserId'] as num?)?.toInt() ?? 0,
      subscriptionId: (json['subscriptionId'] as num?)?.toInt() ?? 0,
      targetType: (json['targetType'] ?? 'single').toString(),
      groupId: (json['groupId'] as num?)?.toInt(),
      targetUserId: (json['targetUserId'] as num?)?.toInt(),
      name: (json['name'] ?? '').toString(),
      zoneShape: (json['zoneShape'] ?? 'circle').toString(),
      centerLat: double.tryParse(json['centerLat']?.toString() ?? ''),
      centerLng: double.tryParse(json['centerLng']?.toString() ?? ''),
      radiusMeters: (json['radiusMeters'] as num?)?.toInt(),
      polygonCoords: poly,
      scheduleEnabled: json['scheduleEnabled'] == true,
      startTime: json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      activeDays: days,
      timezone: (json['timezone'] ?? 'Asia/Kolkata').toString(),
      notificationTimerMinutes: (json['notificationTimerMinutes'] as num?)?.toInt() ?? 5,
      notificationSoundEnabled: json['notificationSoundEnabled'] == null
          ? true
          : (json['notificationSoundEnabled'] == true ||
              json['notificationSoundEnabled'] == 1),
      isActive: json['isActive'] != false,
      isCombo: json['isCombo'] == true,
      subscriptionStatus: json['subscriptionStatus']?.toString(),
      ownershipRole: (json['ownershipRole'] ?? 'created_by_me').toString(),
      consentStatus: (json['consentStatus'] ?? 'accepted').toString(),
      myConsentStatus: (json['myConsentStatus'] ?? json['consentStatus'] ?? 'accepted').toString(),
      acceptedCount: (json['acceptedCount'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      rejectedCount: (json['rejectedCount'] as num?)?.toInt() ?? 0,
      rejectedNames: (json['rejectedNames'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      pendingNames: (json['pendingNames'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      adminName: json['adminName']?.toString(),
      targetName: json['targetName']?.toString(),
    );
  }
}

class SafeRouteModel {
  final int id;
  final int adminUserId;
  final int subscriptionId;
  final String targetType;
  final int? groupId;
  final int? targetUserId;
  final String name;
  final String? originName;
  final double originLat;
  final double originLng;
  final String? destinationName;
  final double destinationLat;
  final double destinationLng;
  final String? encodedPolyline;
  final int corridorRadiusMeters;
  final String routeMode;
  final bool scheduleEnabled;
  final String? startTime;
  final String? endTime;
  final List<int>? activeDays;
  final int notificationTimerMinutes;
  final bool notificationSoundEnabled;
  final String status;
  final bool isCombo;
  final String? subscriptionStatus;
  final String ownershipRole; // 'created_by_me' | 'assigned_to_me'
  final String consentStatus; // 'pending' | 'accepted' | 'rejected'
  final String myConsentStatus; // 'pending' | 'accepted' | 'rejected'
  final int acceptedCount;
  final int pendingCount;
  final int rejectedCount;
  final List<String> rejectedNames;
  final List<String> pendingNames;
  final String? adminName;
  final String? targetName;

  bool get isCreatedByMe => ownershipRole == 'created_by_me';
  bool get isConsentPending => myConsentStatus == 'pending';

  SafeRouteModel({
    required this.id,
    required this.adminUserId,
    required this.subscriptionId,
    required this.targetType,
    this.groupId,
    this.targetUserId,
    required this.name,
    this.originName,
    required this.originLat,
    required this.originLng,
    this.destinationName,
    required this.destinationLat,
    required this.destinationLng,
    this.encodedPolyline,
    this.corridorRadiusMeters = 150,
    this.routeMode = 'driving',
    this.scheduleEnabled = false,
    this.startTime,
    this.endTime,
    this.activeDays,
    this.notificationTimerMinutes = 5,
    this.notificationSoundEnabled = true,
    this.status = 'active',
    this.isCombo = false,
    this.subscriptionStatus,
    this.ownershipRole = 'created_by_me',
    this.consentStatus = 'accepted',
    this.myConsentStatus = 'accepted',
    this.acceptedCount = 0,
    this.pendingCount = 0,
    this.rejectedCount = 0,
    this.rejectedNames = const [],
    this.pendingNames = const [],
    this.adminName,
    this.targetName,
  });

  factory SafeRouteModel.fromJson(Map<String, dynamic> json) {
    List<int>? days;
    if (json['activeDays'] is List) {
      days = (json['activeDays'] as List).map((e) => int.tryParse(e.toString()) ?? 0).toList();
    }
    return SafeRouteModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      adminUserId: (json['adminUserId'] as num?)?.toInt() ?? 0,
      subscriptionId: (json['subscriptionId'] as num?)?.toInt() ?? 0,
      targetType: (json['targetType'] ?? 'single').toString(),
      groupId: (json['groupId'] as num?)?.toInt(),
      targetUserId: (json['targetUserId'] as num?)?.toInt(),
      name: (json['name'] ?? '').toString(),
      originName: json['originName']?.toString(),
      originLat: double.tryParse(json['originLat']?.toString() ?? '0') ?? 0.0,
      originLng: double.tryParse(json['originLng']?.toString() ?? '0') ?? 0.0,
      destinationName: json['destinationName']?.toString(),
      destinationLat: double.tryParse(json['destinationLat']?.toString() ?? '0') ?? 0.0,
      destinationLng: double.tryParse(json['destinationLng']?.toString() ?? '0') ?? 0.0,
      encodedPolyline: json['encodedPolyline']?.toString(),
      corridorRadiusMeters: (json['corridorRadiusMeters'] as num?)?.toInt() ?? 150,
      routeMode: (json['routeMode'] ?? 'driving').toString(),
      scheduleEnabled: json['scheduleEnabled'] == true,
      startTime: json['startTime']?.toString(),
      endTime: json['endTime']?.toString(),
      activeDays: days,
      notificationTimerMinutes: (json['notificationTimerMinutes'] as num?)?.toInt() ?? 5,
      notificationSoundEnabled: json['notificationSoundEnabled'] == null
          ? true
          : (json['notificationSoundEnabled'] == true ||
              json['notificationSoundEnabled'] == 1),
      status: (json['status'] ?? 'active').toString(),
      isCombo: json['isCombo'] == true,
      subscriptionStatus: json['subscriptionStatus']?.toString(),
      ownershipRole: (json['ownershipRole'] ?? 'created_by_me').toString(),
      consentStatus: (json['consentStatus'] ?? 'accepted').toString(),
      myConsentStatus: (json['myConsentStatus'] ?? json['consentStatus'] ?? 'accepted').toString(),
      acceptedCount: (json['acceptedCount'] as num?)?.toInt() ?? 0,
      pendingCount: (json['pendingCount'] as num?)?.toInt() ?? 0,
      rejectedCount: (json['rejectedCount'] as num?)?.toInt() ?? 0,
      rejectedNames: (json['rejectedNames'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      pendingNames: (json['pendingNames'] as List?)
              ?.map((e) => e.toString())
              .where((e) => e.isNotEmpty)
              .toList() ??
          const [],
      adminName: json['adminName']?.toString(),
      targetName: json['targetName']?.toString(),
    );
  }
}

class SafeLiveMemberModel {
  final int userId;
  final String name;
  final String mobileNo;
  String status;
  String consentStatus;
  double? latitude;
  double? longitude;
  bool isOnline;
  DateTime? lastSeen;
  bool locationSharing;
  double? distanceMeters;

  SafeLiveMemberModel({
    required this.userId,
    required this.name,
    this.mobileNo = '',
    this.status = 'unknown',
    this.consentStatus = 'pending',
    this.latitude,
    this.longitude,
    this.isOnline = false,
    this.lastSeen,
    this.locationSharing = true,
    this.distanceMeters,
  });

  factory SafeLiveMemberModel.fromJson(Map<String, dynamic> json) {
    final userMap = json['user'] as Map<String, dynamic>?;
    return SafeLiveMemberModel(
      userId: (json['userId'] as num?)?.toInt() ?? (userMap?['UserId'] as num?)?.toInt() ?? 0,
      name: (userMap?['Name'] ?? json['userName'] ?? 'Member').toString(),
      mobileNo: (userMap?['MobileNo'] ?? '').toString(),
      status: (json['status'] ?? 'unknown').toString(),
      consentStatus: (json['consentStatus'] ?? 'accepted').toString(),
      latitude: double.tryParse((json['latitude'] ?? json['lastLat'])?.toString() ?? ''),
      longitude: double.tryParse((json['longitude'] ?? json['lastLng'])?.toString() ?? ''),
      isOnline: json['isOnline'] == true,
      lastSeen: json['lastSeen'] != null
          ? DateTime.tryParse(json['lastSeen'].toString())
          : (json['lastCheckedAt'] != null ? DateTime.tryParse(json['lastCheckedAt'].toString()) : null),
      locationSharing: json['locationSharing'] != false,
      distanceMeters: (json['lastDeviationDistanceMeters'] as num?)?.toDouble() ??
          (json['distanceMeters'] as num?)?.toDouble(),
    );
  }
}

class SafeAlertModel {
  final int id;
  final String alertCategory; // 'safe_zone' | 'safe_route'
  final String alertType;
  final int referenceId;
  final int targetUserId;
  final String targetUserName;
  final int? groupId;
  final double latitude;
  final double longitude;
  final double? distanceMeters;
  final String message;
  final bool isRead;
  final DateTime? createdAt;

  SafeAlertModel({
    required this.id,
    required this.alertCategory,
    required this.alertType,
    required this.referenceId,
    required this.targetUserId,
    required this.targetUserName,
    this.groupId,
    required this.latitude,
    required this.longitude,
    this.distanceMeters,
    required this.message,
    required this.isRead,
    this.createdAt,
  });

  factory SafeAlertModel.fromJson(Map<String, dynamic> json) {
    final targetUser = json['targetUser'] as Map<String, dynamic>?;
    return SafeAlertModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      alertCategory: (json['alertCategory'] ?? 'safe_zone').toString(),
      alertType: (json['alertType'] ?? 'zone_exit').toString(),
      referenceId: (json['referenceId'] as num?)?.toInt() ?? 0,
      targetUserId: (json['targetUserId'] as num?)?.toInt() ?? 0,
      targetUserName: (json['targetUserName'] ?? targetUser?['Name'] ?? 'Member').toString(),
      groupId: (json['groupId'] as num?)?.toInt(),
      latitude: double.tryParse(json['latitude']?.toString() ?? '0') ?? 0.0,
      longitude: double.tryParse(json['longitude']?.toString() ?? '0') ?? 0.0,
      distanceMeters: (json['distanceMeters'] as num?)?.toDouble(),
      message: (json['message'] ?? '').toString(),
      isRead: json['isRead'] == true,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }
}

class SafeTargetGroupModel {
  final int id;
  final String groupName;
  final String? groupProfile;

  SafeTargetGroupModel({
    required this.id,
    required this.groupName,
    this.groupProfile,
  });

  factory SafeTargetGroupModel.fromJson(Map<String, dynamic> json) {
    final rawImg = json['groupProfile'] ??
        json['group_profile'] ??
        json['groupImage'] ??
        json['group_image'] ??
        json['profileImage'] ??
        json['ProfileImage'] ??
        json['profile'] ??
        json['image'];
    final imgStr = rawImg?.toString().trim();
    return SafeTargetGroupModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      groupName: (json['groupName'] ??
              json['group_name'] ??
              json['GroupName'] ??
              json['name'] ??
              '')
          .toString(),
      groupProfile: (imgStr == null || imgStr.isEmpty || imgStr == 'null')
          ? null
          : imgStr,
    );
  }
}

class SafeTargetMemberModel {
  final int userId;
  final String name;
  final String mobileNo;
  final int groupId;
  final List<int> groupIds;
  final bool locationSharing;
  final String? profileImage;

  SafeTargetMemberModel({
    required this.userId,
    required this.name,
    required this.mobileNo,
    required this.groupId,
    this.groupIds = const [],
    this.locationSharing = true,
    this.profileImage,
  });

  factory SafeTargetMemberModel.fromJson(Map<String, dynamic> json) {
    final rawGroupIds = json['groupIds'];
    final List<int> parsedGroupIds = rawGroupIds is List
        ? rawGroupIds.map((e) => int.tryParse(e.toString()) ?? 0).where((id) => id > 0).toList()
        : const [];
    final rawImg = json['profileImage'] ??
        json['ProfileImage'] ??
        json['profile_image'] ??
        json['profileImg'] ??
        json['profile_img'] ??
        json['userProfile'] ??
        json['user_profile'] ??
        json['profile'] ??
        json['avatar'] ??
        json['image'];
    final imgStr = rawImg?.toString().trim();
    return SafeTargetMemberModel(
      userId: (json['userId'] as num?)?.toInt() ?? 0,
      name: (json['name'] ?? '').toString(),
      mobileNo: (json['mobileNo'] ?? '').toString(),
      groupId: (json['groupId'] as num?)?.toInt() ?? 0,
      groupIds: parsedGroupIds,
      locationSharing: json['locationSharing'] != false,
      profileImage: (imgStr == null || imgStr.isEmpty || imgStr == 'null')
          ? null
          : imgStr,
    );
  }
}

/// Resolves a human-readable address from coordinates, falling back to `'Current Location'`.
Future<String> resolveSafeAddressFromLatLng(double lat, double lng) async {
  try {
    final placemarks = await placemarkFromCoordinates(lat, lng)
        .timeout(const Duration(seconds: 4));
    if (placemarks.isEmpty) return 'Current Location';
    final p = placemarks.first;
    final parts = <String>[
      if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
      if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
      if ((p.administrativeArea ?? '').trim().isNotEmpty &&
          (p.subLocality ?? '').trim().isEmpty)
        p.administrativeArea!.trim(),
    ];
    if (parts.isEmpty && (p.name ?? '').trim().isNotEmpty) {
      parts.add(p.name!.trim());
    }
    return parts.isEmpty ? 'Current Location' : parts.join(', ');
  } catch (_) {
    return 'Current Location';
  }
}
