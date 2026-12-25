import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';

class PlaceSuggestion {
  final String title;
  final String subtitle;
  final String description;
  final double latitude;
  final double longitude;
  final String? placeId;

  PlaceSuggestion({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.latitude,
    required this.longitude,
    this.placeId,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'subtitle': subtitle,
        'description': description,
        'latitude': latitude,
        'longitude': longitude,
        if (placeId != null) 'placeId': placeId,
      };

  factory PlaceSuggestion.fromJson(Map<String, dynamic> json) => PlaceSuggestion(
        title: (json['title'] ?? '').toString(),
        subtitle: (json['subtitle'] ?? '').toString(),
        description: (json['description'] ?? json['title'] ?? '').toString(),
        latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
        longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
        placeId: json['placeId']?.toString(),
      );
}

class SafeZoneController extends GetxController with GetSingleTickerProviderStateMixin {
  late TabController tabController;

  GoogleMapController? individualMapController;
  GoogleMapController? groupMapController;

  final TextEditingController searchController = TextEditingController();
  final RxString searchQuery = ''.obs;

  final RxList<PlaceSuggestion> suggestions = <PlaceSuggestion>[].obs;
  final RxList<PlaceSuggestion> recentPlaces = <PlaceSuggestion>[].obs;
  final RxBool isSearching = false.obs;
  final RxBool isResolvingPinAddress = false.obs;
  String _placesSessionToken = '';

