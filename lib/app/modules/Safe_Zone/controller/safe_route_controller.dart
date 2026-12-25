import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';

class RouteOption {
  final String id;
  final String name;
  final double distanceKm;
  final int etaMin;
  final bool recommended;
  final Color color;
  final List<LatLng> points;

  RouteOption(
      this.id,
      this.name,
      this.distanceKm,
      this.etaMin, {
        this.recommended = false,
        required this.color,
        this.points = const [],
      });
}

class GroupRouteMember {
  final String name;
  final String start;
  final String end;
  final String routeName;
  final String avatar;
  final Color dot;

  GroupRouteMember({
    required this.name,
    required this.start,
    required this.end,
    required this.routeName,
    required this.avatar,
    required this.dot,
  });
}

class SafeRouteController extends GetxController
    with GetSingleTickerProviderStateMixin {
  late TabController tabController;

  GoogleMapController? individualMapController;
  GoogleMapController? groupMapController;

  final TextEditingController searchController = TextEditingController();

  final RxString selectedMember = "Select Member".obs;
  final RxString memberPhone = "".obs;
  final RxnInt selectedTargetUserId = RxnInt();
  final RxString startLocation = "".obs;
  final RxBool hasStart = false.obs;
  final RxString destinationLocation = "".obs;
  final RxBool hasDestination = false.obs;
  final RxBool isPickingOnMap = false.obs;
  final RxBool pickingEndOnMap = true.obs;
  static String get _googlePlacesApiKey => ConstRes.gMapApiKey;

  final RxString selectedGroup = "Select Group".obs;
  final RxnInt selectedGroupId = RxnInt();
  final RxInt selectedGroupMemberIndex = 0.obs;

  final RxList<SafeTargetMemberModel> availableMembers = <SafeTargetMemberModel>[].obs;
  final RxList<SafeTargetGroupModel> availableGroups = <SafeTargetGroupModel>[].obs;
  final RxnInt maxGroupSeats = RxnInt();
  final RxList<int> selectedGroupMemberIds = <int>[].obs;
  final RxBool isLoadingTargets = true.obs;
  final RxnString targetsError = RxnString();

  final RxBool scheduleEnabled = true.obs;
  final RxString startTime = '09:00'.obs;
  final RxString endTime = '18:00'.obs;
  final RxList<int> activeDays = <int>[1, 2, 3, 4, 5].obs;
  List<int> get notificationTimerOptions => const [5, 10, 15, 30, 60];
  final RxInt notificationTimerMinutes = 5.obs;

  final RxBool isSaving = false.obs;
  final RxList<SafeRouteModel> savedRoutes = <SafeRouteModel>[].obs;

  final List<GroupRouteMember> groupMembers = [
    GroupRouteMember(
      name: "Rahul Verma",
      start: "Chembur",
      end: "Ghatkopar",
      routeName: "Route A",
      avatar: "https://i.pravatar.cc/150?img=11",
      dot: Colors.green,
    ),
    GroupRouteMember(
      name: "Aamir Khan",
      start: "Andheri",
      end: "Bandra",
      routeName: "Route B",
      avatar: "https://i.pravatar.cc/150?img=12",
      dot: Colors.orange,
    ),
    GroupRouteMember(
      name: "Sameer Shaikh",
      start: "Kurla",
      end: "Powai",
      routeName: "Route C",
      avatar: "https://i.pravatar.cc/150?img=13",
      dot: Colors.blue,
    ),
    GroupRouteMember(
      name: "Vikram Singh",
      start: "Thane",
      end: "Dadar",
      routeName: "Route A",
      avatar: "https://i.pravatar.cc/150?img=14",
      dot: Colors.purple,
    ),
  ];

  final RxList<RouteOption> routes = <RouteOption>[
    RouteOption(
      "A",
      "Route A",
      12.4,
      28,
      recommended: true,
      color: const Color(0xFF5A3EFE),
    ),
    RouteOption(
      "B",
      "Route B",
      13.1,
      31,
      color: const Color(0xFFB8B0FF),
    ),
    RouteOption(
      "C",
      "Route C",
      14.6,
      35,
      color: const Color(0xFFB8B0FF),
    ),
  ].obs;

  final RxString selectedRouteId = "A".obs;

  final List<double> deviationOptions = [50, 100, 250, 500, 1000, 2000, 5000];
  final RxInt individualDeviationIndex = 3.obs;
  final RxInt groupDeviationIndex = 3.obs;
  final RxString routeMode = 'driving'.obs; // 'driving' | 'bike' | 'walking' | 'cycling' | 'custom'
  final RxList<LatLng> customWaypoints = <LatLng>[].obs;
  final RxInt routeRevision = 0.obs;

  final Rx<LatLng> startLatLngRx = const LatLng(19.0522, 72.8973).obs;
  final Rx<LatLng> endLatLngRx = const LatLng(19.0863, 72.9080).obs;
  LatLng get startLatLng => startLatLngRx.value;
  LatLng get endLatLng => endLatLngRx.value;
  bool _hasManualStart = false;
  bool _didPrefillStart = false;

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
  final RxBool isFetchingRoutes = false.obs;

  @override
  void onInit() {
    super.onInit();
    tabController = TabController(length: 2, vsync: this);
    searchController.text = "";

    tabController.addListener(() {
      if (!tabController.indexIsChanging) {
        reCenter(isGroup: tabController.index == 1);
      }
    });

    loadSavedRoutes();
    loadMonitorTargets();
    fetchAlternativeRoutes();
  }

  Future<void> prefillCurrentStartLocation({bool isGroup = false}) async {
    if (_hasManualStart || _didPrefillStart) return;
    _didPrefillStart = true;
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && !_hasManualStart) {
        final addr =
            await resolveSafeAddressFromLatLng(last.latitude, last.longitude);
        if (!_hasManualStart) {
          startLatLngRx.value = LatLng(last.latitude, last.longitude);
          startLocation.value = addr;
          await fetchAlternativeRoutes();
          fitRouteBounds(isGroup: isGroup);
        }
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 6));
      if (!_hasManualStart) {
        final addr =
            await resolveSafeAddressFromLatLng(pos.latitude, pos.longitude);
        if (!_hasManualStart) {
          startLatLngRx.value = LatLng(pos.latitude, pos.longitude);
          startLocation.value = addr;
          await fetchAlternativeRoutes();
          fitRouteBounds(isGroup: isGroup);
        }
      }
    } catch (_) {
      // Silently fall back to default location if GPS/permission unavailable.
    }
  }

  Future<List<Map<String, dynamic>>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];
    try {
      // 1. Primary: Google Places Autocomplete (buildings, landmarks, apartments, areas, pincodes)
      try {
        final gpRes = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/autocomplete/json',
          queryParameters: {
            'input': trimmed,
            'key': _googlePlacesApiKey,
            'location': '${startLatLng.latitude},${startLatLng.longitude}',
            'radius': 50000,
          },
        );
        final gpData = gpRes.data;
        if (gpData is Map && gpData['status'] == 'OK') {
          final preds = (gpData['predictions'] as List?) ?? const [];
          final parsed = <Map<String, dynamic>>[];
          for (final p in preds.take(8)) {
            if (p is! Map) continue;
            final sf = p['structured_formatting'] as Map?;
            final mainText =
                (sf?['main_text'] ?? p['description'] ?? '').toString().trim();
            final secondaryText =
                (sf?['secondary_text'] ?? '').toString().trim();
            final placeId = p['place_id']?.toString();
            if (mainText.isEmpty || placeId == null) continue;
            parsed.add({
              'title': mainText,
              'subtitle': secondaryText,
              'name': (p['description'] ?? mainText).toString(),
              'placeId': placeId,
              'lat': 0.0,
              'lng': 0.0,
            });
          }
          if (parsed.isNotEmpty) return parsed;
        } else if (gpData is Map && gpData['status'] != 'ZERO_RESULTS') {
          AppLog.d(
              'Google Places Autocomplete status=${gpData['status']} msg=${gpData['error_message']}');
        }
      } catch (e) {
        AppLog.d('Google Places Autocomplete error: $e');
      }

      // 2. Secondary: Google Places Text Search (great for specific building/society/POI queries)
      try {
        final tsRes = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/textsearch/json',
          queryParameters: {
            'query': trimmed,
            'key': _googlePlacesApiKey,
            'location': '${startLatLng.latitude},${startLatLng.longitude}',
            'radius': 50000,
          },
        );
        final tsData = tsRes.data;
        if (tsData is Map && tsData['status'] == 'OK') {
          final resultsList = (tsData['results'] as List?) ?? const [];
          final parsed = <Map<String, dynamic>>[];
          for (final r in resultsList.take(8)) {
            if (r is! Map) continue;
            final loc = r['geometry']?['location'];
            if (loc is! Map) continue;
            final lat = (loc['lat'] as num?)?.toDouble() ?? 0.0;
            final lng = (loc['lng'] as num?)?.toDouble() ?? 0.0;
            if (lat == 0.0 && lng == 0.0) continue;
            final name = (r['name'] ?? '').toString().trim();
            final addr = (r['formatted_address'] ?? '').toString().trim();
            if (name.isEmpty && addr.isEmpty) continue;
            parsed.add({
              'title': name.isNotEmpty ? name : addr,
              'subtitle': addr,
              'name': name.isNotEmpty ? '$name, $addr' : addr,
              'lat': lat,
              'lng': lng,
            });
          }
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {}

      // 3. Native Geocoder (building/address lookup via device platform geocoder)
      try {
        final locs = await locationFromAddress(trimmed)
            .timeout(const Duration(seconds: 4));
        if (locs.isNotEmpty) {
          final parsed = <Map<String, dynamic>>[];
          for (final loc in locs.take(5)) {
            final addr =
                await resolveSafeAddressFromLatLng(loc.latitude, loc.longitude);
            parsed.add({
              'title': trimmed,
              'subtitle': addr,
              'name': addr == 'Current Location' ? trimmed : '$trimmed, $addr',
              'lat': loc.latitude,
              'lng': loc.longitude,
            });
          }
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {}

      // 4. Secondary: Backend proxy (Photon + Nominatim)
      try {
        final backendList = await SafeModuleRepo.searchPlaces(trimmed);
        if (backendList.isNotEmpty) {
          return backendList.map((item) => {
                'title': (item['title'] ?? '').toString(),
                'subtitle': (item['subtitle'] ?? '').toString(),
                'name': (item['description'] ?? item['title'] ?? '').toString(),
                'lat': (item['lat'] as num?)?.toDouble() ?? 0.0,
                'lng': (item['lng'] as num?)?.toDouble() ?? 0.0,
              }).toList();
        }
      } catch (_) {}

      // 2. Direct fallback: Photon
      try {
        final photonRes = await _dio.get(
          'https://photon.komoot.io/api/',
          queryParameters: {'q': trimmed, 'limit': 8, 'lang': 'en'},
        );
        final features = (photonRes.data is Map ? photonRes.data['features'] : null) as List?;
        if (features != null && features.isNotEmpty) {
          final parsed = features.whereType<Map>().map((f) {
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
            return {
              'title': title.isNotEmpty ? title : full,
              'subtitle': subtitle,
              'name': full,
              'lat': lat,
              'lng': lng,
            };
          }).where((m) => (m['lat'] as double) != 0.0 || (m['lng'] as double) != 0.0).toList();
          if (parsed.isNotEmpty) return parsed;
        }
      } catch (_) {}

      // 2. Fallback: Nominatim
      final response = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': trimmed,
          'format': 'json',
          'limit': 8,
          'addressdetails': 1,
        },
      );
      if (response.data is! List) return [];
      return (response.data as List).whereType<Map>().map((item) {
        final addr = (item['address'] as Map?) ?? const {};
        final area = (addr['suburb'] ??
                addr['neighbourhood'] ??
                addr['residential'] ??
                addr['road'] ??
                addr['village'] ??
                addr['town'] ??
                '')
            .toString()
            .trim();
        final city = (addr['city'] ??
                addr['town'] ??
                addr['state_district'] ??
                addr['county'] ??
                '')
            .toString()
            .trim();
        final state = (addr['state'] ?? '').toString().trim();
        final country = (addr['country'] ?? '').toString().trim();
        final pincode = (addr['postcode'] ?? '').toString().trim();
        final displayName = (item['display_name'] ?? '').toString();

        final title = area.isNotEmpty
            ? area
            : (city.isNotEmpty ? city : displayName.split(',').first.trim());
        final subParts = <String>[
          if (city.isNotEmpty && city != title) city,
          if (state.isNotEmpty) state,
          if (country.isNotEmpty) country,
          if (pincode.isNotEmpty) 'PIN: $pincode',
        ];
        return {
          'title': title,
          'subtitle': subParts.isNotEmpty ? subParts.join(', ') : displayName,
          'name': displayName,
          'lat': double.tryParse(item['lat']?.toString() ?? '0') ?? 0.0,
          'lng': double.tryParse(item['lon']?.toString() ?? '0') ?? 0.0,
        };
      }).toList();
    } catch (e) {
      AppLog.e('searchPlaces error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> resolvePlaceCandidate(
    Map<String, dynamic> item,
  ) async {
    double lat = (item['lat'] as num?)?.toDouble() ?? 0.0;
    double lng = (item['lng'] as num?)?.toDouble() ?? 0.0;
    String title = (item['title'] ?? item['name'] ?? '').toString().trim();
    String address = (item['subtitle'] ?? item['name'] ?? '').toString().trim();

    final placeId = item['placeId']?.toString();
    if ((lat == 0.0 && lng == 0.0) && placeId != null && placeId.isNotEmpty) {
      try {
        final resp = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/details/json',
          queryParameters: {
            'place_id': placeId,
            'fields': 'geometry,name,formatted_address',
            'key': _googlePlacesApiKey,
          },
        );
        final result = resp.data?['result'];
        final loc = result?['geometry']?['location'];
        if (loc is Map && loc['lat'] != null && loc['lng'] != null) {
          lat = (loc['lat'] as num).toDouble();
          lng = (loc['lng'] as num).toDouble();
        }
        final formatted = (result?['formatted_address'] ?? '').toString().trim();
        final placeName = (result?['name'] ?? '').toString().trim();
        if (title.isEmpty && placeName.isNotEmpty) title = placeName;
        if (formatted.isNotEmpty) address = formatted;
      } catch (e) {
        AppLog.e('Place details error: $e');
      }
    }

    if (lat == 0.0 && lng == 0.0) return null;
    if (title.isEmpty) title = address;
    if (address.isEmpty) address = title;
    return {
      'name': title,
      'address': address,
      'lat': lat,
      'lng': lng,
    };
  }

  Future<void> resolveAndSetPlace(
    Map<String, dynamic> item, {
    required bool isStart,
  }) async {
    double lat = (item['lat'] as num?)?.toDouble() ?? 0.0;
    double lng = (item['lng'] as num?)?.toDouble() ?? 0.0;
    String displayName = (item['title'] ?? item['name'] ?? '').toString().trim();
    if (displayName.isEmpty) {
      displayName = (item['name'] ?? '').toString().trim();
    }

    final placeId = item['placeId']?.toString();
    if ((lat == 0.0 && lng == 0.0) && placeId != null && placeId.isNotEmpty) {
      try {
        final resp = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/details/json',
          queryParameters: {
            'place_id': placeId,
            'fields': 'geometry,name,formatted_address',
            'key': _googlePlacesApiKey,
          },
        );
        final result = resp.data?['result'];
        final loc = result?['geometry']?['location'];
        if (loc is Map && loc['lat'] != null && loc['lng'] != null) {
          lat = (loc['lat'] as num).toDouble();
          lng = (loc['lng'] as num).toDouble();
        }
      } catch (e) {
        AppLog.e('Place details error: $e');
      }
    }

    if (lat == 0.0 && lng == 0.0) return;

    if (isStart) {
      await setStartPlace(displayName, lat, lng);
    } else {
      await setDestinationPlace(displayName, lat, lng);
    }
  }

  Future<void> setPointFromMapTap(
    LatLng point, {
    required bool isStart,
    bool isGroup = false,
  }) async {
    isPickingOnMap.value = false;
    final addr = await resolveSafeAddressFromLatLng(
      point.latitude,
      point.longitude,
    );
    if (isStart) {
      await setStartPlace(addr, point.latitude, point.longitude);
    } else {
      await setDestinationPlace(addr, point.latitude, point.longitude);
    }
    fitRouteBounds(isGroup: isGroup);
  }

  Future<void> setStartPlace(String name, double lat, double lng) async {
    _hasManualStart = true;
    hasStart.value = true;
    startLocation.value = name.split(',').take(2).join(', ').trim();
    startLatLngRx.value = LatLng(lat, lng);
    if (hasDestination.value) {
      await fetchAlternativeRoutes();
    } else {
      routeRevision.value++;
    }
  }

  Future<void> setDestinationPlace(String name, double lat, double lng) async {
    hasDestination.value = true;
    destinationLocation.value = name.split(',').take(2).join(', ').trim();
    endLatLngRx.value = LatLng(lat, lng);
    await fetchAlternativeRoutes();
  }

  void resetForNewRoute() {
    hasStart.value = false;
    startLocation.value = '';
    hasDestination.value = false;
    destinationLocation.value = '';
    customWaypoints.clear();
    isPickingOnMap.value = false;
    routeRevision.value++;
  }

  void applyEditingRoute(SafeRouteModel r) {
    _hasManualStart = true;
    hasStart.value = true;
    final isGroup = r.targetType == 'group';
    if (isGroup && r.groupId != null) {
      selectedGroupId.value = r.groupId;
      final matchedGroup =
          availableGroups.firstWhereOrNull((g) => g.id == r.groupId);
      if (matchedGroup != null) {
        selectGroup(matchedGroup);
      }
    } else if (!isGroup && r.targetUserId != null) {
      selectedTargetUserId.value = r.targetUserId;
      final matchedMember =
          availableMembers.firstWhereOrNull((m) => m.userId == r.targetUserId);
      if (matchedMember != null) {
        selectMember(matchedMember);
      }
    }

    startLatLngRx.value = LatLng(r.originLat, r.originLng);
    startLocation.value =
        (r.originName ?? '').isNotEmpty ? r.originName! : 'Start Location';
    endLatLngRx.value = LatLng(r.destinationLat, r.destinationLng);
    destinationLocation.value = (r.destinationName ?? '').isNotEmpty
        ? r.destinationName!
        : 'Destination';
    hasDestination.value = true;
    if (r.routeMode.isNotEmpty) {
      routeMode.value = r.routeMode;
    }

    final devIdx = deviationOptions
        .indexWhere((d) => d.toInt() >= r.corridorRadiusMeters);
    final resolvedIdx =
        devIdx >= 0 ? devIdx : deviationOptions.length - 1;
    if (isGroup) {
      groupDeviationIndex.value = resolvedIdx;
    } else {
      individualDeviationIndex.value = resolvedIdx;
    }

    scheduleEnabled.value = r.scheduleEnabled;
    if ((r.startTime ?? '').isNotEmpty) {
      startTime.value = r.startTime!;
    }
    if ((r.endTime ?? '').isNotEmpty) {
      endTime.value = r.endTime!;
    }
    notificationTimerMinutes.value = r.notificationTimerMinutes;
    fetchAlternativeRoutes();
  }

  Future<Map<String, dynamic>?> resolveCurrentLocationCandidate() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        await SafeFeedbackDialog.showError(
          'Location Permission',
          'Please allow location access to use your current location.',
        );
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      final addr =
          await resolveSafeAddressFromLatLng(pos.latitude, pos.longitude);
      final parts = addr
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final shortName = parts.isNotEmpty ? parts.first : 'Current Location';
      return {
        'name': shortName,
        'address': addr,
        'lat': pos.latitude,
        'lng': pos.longitude,
      };
    } catch (e) {
      await SafeFeedbackDialog.showError('Location Error', e);
      return null;
    }
  }

  Future<void> useCurrentLocation({required bool isStart}) async {
    if (isStart) _hasManualStart = true;
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        await SafeFeedbackDialog.showError('Location Permission', 'Please allow location access to use your current location.');
        return;
      }
      final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      final addr = await resolveSafeAddressFromLatLng(pos.latitude, pos.longitude);
      if (isStart) {
        await setStartPlace(addr, pos.latitude, pos.longitude);
      } else {
        await setDestinationPlace(addr, pos.latitude, pos.longitude);
      }
    } catch (e) {
      await SafeFeedbackDialog.showError('Location Error', e);
    }
  }

  Future<void> setRouteMode(String mode) async {
    if (routeMode.value == mode) return;
    routeMode.value = mode;
    if (mode == 'custom') {
      _rebuildCustomRoute();
      return;
    }
    await fetchAlternativeRoutes();
  }

  void addCustomWaypoint(LatLng point) {
    customWaypoints.add(point);
    _rebuildCustomRoute();
  }

  void removeLastCustomWaypoint() {
    if (customWaypoints.isNotEmpty) {
      customWaypoints.removeLast();
      _rebuildCustomRoute();
    }
  }

  void clearCustomWaypoints() {
    customWaypoints.clear();
    _rebuildCustomRoute();
  }

  void _rebuildCustomRoute() {
    final pts = <LatLng>[startLatLng, ...customWaypoints, endLatLng];
    double totalMeters = 0;
    for (int i = 0; i < pts.length - 1; i++) {
      totalMeters += Geolocator.distanceBetween(
        pts[i].latitude,
        pts[i].longitude,
        pts[i + 1].latitude,
        pts[i + 1].longitude,
      );
    }
    final distKm = double.parse((totalMeters / 1000.0).toStringAsFixed(1));
    final etaMin = (totalMeters / 1000.0).round().clamp(1, 99999);
    routes.assignAll([
      RouteOption(
        'A',
        customWaypoints.isEmpty ? 'Direct Corridor' : 'Custom (${customWaypoints.length} pts)',
        distKm,
        etaMin,
        recommended: true,
        color: const Color(0xFF5A3EFE),
        points: pts,
      ),
    ]);
    selectedRouteId.value = 'A';
    routeRevision.value++;
  }

  Future<void> fetchAlternativeRoutes() async {
    if (routeMode.value == 'custom') {
      _rebuildCustomRoute();
      return;
    }
    try {
      isFetchingRoutes.value = true;
      const labels = ['A', 'B', 'C'];
      final parsed = <RouteOption>[];

      // 1. Primary: Backend Directions API (supports driving/walking/cycling + 3 alternatives)
      try {
        final backendRoutes = await SafeModuleRepo.getDirections(
          originLat: startLatLng.latitude,
          originLng: startLatLng.longitude,
          destinationLat: endLatLng.latitude,
          destinationLng: endLatLng.longitude,
          mode: routeMode.value,
        );
        for (int i = 0; i < backendRoutes.length && i < 3; i++) {
          final r = backendRoutes[i];
          final rawPts = (r['points'] as List?) ?? const [];
          final pts = rawPts
              .whereType<Map>()
              .map((p) => LatLng(
                    (p['lat'] as num).toDouble(),
                    (p['lng'] as num).toDouble(),
                  ))
              .toList();
          if (pts.isEmpty) continue;
          parsed.add(
            RouteOption(
              (r['id'] ?? labels[i]).toString(),
              (r['name'] ?? 'Route ${labels[i]}').toString(),
              ((r['distanceKm'] as num?)?.toDouble() ?? 0.0),
              ((r['etaMin'] as num?)?.toInt() ?? 1),
              recommended: r['recommended'] == true || i == 0,
              color: i == 0 ? const Color(0xFF5A3EFE) : const Color(0xFFB8B0FF),
              points: pts,
            ),
          );
        }
      } catch (_) {}

      // 2. Fallback: Direct OSRM if backend call failed
      if (parsed.isEmpty) {
        final profile = routeMode.value == 'walking'
            ? 'foot'
            : (routeMode.value == 'cycling' ? 'bike' : 'driving');
        final url =
            'https://router.project-osrm.org/route/v1/$profile/${startLatLng.longitude},${startLatLng.latitude};${endLatLng.longitude},${endLatLng.latitude}';
        final response = await _dio.get(
          url,
          queryParameters: {'alternatives': 'true', 'overview': 'full', 'geometries': 'geojson'},
        );
        if (response.data is Map) {
          final rawRoutes = (response.data['routes'] as List?) ?? const [];
          for (int i = 0; i < rawRoutes.length && i < 3; i++) {
            final r = rawRoutes[i] as Map;
            final distKm = ((r['distance'] as num?)?.toDouble() ?? 0.0) / 1000.0;
            final etaMin = (((r['duration'] as num?)?.toDouble() ?? 0.0) / 60.0).round().clamp(1, 9999);
            final coords = ((r['geometry']?['coordinates']) as List?) ?? const [];
            final pts = coords
                .whereType<List>()
                .where((c) => c.length >= 2)
                .map((c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
                .toList();

            parsed.add(
              RouteOption(
                labels[i],
                'Route ${labels[i]}',
                double.parse(distKm.toStringAsFixed(1)),
                etaMin,
                recommended: i == 0,
                color: i == 0 ? const Color(0xFF5A3EFE) : const Color(0xFFB8B0FF),
                points: pts,
              ),
            );
          }
        }
      }

      if (parsed.isNotEmpty) {
        routes.assignAll(parsed);
        selectedRouteId.value = parsed.first.id;
        routeRevision.value++;
        fitRouteBounds(isGroup: isGroupTab);
      } else {
        // Fallback straight line between updated start and end so map still updates
        routes.assignAll([
          RouteOption(
            'A',
            'Direct Route',
            0.0,
            1,
            recommended: true,
            color: const Color(0xFF5A3EFE),
            points: [startLatLng, endLatLng],
          ),
        ]);
        selectedRouteId.value = 'A';
        routeRevision.value++;
        fitRouteBounds(isGroup: isGroupTab);
      }
    } catch (e) {
      AppLog.e('fetchAlternativeRoutes error: $e');
    } finally {
      isFetchingRoutes.value = false;
    }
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
        (s) => s.featureType == 'safe_route' && s.planType == 'group' && s.isActive,
      );
      if (activeGroupSub != null) {
        maxGroupSeats.value = activeGroupSub.purchasedSeats;
      } else {
        final hasTrial = subs.trials.any((t) {
          if (t is! Map || t['featureType']?.toString() != 'safe_route' || t['status']?.toString() != 'active') return false;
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
    selectedMember.value = member.name;
    memberPhone.value = member.mobileNo;
  }

  List<SafeTargetMemberModel> get membersForSelectedGroup {
    final gid = selectedGroupId.value;
    if (gid == null) return const [];
    return availableMembers
        .where((m) => m.groupId == gid || m.groupIds.contains(gid))
        .toList();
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

  Future<void> loadSavedRoutes() async {
    try {
      final list = await SafeModuleRepo.getSafeRoutes();
      savedRoutes.assignAll(list.where((r) => !r.isCombo));
    } catch (e) {
      AppLog.e('loadSavedRoutes error: $e');
    }
  }

  Future<void> prefillForEdit(SafeRouteModel r) async {
    _hasManualStart = true;
    _didPrefillStart = true;
    final bool isGrp = r.targetType == 'group';
    if (tabController.index != (isGrp ? 1 : 0)) {
      tabController.index = isGrp ? 1 : 0;
    }
    if (isGrp) {
      if (r.groupId != null) {
        selectedGroupId.value = r.groupId;
        final matched =
            availableGroups.firstWhereOrNull((g) => g.id == r.groupId);
        if (matched != null) {
          selectGroup(matched);
        } else if (r.targetName != null && r.targetName!.isNotEmpty) {
          selectedGroup.value = r.targetName!;
        }
      }
    } else {
      if (r.targetUserId != null) {
        selectedTargetUserId.value = r.targetUserId;
        final matched =
            availableMembers.firstWhereOrNull((m) => m.userId == r.targetUserId);
        if (matched != null) {
          selectMember(matched);
        } else if (r.targetName != null && r.targetName!.isNotEmpty) {
          selectedMember.value = r.targetName!;
        }
      }
    }

    startLocation.value =
        (r.originName?.trim().isNotEmpty ?? false) ? r.originName!.trim() : 'Origin';
    destinationLocation.value =
        (r.destinationName?.trim().isNotEmpty ?? false)
            ? r.destinationName!.trim()
            : 'Destination';
    startLatLngRx.value = LatLng(r.originLat, r.originLng);
    endLatLngRx.value = LatLng(r.destinationLat, r.destinationLng);
    if (r.routeMode.isNotEmpty) {
      routeMode.value = r.routeMode;
    }

    final double targetDev = r.corridorRadiusMeters.toDouble();
    int bestIdx = 3;
    double bestDiff = double.infinity;
    for (int i = 0; i < deviationOptions.length; i++) {
      final diff = (deviationOptions[i] - targetDev).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    individualDeviationIndex.value = bestIdx;
    groupDeviationIndex.value = bestIdx;

    await fetchAlternativeRoutes();
    fitRouteBounds(isGroup: isGrp);
  }

  Future<bool> saveAndActivateSafeRoute({
    required bool isGroup,
    int? editingRouteId,
    bool isCombo = false,
  }) async {
    if (isSaving.value) return false;
    if (isGroup && selectedGroupId.value == null) {
      await SafeFeedbackDialog.showError('Select Group', 'Please select a group you admin before saving.');
      return false;
    }
    try {
      isSaving.value = true;
      final points = polylineFor(selectedRouteId.value);
      final routeOpt = selectedRoute;
      final payload = <String, dynamic>{
        'name': '${startLocation.value} -> ${destinationLocation.value} (${routeOpt.name})',
        'targetType': isGroup ? 'group' : 'single',
        if (isGroup && selectedGroupId.value != null) 'groupId': selectedGroupId.value,
        if (isGroup && selectedGroupMemberIds.isNotEmpty)
          'selectedMemberIds': selectedGroupMemberIds.toList(),
        if (!isGroup && selectedTargetUserId.value != null)
          'targetUserId': selectedTargetUserId.value,
        'originName': startLocation.value,
        'originLat': points.first.latitude,
        'originLng': points.first.longitude,
        'destinationName': destinationLocation.value,
        'destinationLat': points.last.latitude,
        'destinationLng': points.last.longitude,
        'waypoints': points
            .map((p) => {'lat': p.latitude, 'lng': p.longitude})
            .toList(),
        'distanceMeters': (routeOpt.distanceKm * 1000).round(),
        'durationSeconds': routeOpt.etaMin * 60,
        'corridorRadiusMeters': deviationFor(isGroup: isGroup).round(),
        'routeMode': routeMode.value,
        'scheduleEnabled': scheduleEnabled.value,
        if (scheduleEnabled.value) ...{
          'startTime': startTime.value,
          'endTime': endTime.value,
          'activeDays': activeDays.toList(),
        },
        'notificationTimerMinutes': notificationTimerMinutes.value,
        if (isCombo) 'isCombo': true,
      };

      if (editingRouteId != null) {
        final updated =
            await SafeModuleRepo.updateSafeRoute(editingRouteId, payload);
        final idx = savedRoutes.indexWhere((r) => r.id == editingRouteId);
        if (idx >= 0) {
          savedRoutes[idx] = updated;
        } else {
          savedRoutes.insert(0, updated);
        }
      } else {
        final created = await SafeModuleRepo.createSafeRoute(payload);
        savedRoutes.insert(0, created);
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
          'Plan Required',
          msg,
          buttonText: 'View Plans',
          onPressed: () => Get.to(() => SafePlansScreen(
              initialFeatureType: isCombo ? 'combo' : 'safe_route')),
        );
      } else {
        await SafeFeedbackDialog.showError('Safe Route Error', msg);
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

  RouteOption get selectedRoute =>
      routes.firstWhere((r) => r.id == selectedRouteId.value);

  double get individualDeviation =>
      deviationOptions[individualDeviationIndex.value];

  double get groupDeviation => deviationOptions[groupDeviationIndex.value];

  double deviationFor({required bool isGroup}) =>
      isGroup ? groupDeviation : individualDeviation;

  GroupRouteMember get currentGroupMember =>
      groupMembers[selectedGroupMemberIndex.value];

  void selectRoute(String id) {
    selectedRouteId.value = id;
  }

  void swapLocations() {
    _hasManualStart = true;
    final tmp = startLocation.value;
    startLocation.value = destinationLocation.value;
    destinationLocation.value = tmp;

    final tmpLatLng = startLatLngRx.value;
    startLatLngRx.value = endLatLngRx.value;
    endLatLngRx.value = tmpLatLng;
    fetchAlternativeRoutes();
  }

  void setStartLocation(String value) {
    startLocation.value = value;
  }

  void setDestinationLocation(String value) {
    destinationLocation.value = value;
  }

  void onDeviationSlider(double val, {required bool isGroup}) {
    if (isGroup) {
      groupDeviationIndex.value = val.round();
    } else {
      individualDeviationIndex.value = val.round();
    }
  }

  void searchLocation(String query) {
    if (query.trim().isEmpty) return;
    // TODO: Fetch LatLng from Geocoding API
    FocusManager.instance.primaryFocus?.unfocus();
  }

  void clearSearch() {
    searchController.clear();
  }

  void onMapCreated(GoogleMapController controller, {required bool isGroup}) {
    if (isGroup) {
      groupMapController = controller;
    } else {
      individualMapController = controller;
    }
    fitRouteBounds(isGroup: isGroup);
  }

  void reCenter({required bool isGroup}) {
    fitRouteBounds(isGroup: isGroup);
  }

  void _safeAnimateCamera(GoogleMapController? map, CameraUpdate update) {
    if (isClosed || map == null) return;
    try {
      map.animateCamera(update);
    } on StateError {
      // Ignore if the underlying GoogleMap widget was disposed mid-async call.
    }
  }

  void zoomIn({required bool isGroup}) {
    final map = isGroup ? groupMapController : individualMapController;
    _safeAnimateCamera(map, CameraUpdate.zoomIn());
  }

  void zoomOut({required bool isGroup}) {
    final map = isGroup ? groupMapController : individualMapController;
    _safeAnimateCamera(map, CameraUpdate.zoomOut());
  }

  void fitRouteBounds({required bool isGroup}) {
    final map = isGroup ? groupMapController : individualMapController;
    if (isClosed || map == null) return;

    if (!hasDestination.value) {
      _safeAnimateCamera(map, CameraUpdate.newLatLngZoom(startLatLng, 14.2));
      return;
    }

    final points = polylineFor(selectedRouteId.value);
    if (points.isEmpty) {
      _safeAnimateCamera(map, CameraUpdate.newLatLngZoom(startLatLng, 12.5));
      return;
    }

    double minLat = points.first.latitude;
    double maxLat = points.first.latitude;
    double minLng = points.first.longitude;
    double maxLng = points.first.longitude;

    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }

    _safeAnimateCamera(
      map,
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLng),
          northeast: LatLng(maxLat, maxLng),
        ),
        60,
      ),
    );
  }

  String formatDeviation(double meters) {
    if (meters >= 1000) {
      final km = meters / 1000;
      return "${km % 1 == 0 ? km.toInt() : km} km";
    }
    return "${meters.toInt()} m";
  }

  List<LatLng> polylineFor(String id) {
    final found = routes.firstWhereOrNull((r) => r.id == id);
    if (found != null && found.points.isNotEmpty) {
      return found.points;
    }
    switch (id) {
      case "A":
        return const [
          LatLng(19.0522, 72.8973),
          LatLng(19.0580, 72.8990),
          LatLng(19.0650, 72.9020),
          LatLng(19.0720, 72.9045),
          LatLng(19.0800, 72.9065),
          LatLng(19.0863, 72.9080),
        ];
      case "B":
        return const [
          LatLng(19.0522, 72.8973),
          LatLng(19.0550, 72.9050),
          LatLng(19.0620, 72.9100),
          LatLng(19.0720, 72.9120),
          LatLng(19.0800, 72.9100),
          LatLng(19.0863, 72.9080),
        ];
      case "C":
      default:
        return const [
          LatLng(19.0522, 72.8973),
          LatLng(19.0480, 72.9000),
          LatLng(19.0550, 72.9150),
          LatLng(19.0700, 72.9200),
          LatLng(19.0820, 72.9120),
          LatLng(19.0863, 72.9080),
        ];
    }
  }

  Set<Marker> get routeMarkers {
    final markers = <Marker>{
      if (hasStart.value)
        Marker(
          markerId: const MarkerId('start'),
          position: startLatLng,
          infoWindow: InfoWindow(title: appL10n.safeRoute_start),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        ),
      if (hasDestination.value)
        Marker(
          markerId: const MarkerId('end'),
          position: endLatLng,
          infoWindow: InfoWindow(title: appL10n.safeRoute_end),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
    };
    if (routeMode.value == 'custom') {
      for (int i = 0; i < customWaypoints.length; i++) {
        markers.add(
          Marker(
            markerId: MarkerId('wp_$i'),
            position: customWaypoints[i],
            infoWindow: InfoWindow(title: 'Waypoint ${i + 1}'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          ),
        );
      }
    }
    return markers;
  }

  Set<Polyline> get currentPolylines {
    if (!hasStart.value || !hasDestination.value) return {};
    final id = selectedRouteId.value;
    return {
      Polyline(
        polylineId: PolylineId(id),
        points: polylineFor(id),
        color: const Color(0xFF4F2BFF),
        width: 5,
      ),
    };
  }

  Set<Polyline> corridorPolylinesFor(double deviationMeters) {
    if (!hasStart.value || !hasDestination.value) return {};
    final id = selectedRouteId.value;
    final pts = polylineFor(id);
    // Visual corridor halo width scaled cleanly between 18 and 44 px
    final haloWidth = (18 + (deviationMeters / 5000) * 26).round().clamp(18, 44);
    return {
      Polyline(
        polylineId: PolylineId('${id}_corridor'),
        points: pts,
        color: const Color(0xFF4F2BFF).withValues(alpha: 0.22),
        width: haloWidth,
      ),
      Polyline(
        polylineId: PolylineId(id),
        points: pts,
        color: const Color(0xFF4F2BFF),
        width: 5,
      ),
    };
  }
}