  final RxString groupSearchQuery = ''.obs;
  final RxString memberSearchQuery = ''.obs;
  static const String _recentPlacesKey = 'safe_zone_recent_places_v1';

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent': 'FGTrackerMobile/1.0 (https://fgtracker.in)',
        'Accept': 'application/json',
      },
    ),
  );

  final RxString selectedIndividualMember = appL10n.safeRoute_selectMemberTitle.obs;
  final RxString memberPhone = ''.obs;
  final RxnInt selectedTargetUserId = RxnInt();

  final RxString selectedGroup = appL10n.safeRoute_selectGroupTitle.obs;
  final RxnInt selectedGroupId = RxnInt();

  final RxList<SafeTargetMemberModel> availableMembers = <SafeTargetMemberModel>[].obs;
  final RxList<SafeTargetGroupModel> availableGroups = <SafeTargetGroupModel>[].obs;
  final RxnInt maxGroupSeats = RxnInt();
  final RxList<int> selectedGroupMemberIds = <int>[].obs;
  final RxBool isLoadingTargets = true.obs;
  final RxnString targetsError = RxnString();

  final RxBool isPolygonMode = false.obs;
  final RxList<LatLng> polygonPoints = <LatLng>[].obs;
  final RxBool scheduleEnabled = true.obs;
  final RxString startTime = '09:00'.obs;
  final RxString endTime = '18:00'.obs;
  final RxList<int> activeDays = <int>[1, 2, 3, 4, 5].obs;
  List<int> get notificationTimerOptions => const [5, 10, 15, 30, 60];
  final RxInt notificationTimerMinutes = 5.obs;

  final RxBool isSaving = false.obs;
  final RxList<SafeZoneModel> savedZones = <SafeZoneModel>[].obs;

  final List<double> radiusOptions = [50.0, 100.0, 250.0, 500.0, 1000.0, 2000.0, 5000.0];
  final RxInt individualRadiusIndex = 3.obs;
  final RxInt groupRadiusIndex = 3.obs;

  final Rx<LatLng> selectedLocation = const LatLng(19.0522, 72.8973).obs;
  final RxString locationName = 'Chembur, Mumbai'.obs;
  final RxBool hasLocationPermission = false.obs;
  bool _hasManualLocation = false;
  bool _suppressSearchListener = false;
  Future<void>? _prefillFuture;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
    searchController.text = "Chembur, Mumbai";

    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        updateMapZoom(isGroup: tabController.index == 1);
      }
    });

    searchController.addListener(() {
      if (_suppressSearchListener) return;
      searchQuery.value = searchController.text;
    });

    debounce(searchQuery, (String query) {
      if (query.trim().length >= 2) {
        fetchAutocompleteSuggestions(query);
      } else {
        suggestions.clear();
      }
    }, time: const Duration(milliseconds: 350));

    loadSavedZones();
    loadMonitorTargets();
    _loadRecentPlaces();
    prefillCurrentLocation();
  }

  String _ensureSessionToken() {
    if (_placesSessionToken.isEmpty) {
      final r = math.Random();
      _placesSessionToken =
          '${DateTime.now().millisecondsSinceEpoch}_${r.nextInt(999999)}';
    }
    return _placesSessionToken;
  }

  Future<void> _loadRecentPlaces() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recentPlacesKey);
      if (raw == null || raw.isEmpty) return;
      final list = jsonDecode(raw) as List?;
      if (list == null) return;
      recentPlaces.assignAll(
        list
            .whereType<Map>()
            .map((e) => PlaceSuggestion.fromJson(Map<String, dynamic>.from(e)))
            .where((p) => p.title.isNotEmpty),
      );
    } catch (_) {}
  }

  Future<void> _saveRecentPlace(PlaceSuggestion place) async {
    try {
      final updated = [
        place,
        ...recentPlaces.where((p) =>
            p.title.toLowerCase() != place.title.toLowerCase() ||
            p.subtitle.toLowerCase() != place.subtitle.toLowerCase()),
      ].take(5).toList();
      recentPlaces.assignAll(updated);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _recentPlacesKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> prefillCurrentLocation({bool isGroup = false}) {
    if (_hasManualLocation) return Future.value();
    if (_prefillFuture != null) return _prefillFuture!;
    _prefillFuture = _doPrefillCurrentLocation(isGroup: isGroup).whenComplete(() {
      _prefillFuture = null;
    });
    return _prefillFuture!;
  }

  Future<void> _doPrefillCurrentLocation({bool isGroup = false}) async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      hasLocationPermission.value = true;
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && !_hasManualLocation) {
        await _applyCurrentLocation(
          last.latitude,
          last.longitude,
          updateSearchField: true,
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 6));
      if (!_hasManualLocation) {
        await _applyCurrentLocation(
          pos.latitude,
          pos.longitude,
          updateSearchField: true,
        );
      }
    } catch (_) {
      // Silently fall back to default location if GPS/permission unavailable.
    }
  }

  Future<void> _applyCurrentLocation(
    double lat,
    double lng, {
    bool updateSearchField = false,
  }) async {
    selectedLocation.value = LatLng(lat, lng);
    updateMapZoom(isGroup: false);
    updateMapZoom(isGroup: true);
    final address = await resolveSafeAddressFromLatLng(lat, lng);
    if (_hasManualLocation && !updateSearchField) return;
    locationName.value = address;
    if (updateSearchField) {
      _suppressSearchListener = true;
      searchController.text = address;
      _suppressSearchListener = false;
    }
    suggestions.clear();
  }

  Future<void> loadMonitorTargets() async {
    try {
      isLoadingTargets.value = true;
      targetsError.value = null;
      final results = await Future.wait([
        SafeModuleRepo.getMonitorTargets(),
        SafeModuleRepo.getMySubscriptions().catchError(
          (_) => (owned: <SafeSubscriptionModel>[], trials: <dynamic>[]),
        ),
      ]);
      final res = results[0] as ({List<SafeTargetGroupModel> groups, List<SafeTargetMemberModel> members});
      final subs = results[1] as ({List<SafeSubscriptionModel> owned, List<dynamic> trials});
      final activeGroupSub = subs.owned.firstWhereOrNull(
        (s) => s.featureType == 'safe_zone' && s.planType == 'group' && s.isActive,
      );
      if (activeGroupSub != null) {
        maxGroupSeats.value = activeGroupSub.purchasedSeats;
      } else {
        final hasTrial = subs.trials.any((t) {
          if (t is! Map || t['featureType']?.toString() != 'safe_zone' || t['status']?.toString() != 'active') return false;
          final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
          return exp == null || exp.isAfter(DateTime.now());
        });
        maxGroupSeats.value = hasTrial ? 2 : null;
      }
      availableGroups.assignAll(res.groups);
      availableMembers.assignAll(res.members);

      if (res.members.isNotEmpty) {
        if (selectedTargetUserId.value == null) {
          selectMember(res.members.first);
        } else {
          final matched = res.members
              .firstWhereOrNull((m) => m.userId == selectedTargetUserId.value);
          if (matched != null) selectMember(matched);
        }
      }
      if (res.groups.isNotEmpty) {
        if (selectedGroupId.value == null) {
          selectGroup(res.groups.first);
        } else {
          final matched = res.groups
              .firstWhereOrNull((g) => g.id == selectedGroupId.value);
          if (matched != null) selectGroup(matched);
        }
      }
    } catch (e) {
      AppLog.e('loadMonitorTargets error: $e');
      targetsError.value = e.toString();
    } finally {
      isLoadingTargets.value = false;
    }
  }

  void selectMember(SafeTargetMemberModel member) {
    selectedTargetUserId.value = member.userId;
    selectedIndividualMember.value = member.name;
    memberPhone.value = member.mobileNo;
  }

  List<SafeTargetMemberModel> get membersForSelectedGroup {
    final gid = selectedGroupId.value;
    if (gid == null) return const [];
    return availableMembers
        .where((m) => m.groupId == gid || m.groupIds.contains(gid))
        .toList();
  }

  int groupMemberCount(int groupId) => availableMembers
      .where((m) => m.groupId == groupId || m.groupIds.contains(groupId))
      .length;

  List<SafeTargetGroupModel> get filteredGroups {
    final q = groupSearchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return availableGroups;
    return availableGroups
        .where((g) => g.groupName.toLowerCase().contains(q))
        .toList();
  }

  List<SafeTargetMemberModel> get filteredIndividualMembers {
    final q = memberSearchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return availableMembers;
    return availableMembers
        .where((m) =>
            m.name.toLowerCase().contains(q) ||
            m.mobileNo.toLowerCase().contains(q))
        .toList();
  }

  List<SafeTargetMemberModel> get filteredGroupMembers {
    final members = membersForSelectedGroup;
    final q = memberSearchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return members;
    return members
        .where((m) =>
            m.name.toLowerCase().contains(q) ||
            m.mobileNo.toLowerCase().contains(q))
        .toList();
  }

  bool get isAllGroupMembersSelected {
    final members = membersForSelectedGroup;
    if (members.isEmpty) return false;
    final cap = maxGroupSeats.value;
    final targetCount = (cap != null && cap > 0 && members.length > cap)
        ? cap
        : members.length;
    return selectedGroupMemberIds.length >= targetCount &&
        selectedGroupMemberIds.isNotEmpty;
  }

  void toggleSelectAllGroupMembers() {
    final members = membersForSelectedGroup;
    if (members.isEmpty) return;
    if (isAllGroupMembersSelected) {
      selectedGroupMemberIds.clear();
      return;
    }
    final allIds = members.map((m) => m.userId).toList();
    final cap = maxGroupSeats.value;
    if (cap != null && cap > 0 && allIds.length > cap) {
      selectedGroupMemberIds.assignAll(allIds.take(cap).toList());
      SafeFeedbackDialog.showError(
        'Seat Limit Reached',
        'Selected first $cap member(s) based on your current seat limit.',
      );
    } else {
      selectedGroupMemberIds.assignAll(allIds);
    }
  }

  void clearTargetSearch() {
    groupSearchQuery.value = '';
    memberSearchQuery.value = '';
  }

  void resetForNewZone() {
    _hasManualLocation = false;
    isPolygonMode.value = false;
    polygonPoints.clear();
    scheduleEnabled.value = true;
    startTime.value = '09:00';
    endTime.value = '18:00';
    activeDays.assignAll([1, 2, 3, 4, 5]);
    notificationTimerMinutes.value = 5;
    individualRadiusIndex.value = 3;
    groupRadiusIndex.value = 3;
    clearTargetSearch();
    suggestions.clear();
    prefillCurrentLocation();
  }

  void selectGroup(SafeTargetGroupModel group) {
    selectedGroupId.value = group.id;
    selectedGroup.value = group.groupName;
    final memberIds = availableMembers
        .where((m) => m.groupId == group.id || m.groupIds.contains(group.id))
        .map((m) => m.userId)
        .toList();
    final cap = maxGroupSeats.value;
    selectedGroupMemberIds.assignAll(
      (cap != null && cap > 0 && memberIds.length > cap) ? memberIds.take(cap).toList() : memberIds,
    );
  }

  void toggleGroupMember(int userId) {
    if (selectedGroupMemberIds.contains(userId)) {
      selectedGroupMemberIds.remove(userId);
    } else {
      final cap = maxGroupSeats.value;
      if (cap != null && cap > 0 && selectedGroupMemberIds.length >= cap) {
        SafeFeedbackDialog.showError(
          'Seat Limit Reached',
          'Your current plan allows monitoring up to $cap member(s). Please deselect a member or upgrade your seats.',
        );
        return;
      }
      selectedGroupMemberIds.add(userId);
    }
  }

  Future<void> loadSavedZones() async {
    try {
      final zones = await SafeModuleRepo.getSafeZones();
      savedZones.assignAll(zones.where((z) => !z.isCombo));
    } catch (e) {
      AppLog.e('loadSavedZones error: $e');
    }
  }

  Future<void> prefillForEdit(SafeZoneModel z) async {
    _hasManualLocation = true;
    final bool isGrp = z.targetType == 'group';
    if (tabController.index != (isGrp ? 1 : 0)) {
      tabController.index = isGrp ? 1 : 0;
    }
    if (isGrp) {
      if (z.groupId != null) {
        selectedGroupId.value = z.groupId;
        final matched =
            availableGroups.firstWhereOrNull((g) => g.id == z.groupId);
        if (matched != null) {
          selectGroup(matched);
        } else if (z.targetName != null && z.targetName!.isNotEmpty) {
          selectedGroup.value = z.targetName!;
        }
      }
    } else {
      if (z.targetUserId != null) {
        selectedTargetUserId.value = z.targetUserId;
        final matched =
            availableMembers.firstWhereOrNull((m) => m.userId == z.targetUserId);
        if (matched != null) {
          selectMember(matched);
        } else if (z.targetName != null && z.targetName!.isNotEmpty) {
          selectedIndividualMember.value = z.targetName!;
        }
      }
    }

    isPolygonMode.value = z.zoneShape == 'polygon';
    if (isPolygonMode.value && (z.polygonCoords?.isNotEmpty ?? false)) {
      polygonPoints.assignAll(
        z.polygonCoords!
            .map((p) => LatLng(p['lat'] ?? 0.0, p['lng'] ?? 0.0)),
      );
      selectedLocation.value = polygonPoints.first;
    } else if (z.centerLat != null && z.centerLng != null) {
      polygonPoints.clear();
      selectedLocation.value = LatLng(z.centerLat!, z.centerLng!);
    }

    final double targetRadius = (z.radiusMeters ?? 500).toDouble();
    int bestIdx = 3;
    double bestDiff = double.infinity;
    for (int i = 0; i < radiusOptions.length; i++) {
      final diff = (radiusOptions[i] - targetRadius).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    individualRadiusIndex.value = bestIdx;
    groupRadiusIndex.value = bestIdx;

    scheduleEnabled.value = z.scheduleEnabled;
    if (z.startTime != null && z.startTime!.isNotEmpty) {
      startTime.value = z.startTime!;
    }
    if (z.endTime != null && z.endTime!.isNotEmpty) {
      endTime.value = z.endTime!;
    }
    if (z.activeDays != null && z.activeDays!.isNotEmpty) {
      activeDays.assignAll(z.activeDays!);
    }
    if (notificationTimerOptions.contains(z.notificationTimerMinutes)) {
      notificationTimerMinutes.value = z.notificationTimerMinutes;
    }

    updateMapZoom(isGroup: isGrp);
    try {
      final addr = await resolveSafeAddressFromLatLng(
        selectedLocation.value.latitude,
        selectedLocation.value.longitude,
      );
      if (addr.trim().isNotEmpty) {
        locationName.value = addr;
        _suppressSearchListener = true;
        searchController.text = addr;
        _suppressSearchListener = false;
      }
    } catch (_) {}
  }

  Future<bool> saveAndActivateSafeZone({
    required bool isGroup,
    String? customName,
    int? editingZoneId,
    bool isCombo = false,
  }) async {
    if (isSaving.value) return false;
    if (isGroup && selectedGroupId.value == null) {
      await SafeFeedbackDialog.showError(
        appL10n.safeRoute_selectGroupTitle,
        appL10n.safeZone_selectGroupAdminError,
      );
      return false;
    }
    if (isPolygonMode.value && polygonPoints.length < 3) {
      await SafeFeedbackDialog.showError(
        appL10n.safeZone_polygonIncompleteTitle,
        appL10n.safeZone_polygonIncompleteMessage,
      );
      return false;
    }
    try {
      isSaving.value = true;
      final payload = <String, dynamic>{
        'name': (customName != null && customName.trim().isNotEmpty)
            ? customName.trim()
            : (locationName.value.isNotEmpty ? locationName.value : 'Safe Zone'),
        'targetType': isGroup ? 'group' : 'single',
        if (isGroup && selectedGroupId.value != null) 'groupId': selectedGroupId.value,
        if (isGroup && selectedGroupMemberIds.isNotEmpty)
          'selectedMemberIds': selectedGroupMemberIds.toList(),
        if (!isGroup && selectedTargetUserId.value != null)
          'targetUserId': selectedTargetUserId.value,
        'zoneShape': isPolygonMode.value ? 'polygon' : 'circle',
        if (!isPolygonMode.value) ...{
          'centerLat': selectedLocation.value.latitude,
          'centerLng': selectedLocation.value.longitude,
          'radiusMeters': radiusFor(isGroup: isGroup).round(),
        } else ...{
          'polygonCoords': polygonPoints
              .map((p) => {'lat': p.latitude, 'lng': p.longitude})
              .toList(),
        },
        'scheduleEnabled': scheduleEnabled.value,
        if (scheduleEnabled.value) ...{
          'startTime': startTime.value,
          'endTime': endTime.value,
          'activeDays': activeDays.toList(),
        },
        'notificationTimerMinutes': notificationTimerMinutes.value,
        if (isCombo) 'isCombo': true,
      };

      if (editingZoneId != null) {
        final updated =
            await SafeModuleRepo.updateSafeZone(editingZoneId, payload);
        final idx = savedZones.indexWhere((z) => z.id == editingZoneId);
        if (idx >= 0) {
          savedZones[idx] = updated;
        } else {
          savedZones.insert(0, updated);
        }
      } else {
        final created = await SafeModuleRepo.createSafeZone(payload);
        savedZones.insert(0, created);
      }
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
      return true;
    } catch (e) {
      final msg = SafeFeedbackDialog.cleanMessage(e);
      final lower = msg.toLowerCase();
      if (lower.contains('subscription or trial required') ||
          lower.contains('safe_subscription_required')) {
        await SafeFeedbackDialog.showError(
          appL10n.att_planRequired,
          msg,
          buttonText: appL10n.home_viewPlans,
          onPressed: () => Get.to(() => SafePlansScreen(
              initialFeatureType: isCombo ? 'combo' : 'safe_zone')),
        );
      } else {
        await SafeFeedbackDialog.showError(appL10n.safeZone_errorTitle, msg);
      }
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  @override
  void onClose() {
    tabController.dispose();
    individualMapController?.dispose();
    individualMapController = null;
    groupMapController?.dispose();
    groupMapController = null;
    searchController.dispose();
    super.onClose();
  }

  bool get isGroupTab => tabController.index == 1;

  double get individualRadius => radiusOptions[individualRadiusIndex.value];
  double get groupRadius => radiusOptions[groupRadiusIndex.value];

  double get currentRadius => isGroupTab ? groupRadius : individualRadius;

  double radiusFor({required bool isGroup}) {
    return isGroup ? groupRadius : individualRadius;
  }

  Future<void> fetchAutocompleteSuggestions(
    String query, {
    bool force = false,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || (!force && trimmed == locationName.value)) return;

    try {
      isSearching.value = true;
      List<PlaceSuggestion> parsed = [];

      // 1. Primary: Google Places API (New) Autocomplete (buildings, societies, offices, landmarks, areas, pincodes)
      final apiKey = ConstRes.gMapApiKey.trim();
      if (apiKey.isNotEmpty) {
        try {
          final center = selectedLocation.value;
          final token = _ensureSessionToken();
          final gRes = await _dio.post(
            'https://places.googleapis.com/v1/places:autocomplete',
            options: Options(
              headers: {
                'Content-Type': 'application/json',
                'X-Goog-Api-Key': apiKey,
              },
            ),
            data: {
              'input': trimmed,
              'sessionToken': token,
              'locationBias': {
                'circle': {
                  'center': {
                    'latitude': center.latitude,
                    'longitude': center.longitude,
                  },
                  'radius': 50000.0,
                },
              },
            },
          );
          final data = gRes.data;
          if (data is Map && data['suggestions'] is List) {
            final preds = data['suggestions'] as List;
            parsed = preds
                .whereType<Map>()
                .map((s) => s['placePrediction'])
                .whereType<Map>()
                .take(8)
                .map((p) {
              final fmt = p['structuredFormat'] as Map?;
              final mainText =
                  (fmt?['mainText']?['text'] ?? '').toString().trim();
              final secText =
                  (fmt?['secondaryText']?['text'] ?? '').toString().trim();
              final fullText = (p['text']?['text'] ?? '').toString().trim();
              final placeId = p['placeId']?.toString();
              return PlaceSuggestion(
                title: mainText.isNotEmpty ? mainText : fullText,
                subtitle: secText,
                description: fullText.isNotEmpty ? fullText : mainText,
                latitude: 0.0,
                longitude: 0.0,
                placeId: placeId,
              );
            }).where((s) => s.title.isNotEmpty && (s.placeId?.isNotEmpty ?? false)).toList();
          }
        } catch (e) {
          AppLog.d('Google Places API (New) fallback: $e');
        }
      }

      // 2. Fallback: Backend proxy (Photon + Nominatim, immune to mobile IP blocks)
      if (parsed.isEmpty) {
        try {
          final backendList = await SafeModuleRepo.searchPlaces(trimmed);
          parsed = backendList
              .map((item) => PlaceSuggestion(
                    title: (item['title'] ?? '').toString(),
                    subtitle: (item['subtitle'] ?? '').toString(),
                    description: (item['description'] ?? item['title'] ?? '').toString(),
                    latitude: (item['lat'] as num?)?.toDouble() ?? 0.0,
                    longitude: (item['lng'] as num?)?.toDouble() ?? 0.0,
                  ))
              .where((s) => s.latitude != 0.0 || s.longitude != 0.0)
              .toList();
        } catch (_) {}
      }

      // 3. Direct fallback: Photon
      if (parsed.isEmpty) {
        try {
          final photonRes = await _dio.get(
            'https://photon.komoot.io/api/',
            queryParameters: {'q': trimmed, 'limit': 8, 'lang': 'en'},
          );
          final features = (photonRes.data is Map ? photonRes.data['features'] : null) as List?;
          if (features != null && features.isNotEmpty) {
            parsed = features.whereType<Map>().map((f) {
              final props = (f['properties'] as Map?) ?? const {};
              final coords = ((f['geometry']?['coordinates']) as List?) ?? const [];
              final lng = coords.length >= 2 ? (coords[0] as num).toDouble() : 0.0;
              final lat = coords.length >= 2 ? (coords[1] as num).toDouble() : 0.0;

              final name = (props['name'] ?? props['street'] ?? '').toString().trim();
              final area = (props['district'] ?? props['locality'] ?? props['suburb'] ?? '').toString().trim();
              final city = (props['city'] ?? props['county'] ?? '').toString().trim();
              final state = (props['state'] ?? '').toString().trim();
              final country = (props['country'] ?? '').toString().trim();
              final pincode = (props['postcode'] ?? '').toString().trim();

              final title = name.isNotEmpty ? name : (area.isNotEmpty ? area : city);
              final subParts = <String>[
                if (area.isNotEmpty && area != title) area,
                if (city.isNotEmpty && city != title) city,
                if (state.isNotEmpty) state,
                if (country.isNotEmpty) country,
                if (pincode.isNotEmpty) 'PIN: $pincode',
              ];
              final subtitle = subParts.join(', ');
              final full = [title, if (subtitle.isNotEmpty) subtitle].join(', ');

              return PlaceSuggestion(
                title: title.isNotEmpty ? title : full,
                subtitle: subtitle,
                description: full,
                latitude: lat,
                longitude: lng,
              );
            }).where((s) => s.latitude != 0.0 || s.longitude != 0.0).toList();
          }
        } catch (_) {}
      }

      // 4. Direct fallback: Nominatim (indexes buildings, residential complexes, and POIs)
      if (parsed.isEmpty) {
        try {
          final nomRes = await _dio.get(
            'https://nominatim.openstreetmap.org/search',
            queryParameters: {
              'q': trimmed,
              'format': 'jsonv2',
              'addressdetails': 1,
              'namedetails': 1,
              'limit': 8,
            },
          );
          if (nomRes.data is List) {
            parsed = (nomRes.data as List).whereType<Map>().map((item) {
              final lat = double.tryParse((item['lat'] ?? '').toString()) ?? 0.0;
              final lng = double.tryParse((item['lon'] ?? '').toString()) ?? 0.0;
              final displayName = (item['display_name'] ?? '').toString().trim();
              final itemName = (item['name'] ?? '').toString().trim();
              final parts = displayName.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              final title = itemName.isNotEmpty
                  ? itemName
                  : (parts.isNotEmpty ? parts.first : displayName);
              final subtitle = parts.length > 1 ? parts.skip(1).take(3).join(', ') : '';
              return PlaceSuggestion(
                title: title,
                subtitle: subtitle,
                description: displayName.isNotEmpty ? displayName : title,
                latitude: lat,
                longitude: lng,
              );
            }).where((s) => s.latitude != 0.0 || s.longitude != 0.0).toList();
          }
        } catch (_) {}
      }

      suggestions.value = parsed;
    } catch (e) {
      AppLog.d("Error fetching suggestions: $e");
    } finally {
      isSearching.value = false;
    }
  }

  Future<void> selectSuggestion(PlaceSuggestion suggestion, {bool? isGroup}) async {
    _hasManualLocation = true;
    final targetIsGroup = isGroup ?? isGroupTab;

    double lat = suggestion.latitude;
    double lng = suggestion.longitude;
    String resolvedTitle = suggestion.title;
    String resolvedDesc = suggestion.description;

    // Resolve exact lat/lng for Google Places API (New) items
    if (suggestion.placeId != null &&
        suggestion.placeId!.isNotEmpty &&
        (lat == 0.0 && lng == 0.0)) {
      final apiKey = ConstRes.gMapApiKey.trim();
      if (apiKey.isNotEmpty) {
        try {
          isResolvingPinAddress.value = true;
          final token = _ensureSessionToken();
          final res = await _dio.get(
            'https://places.googleapis.com/v1/places/${suggestion.placeId}',
            options: Options(
              headers: {
                'X-Goog-Api-Key': apiKey,
                'X-Goog-FieldMask': 'id,displayName,formattedAddress,location',
              },
            ),
            queryParameters: {'sessionToken': token},
          );
          _placesSessionToken = '';
          final result = res.data is Map ? res.data as Map : null;
          final loc = result?['location'] as Map?;
          if (loc != null) {
            lat = (loc['latitude'] as num?)?.toDouble() ?? lat;
            lng = (loc['longitude'] as num?)?.toDouble() ?? lng;
          }
          final name = result?['displayName']?['text']?.toString().trim();
          if (name != null && name.isNotEmpty) {
            resolvedTitle = name;
          }
        } catch (e) {
          AppLog.d('Place details (New) error: $e');
        } finally {
          isResolvingPinAddress.value = false;
        }
      }
    }

    if (lat == 0.0 && lng == 0.0) return;

    selectedLocation.value = LatLng(lat, lng);

    final List<String> parts = resolvedDesc.split(',');
    final cleanText = parts.length > 1
        ? "${parts[0].trim()}, ${parts[1].trim()}"
        : resolvedTitle;
    locationName.value = cleanText;
    _suppressSearchListener = true;
    searchController.text = cleanText;
    _suppressSearchListener = false;

    await _saveRecentPlace(
      PlaceSuggestion(
        title: resolvedTitle,
        subtitle: suggestion.subtitle,
        description: resolvedDesc,
        latitude: lat,
        longitude: lng,
        placeId: suggestion.placeId,
      ),
    );

    suggestions.clear();
    updateMapZoom(isGroup: targetIsGroup);
    FocusManager.instance.primaryFocus?.unfocus();
  }

  Future<void> searchLocation(String query, {bool? isGroup}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    final targetIsGroup = isGroup ?? isGroupTab;
    if (suggestions.isEmpty) {
      await fetchAutocompleteSuggestions(trimmed, force: true);
    }
    if (suggestions.isNotEmpty) {
      selectSuggestion(suggestions.first, isGroup: targetIsGroup);
    } else {
      locationName.value = trimmed;
      reCenterMap(isGroup: targetIsGroup);
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  void clearSearch() {
    searchController.clear();
    suggestions.clear();
  }

  Future<void> useCurrentLocation({required bool isGroup}) async {
    _hasManualLocation = true;
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        await SafeFeedbackDialog.showError(
          appL10n.perm_locationTitle,
          appL10n.safeZone_locationPermissionMessage,
        );
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      selectedLocation.value = LatLng(pos.latitude, pos.longitude);
      updateMapZoom(isGroup: isGroup);
      final address = await resolveSafeAddressFromLatLng(pos.latitude, pos.longitude);
      locationName.value = address;
      _suppressSearchListener = true;
      searchController.text = address;
      _suppressSearchListener = false;
      suggestions.clear();
    } catch (e) {
      await SafeFeedbackDialog.showError(appL10n.safeZone_locationErrorTitle, e);
    }
  }

  void onSliderChanged(double value, {required bool isGroup}) {
    if (isGroup) {
      groupRadiusIndex.value = value.round();
    } else {
      individualRadiusIndex.value = value.round();
    }
    updateMapZoom(isGroup: isGroup);
  }

  void onMapCreated(GoogleMapController controller, {required bool isGroup}) {
    if (isGroup) {
      groupMapController = controller;
    } else {
      individualMapController = controller;
    }
    updateMapZoom(isGroup: isGroup);
    if (!_hasManualLocation) {
      prefillCurrentLocation(isGroup: isGroup);
    }
  }

  void _safeAnimateCamera(
    GoogleMapController? mapController,
    CameraUpdate update,
  ) {
    if (isClosed || mapController == null) return;
    try {
      mapController.animateCamera(update);
    } on StateError {
      // Ignore if the underlying GoogleMap widget was disposed mid-gesture/async.
    }
  }

  void updateMapZoom({required bool isGroup}) {
    final mapController = isGroup ? groupMapController : individualMapController;
    final radius = radiusFor(isGroup: isGroup);
    _safeAnimateCamera(
      mapController,
      CameraUpdate.newLatLngZoom(
        selectedLocation.value,
        getZoomLevel(radius),
      ),
    );
  }

  void reCenterMap({required bool isGroup}) {
    updateMapZoom(isGroup: isGroup);
  }

  /// Moves the Safe Zone circle center, camera, and resolved address to [pt].
  Future<void> selectMapTapLocation(
    LatLng pt, {
    required bool isGroup,
  }) async {
    _hasManualLocation = true;
    selectedLocation.value = pt;
    final mapController =
        isGroup ? groupMapController : individualMapController;
    _safeAnimateCamera(mapController, CameraUpdate.newLatLng(pt));
    suggestions.clear();
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final address = await resolveSafeAddressFromLatLng(
        pt.latitude,
        pt.longitude,
      );
      if (address.trim().isNotEmpty) {
        locationName.value = address;
        _suppressSearchListener = true;
        searchController.text = address;
        _suppressSearchListener = false;
      }
    } catch (_) {}
  }

  /// Updates the circle center from a Rapido-style map pan (`onCameraIdle`) and resolves its address.
  Future<void> updateCenterFromCamera(LatLng center) async {
    _hasManualLocation = true;
    selectedLocation.value = center;
    try {
      isResolvingPinAddress.value = true;
      final address = await resolveSafeAddressFromLatLng(
        center.latitude,
        center.longitude,
      );
      if (address.trim().isNotEmpty) {
        locationName.value = address;
        _suppressSearchListener = true;
        searchController.text = address;
        _suppressSearchListener = false;
      }
    } catch (_) {
    } finally {
      isResolvingPinAddress.value = false;
    }
  }

  void zoomIn({required bool isGroup}) {
    final mapController = isGroup ? groupMapController : individualMapController;
    _safeAnimateCamera(mapController, CameraUpdate.zoomIn());
  }

  void zoomOut({required bool isGroup}) {
    final mapController = isGroup ? groupMapController : individualMapController;
    _safeAnimateCamera(mapController, CameraUpdate.zoomOut());
  }

  String formatRadius(double meters) {
    if (meters >= 1000) {
      final km = meters / 1000;
      return "${km % 1 == 0 ? km.toInt() : km} km";
    }
    return "${meters.toInt()} m";
  }

  double getZoomLevel(double radiusMeters) {
    if (radiusMeters <= 100) return 16.8;
    if (radiusMeters <= 250) return 15.8;
    if (radiusMeters <= 500) return 14.8;
    if (radiusMeters <= 1000) return 13.8;
    if (radiusMeters <= 2000) return 12.8;
    return 11.5;
  }
}