import 'dart:async';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:geolocator/geolocator.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_live_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

enum _ComboSheetMode { empty, zone, route, list }

class _ComboDraftItem {
  final String localId;
  final int? existingId;
  final bool isRoute;
  String name;
  // Zone fields
  double? lat;
  double? lng;
  String? placeLabel;
  int radiusMeters;
  // Route fields
  String? originName;
  double? originLat;
  double? originLng;
  String? destName;
  double? destLat;
  double? destLng;
  int corridorWidthMeters;
  String routeMode;
  List<LatLng> routePoints;
  // Schedule fields
  bool scheduleEnabled;
  List<int> activeDays; // 0=Sun..6=Sat
  String startTime;
  String endTime;

  _ComboDraftItem({
    required this.localId,
    this.existingId,
    required this.isRoute,
    required this.name,
    this.lat,
    this.lng,
    this.placeLabel,
    this.radiusMeters = 500,
    this.originName,
    this.originLat,
    this.originLng,
    this.destName,
    this.destLat,
    this.destLng,
    this.corridorWidthMeters = 100,
    this.routeMode = 'driving',
    this.routePoints = const [],
    this.scheduleEnabled = true,
    List<int>? activeDays,
    this.startTime = '09:00',
    this.endTime = '18:00',
  }) : activeDays = activeDays ?? [1, 2, 3, 4, 5, 6];
}

class SafeComboView extends StatefulWidget {
  final SafeZoneModel? editingZone;
  final SafeRouteModel? editingRoute;
  final List<SafeZoneModel>? editingZones;
  final List<SafeRouteModel>? editingRoutes;

  const SafeComboView({
    super.key,
    this.editingZone,
    this.editingRoute,
    this.editingZones,
    this.editingRoutes,
  });

  @override
  State<SafeComboView> createState() => _SafeComboViewState();
}

class _SafeComboViewState extends State<SafeComboView> {
  late final SafeZoneController _zoneCtrl;
  late final SafeRouteController _routeCtrl;
  late final SafetyDashboardController _dashCtrl;

  GoogleMapController? _mapCtrl;

  // Steps: 0 = Target (Who), 1 = Target (Pick), 2 = Map + Time, 3 = Review, 4 = Combo Active
  int _step = 0;
  bool _isGroup = true;
  String _targetSearch = '';
  final TextEditingController _targetSearchCtrl = TextEditingController();

  // Step 2 state
  _ComboSheetMode _sheetMode = _ComboSheetMode.empty;
  final List<_ComboDraftItem> _items = [];
  String? _editingLocalId;

  // Zone form state
  final TextEditingController _zoneSearchCtrl = TextEditingController();
  final TextEditingController _zoneNameCtrl = TextEditingController();
  final TextEditingController _modalSearchCtrl = TextEditingController();
  LatLng _draftZoneLatLng = const LatLng(19.0522, 72.8973);
  int _draftZoneRadius = 500;

  // Route form state
  final TextEditingController _routeFromCtrl = TextEditingController();
  final TextEditingController _routeToCtrl = TextEditingController();
  bool _routePickingStart = true;
  LatLng? _draftFromLatLng;
  LatLng? _draftToLatLng;
  int _draftCorridorWidth = 100;
  String _draftRouteMode = 'driving';
  List<LatLng> _draftRoutePreviewPts = [];
  bool _isLocating = false;
  MapType _mapType = MapType.normal;
  bool _isPickingOnMap = false;
  bool _isConfirmDialogOpen = false;
  bool _isCameraMoving = false;
  Timer? _cameraGeocodeDebounce;
  bool _suppressNextCameraIdle = false;
  bool _hasPannedMap = false;
  bool _hasCustomStartLocation = false;
  LatLng? _cameraCenter;

  // Snapshots for discarding unconfirmed map moves
  LatLng? _prePickZoneLatLng;
  String? _prePickZoneText;
  LatLng? _prePickFromLatLng;
  LatLng? _prePickToLatLng;
  String? _prePickFromText;
  String? _prePickToText;

  // Shared schedule form state for current sheet
  bool _formScheduleEnabled = true;
  List<int> _formActiveDays = [1, 2, 3, 4, 5, 6];
  String _formStartTime = '09:00';
  String _formEndTime = '18:00';

  bool _isActivating = false;
  int _alertIntervalMinutes = 5;

  bool get _isComboEditMode =>
      widget.editingZone != null ||
      widget.editingRoute != null ||
      (widget.editingZones?.isNotEmpty ?? false) ||
      (widget.editingRoutes?.isNotEmpty ?? false);

  bool get _isSingleEditMode =>
      (widget.editingZone != null || widget.editingRoute != null) &&
      (widget.editingZones == null && widget.editingRoutes == null);

  @override
  void initState() {
    super.initState();
    _dashCtrl = Get.find<SafetyDashboardController>();
    _zoneCtrl = Get.put(SafeZoneController());
    _routeCtrl = Get.put(SafeRouteController());
    _zoneCtrl.loadMonitorTargets();
    _routeCtrl.loadMonitorTargets();

    final bulkZones = widget.editingZones ?? const <SafeZoneModel>[];
    final bulkRoutes = widget.editingRoutes ?? const <SafeRouteModel>[];

    if (bulkZones.isNotEmpty || bulkRoutes.isNotEmpty) {
      final firstTargetType = bulkZones.isNotEmpty
          ? bulkZones.first.targetType
          : bulkRoutes.first.targetType;
      final firstGroupId = bulkZones.isNotEmpty
          ? bulkZones.first.groupId
          : bulkRoutes.first.groupId;
      final firstUserId = bulkZones.isNotEmpty
          ? bulkZones.first.targetUserId
          : bulkRoutes.first.targetUserId;
      final firstTargetName = bulkZones.isNotEmpty
          ? bulkZones.first.targetName
          : bulkRoutes.first.targetName;

      _isGroup = firstTargetType == 'group';
      if (_isGroup && firstGroupId != null) {
        _zoneCtrl.selectedGroupId.value = firstGroupId;
        _zoneCtrl.selectedGroup.value = firstTargetName ?? 'Group';
      } else if (firstUserId != null) {
        _zoneCtrl.selectedTargetUserId.value = firstUserId;
        _zoneCtrl.selectedIndividualMember.value = firstTargetName ?? 'Member';
      }

      for (final z in bulkZones) {
        _items.add(_ComboDraftItem(
          localId: 'edit_z_${z.id}',
          existingId: z.id,
          isRoute: false,
          name: z.name,
          lat: z.centerLat ?? _zoneCtrl.selectedLocation.value.latitude,
          lng: z.centerLng ?? _zoneCtrl.selectedLocation.value.longitude,
          placeLabel: z.name,
          radiusMeters: z.radiusMeters ?? 500,
          scheduleEnabled: z.scheduleEnabled,
          activeDays: (z.activeDays == null || z.activeDays!.isEmpty)
              ? [1, 2, 3, 4, 5, 6]
              : List<int>.from(z.activeDays!),
          startTime: z.startTime ?? '09:00',
          endTime: z.endTime ?? '18:00',
        ));
      }
      for (final r in bulkRoutes) {
        final pts = _decodeRoutePolyline(r);
        _items.add(_ComboDraftItem(
          localId: 'edit_r_${r.id}',
          existingId: r.id,
          isRoute: true,
          name: r.name,
          originName: r.originName ?? 'Start',
          originLat: r.originLat,
          originLng: r.originLng,
          destName: r.destinationName ?? 'Destination',
          destLat: r.destinationLat,
          destLng: r.destinationLng,
          corridorWidthMeters: r.corridorRadiusMeters,
          routePoints: pts,
          scheduleEnabled: r.scheduleEnabled,
          activeDays: (r.activeDays == null || r.activeDays!.isEmpty)
              ? [1, 2, 3, 4, 5, 6]
              : List<int>.from(r.activeDays!),
          startTime: r.startTime ?? '08:15',
          endTime: r.endTime ?? '09:00',
        ));
      }
      _step = 2;
      _sheetMode = _ComboSheetMode.list;
    } else if (widget.editingZone != null) {
      final z = widget.editingZone!;
      _isGroup = z.targetType == 'group';
      if (_isGroup && z.groupId != null) {
        _zoneCtrl.selectedGroupId.value = z.groupId;
        _zoneCtrl.selectedGroup.value = z.targetName ?? 'Group';
      } else if (z.targetUserId != null) {
        _zoneCtrl.selectedTargetUserId.value = z.targetUserId;
        _zoneCtrl.selectedIndividualMember.value = z.targetName ?? 'Member';
      }
      final draft = _ComboDraftItem(
        localId: 'edit_z_${z.id}',
        existingId: z.id,
        isRoute: false,
        name: z.name,
        lat: z.centerLat ?? _zoneCtrl.selectedLocation.value.latitude,
        lng: z.centerLng ?? _zoneCtrl.selectedLocation.value.longitude,
        placeLabel: z.name,
        radiusMeters: z.radiusMeters ?? 500,
        scheduleEnabled: z.scheduleEnabled,
        activeDays: (z.activeDays == null || z.activeDays!.isEmpty)
            ? [1, 2, 3, 4, 5, 6]
            : List<int>.from(z.activeDays!),
        startTime: z.startTime ?? '09:00',
        endTime: z.endTime ?? '18:00',
      );
      _items.add(draft);
      _step = 2;
      _openEditSheet(draft);
    } else if (widget.editingRoute != null) {
      final r = widget.editingRoute!;
      _isGroup = r.targetType == 'group';
      if (_isGroup && r.groupId != null) {
        _zoneCtrl.selectedGroupId.value = r.groupId;
        _zoneCtrl.selectedGroup.value = r.targetName ?? 'Group';
      } else if (r.targetUserId != null) {
        _zoneCtrl.selectedTargetUserId.value = r.targetUserId;
        _zoneCtrl.selectedIndividualMember.value = r.targetName ?? 'Member';
      }
      final pts = _decodeRoutePolyline(r);
      final draft = _ComboDraftItem(
        localId: 'edit_r_${r.id}',
        existingId: r.id,
        isRoute: true,
        name: r.name,
        originName: r.originName ?? 'Start',
        originLat: r.originLat,
        originLng: r.originLng,
        destName: r.destinationName ?? 'Destination',
        destLat: r.destinationLat,
        destLng: r.destinationLng,
        corridorWidthMeters: r.corridorRadiusMeters,
        routePoints: pts,
        scheduleEnabled: r.scheduleEnabled,
        activeDays: (r.activeDays == null || r.activeDays!.isEmpty)
            ? [1, 2, 3, 4, 5, 6]
            : List<int>.from(r.activeDays!),
        startTime: r.startTime ?? '08:15',
        endTime: r.endTime ?? '09:00',
      );
      _items.add(draft);
      _step = 2;
      _openEditSheet(draft);
    } else {
      _draftZoneLatLng = _zoneCtrl.selectedLocation.value;
    }
    _initDefaultStartLocation();
  }

  Future<void> _initDefaultStartLocation() async {
    LatLng? savedStart;
    String savedLabel = '';

    for (final item in _items) {
      if (item.isRoute && item.originLat != null && item.originLng != null) {
        savedStart = LatLng(item.originLat!, item.originLng!);
        savedLabel = (item.originName ?? '').trim();
        break;
      }
    }
    if (savedStart == null) {
      for (final item in _items) {
        if (!item.isRoute && item.lat != null && item.lng != null) {
          savedStart = LatLng(item.lat!, item.lng!);
          savedLabel = (item.placeLabel ?? item.name).trim();
          break;
        }
      }
    }

    if (savedStart != null) {
      _hasCustomStartLocation = true;
      _draftZoneLatLng = savedStart;
      _draftFromLatLng = savedStart;
      if (savedLabel.isNotEmpty) {
        if (_zoneSearchCtrl.text.trim().isEmpty) {
          _zoneSearchCtrl.text = savedLabel;
        }
        if (_routeFromCtrl.text.trim().isEmpty) {
          _routeFromCtrl.text = savedLabel;
        }
      }
      return;
    }

    final initialPt = _zoneCtrl.selectedLocation.value;
    final initialLabel = _zoneCtrl.locationName.value.trim();
    _draftZoneLatLng = initialPt;
    _draftFromLatLng = initialPt;
    if (initialLabel.isNotEmpty) {
      if (_zoneSearchCtrl.text.trim().isEmpty) {
        _zoneSearchCtrl.text = initialLabel;
      }
      if (_routeFromCtrl.text.trim().isEmpty) {
        _routeFromCtrl.text = initialLabel;
      }
    }

    await _zoneCtrl.prefillCurrentLocation();
    if (!mounted || _hasCustomStartLocation || _items.isNotEmpty) return;

    final gpsPt = _zoneCtrl.selectedLocation.value;
    final gpsLabel = _zoneCtrl.locationName.value.trim();
    setState(() {
      _draftZoneLatLng = gpsPt;
      _draftFromLatLng = gpsPt;
      if (gpsLabel.isNotEmpty) {
        _zoneSearchCtrl.text = gpsLabel;
        _routeFromCtrl.text = gpsLabel;
      }
    });
    _animateMapTo(
      gpsPt,
      zoom: _sheetMode == _ComboSheetMode.route
          ? 14.5
          : _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
    );
  }

  @override
  void dispose() {
    _cameraGeocodeDebounce?.cancel();
    _zoneCtrl.suggestions.clear();
    _zoneCtrl.isSearching.value = false;
    _zoneCtrl.isResolvingPinAddress.value = false;
    _routeCtrl.isPickingOnMap.value = false;
    _mapCtrl?.dispose();
    _targetSearchCtrl.dispose();
    _zoneSearchCtrl.dispose();
    _zoneNameCtrl.dispose();
    _modalSearchCtrl.dispose();
    _routeFromCtrl.dispose();
    _routeToCtrl.dispose();
    super.dispose();
  }

  List<LatLng> _decodeRoutePolyline(SafeRouteModel r) {
    if (r.encodedPolyline != null && r.encodedPolyline!.isNotEmpty) {
      final pts = <LatLng>[];
      final encoded = r.encodedPolyline!;
      int index = 0, len = encoded.length;
      int lat = 0, lng = 0;
      while (index < len) {
        int b, shift = 0, result = 0;
        do {
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20 && index < len);
        int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
        lat += dlat;

        shift = 0;
        result = 0;
        while (index < len) {
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        }
        int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
        lng += dlng;

        pts.add(LatLng(lat / 1E5, lng / 1E5));
      }
      if (pts.length >= 2) return pts;
    }
    if (r.originLat != null &&
        r.originLng != null &&
        r.destinationLat != null &&
        r.destinationLng != null) {
      return [
        LatLng(r.originLat!, r.originLng!),
        LatLng(r.destinationLat!, r.destinationLng!),
      ];
    }
    return const [];
  }

  int? _toMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  String _addMinutes(String hhmm, int delta) {
    final base = _toMinutes(hhmm) ?? (9 * 60);
    final next = (base + delta) % (24 * 60);
    final h = (next ~/ 60).toString().padLeft(2, '0');
    final m = (next % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _formatDays(List<int> days) {
    if (days.length >= 7) return 'Every day';
    const names = {
      0: 'Sun',
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
    };
    if (days.isEmpty) return 'Daily';
    final sorted = days.toSet().toList()..sort();
    if (sorted.length == 6 && !sorted.contains(0)) return 'Mon–Sat';
    if (sorted.length == 5 && sorted.first == 1 && sorted.last == 5) {
      return 'Mon–Fri';
    }
    return sorted.map((d) => names[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }

  int get _draftNewZonesCount =>
      _items.where((e) => !e.isRoute && e.existingId == null).length;
  int get _draftNewRoutesCount =>
      _items.where((e) => e.isRoute && e.existingId == null).length;

  Future<void> _promptQuotaBlocked(
    SafeQuotaCheckResult quota, {
    String title = 'Plan Limit Reached',
  }) async {
    await SafeFeedbackDialog.showError(
      title,
      quota.blockingReason ?? 'Plan limit reached.',
    );
    if (!quota.hasEntitlement && mounted) {
      Get.to(() => const SafePlansScreen(initialFeatureType: 'combo'));
    }
  }

  void _openNewZoneSheet() {
    final quota = _dashCtrl.checkPlanQuota(
      featureType: 'combo',
      planType: _isGroup ? 'group' : 'single',
      groupId: _zoneCtrl.selectedGroupId.value,
      extraZones: _draftNewZonesCount + 1,
      extraRoutes: _draftNewRoutesCount,
    );
    if (quota.isBlocked) {
      _promptQuotaBlocked(quota, title: 'Zone Limit Reached');
      return;
    }
    final lastEnd = _items.isNotEmpty ? _items.last.endTime : '09:00';
    _editingLocalId = null;
    _draftZoneLatLng = _draftFromLatLng ?? _zoneCtrl.selectedLocation.value;
    _draftFromLatLng = _draftZoneLatLng;
    _draftZoneRadius = 500;
    if (_zoneSearchCtrl.text.trim().isEmpty) {
      _zoneSearchCtrl.text = _routeFromCtrl.text.trim().isNotEmpty
          ? _routeFromCtrl.text.trim()
          : _zoneCtrl.locationName.value.trim();
    }
    _zoneNameCtrl.text = '';
    _formScheduleEnabled = true;
    _formActiveDays = [1, 2, 3, 4, 5, 6];
    _formStartTime = _items.isEmpty ? '09:00' : lastEnd;
    _formEndTime = _items.isEmpty ? '18:00' : _addMinutes(lastEnd, 480);
    setState(() => _sheetMode = _ComboSheetMode.zone);
    _animateMapTo(
      _draftZoneLatLng,
      zoom: _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
    );
  }

  void _openNewRouteSheet() {
    final quota = _dashCtrl.checkPlanQuota(
      featureType: 'combo',
      planType: _isGroup ? 'group' : 'single',
      groupId: _zoneCtrl.selectedGroupId.value,
      extraZones: _draftNewZonesCount,
      extraRoutes: _draftNewRoutesCount + 1,
    );
    if (quota.isBlocked) {
      _promptQuotaBlocked(quota, title: 'Route Limit Reached');
      return;
    }
    final lastEnd = _items.isNotEmpty ? _items.last.endTime : '08:15';
    final defaultStart = _draftFromLatLng ?? _draftZoneLatLng;
    _editingLocalId = null;
    _draftFromLatLng = defaultStart;
    _draftZoneLatLng = defaultStart;
    _draftToLatLng = null;
    _draftRoutePreviewPts = [];
    _draftCorridorWidth = 100;
    if (_routeFromCtrl.text.trim().isEmpty) {
      _routeFromCtrl.text = _zoneSearchCtrl.text.trim().isNotEmpty
          ? _zoneSearchCtrl.text.trim()
          : _zoneCtrl.locationName.value.trim();
    }
    _routeToCtrl.text = '';
    _routePickingStart = true;
    _formScheduleEnabled = true;
    _formActiveDays = [1, 2, 3, 4, 5, 6];
    _formStartTime = _items.isEmpty ? '08:15' : lastEnd;
    _formEndTime = _items.isEmpty ? '09:00' : _addMinutes(lastEnd, 45);
    setState(() => _sheetMode = _ComboSheetMode.route);
    _animateMapTo(defaultStart, zoom: 14.5);
  }

  void _openEditSheet(_ComboDraftItem item) {
    _editingLocalId = item.localId;
    _formScheduleEnabled = true;
    _formActiveDays = List<int>.from(item.activeDays);
    _formStartTime = item.startTime.isNotEmpty ? item.startTime : '09:00';
    _formEndTime = item.endTime.isNotEmpty ? item.endTime : '18:00';

    if (!item.isRoute) {
      _draftZoneLatLng = LatLng(
        item.lat ?? _zoneCtrl.selectedLocation.value.latitude,
        item.lng ?? _zoneCtrl.selectedLocation.value.longitude,
      );
      _draftZoneRadius = item.radiusMeters;
      _zoneSearchCtrl.text = item.placeLabel ?? item.name;
      _zoneNameCtrl.text = item.name;
      setState(() => _sheetMode = _ComboSheetMode.zone);
      _animateMapTo(
        _draftZoneLatLng,
        zoom: _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
      );
      if (item.lat != null &&
          item.lng != null &&
          (item.placeLabel == null || item.placeLabel == item.name)) {
        unawaited(() async {
          final addr = await resolveSafeAddressFromLatLng(item.lat!, item.lng!);
          if (!mounted) return;
          if (addr.isNotEmpty && addr != 'Current Location') {
            setState(() => _zoneSearchCtrl.text = addr);
          }
        }());
      }
    } else {
      _draftFromLatLng = (item.originLat != null && item.originLng != null)
          ? LatLng(item.originLat!, item.originLng!)
          : null;
      _draftToLatLng = (item.destLat != null && item.destLng != null)
          ? LatLng(item.destLat!, item.destLng!)
          : null;
      _draftCorridorWidth = item.corridorWidthMeters;
      _draftRouteMode = item.routeMode;
      _draftRoutePreviewPts = List<LatLng>.from(item.routePoints);
      _routeFromCtrl.text = item.originName ?? '';
      _routeToCtrl.text = item.destName ?? '';
      _routePickingStart = true;
      setState(() => _sheetMode = _ComboSheetMode.route);
      if (_draftFromLatLng != null) {
        _animateMapTo(_draftFromLatLng!, zoom: 14.5);
      }
    }
  }

  void _snapshotPrePickState() {
    _prePickZoneLatLng = _draftZoneLatLng;
    _prePickZoneText = _zoneSearchCtrl.text;
    _prePickFromLatLng = _draftFromLatLng;
    _prePickToLatLng = _draftToLatLng;
    _prePickFromText = _routeFromCtrl.text;
    _prePickToText = _routeToCtrl.text;
  }

  void _restorePrePickState({String? target}) {
    setState(() {
      if (target == null || target == 'zone') {
        if (_prePickZoneLatLng != null) _draftZoneLatLng = _prePickZoneLatLng!;
        if (_prePickZoneText != null) _zoneSearchCtrl.text = _prePickZoneText!;
      }
      if (target == null || target == 'from') {
        _draftFromLatLng = _prePickFromLatLng;
        if (_prePickFromText != null) _routeFromCtrl.text = _prePickFromText!;
      }
      if (target == null || target == 'to') {
        _draftToLatLng = _prePickToLatLng;
        if (_prePickToText != null) _routeToCtrl.text = _prePickToText!;
      }
      _isPickingOnMap = false;
      _hasPannedMap = false;
    });
    if (target == 'from' || target == 'to') {
      _refreshDraftRoutePreview();
    }
  }

  void _swapRoutePoints() {
    if (_draftFromLatLng == null &&
        _draftToLatLng == null &&
        _routeFromCtrl.text.trim().isEmpty &&
        _routeToCtrl.text.trim().isEmpty) {
      return;
    }
    setState(() {
      final tmpLatLng = _draftFromLatLng;
      _draftFromLatLng = _draftToLatLng;
      _draftToLatLng = tmpLatLng;

      final tmpText = _routeFromCtrl.text;
      _routeFromCtrl.text = _routeToCtrl.text;
      _routeToCtrl.text = tmpText;

      _draftRoutePreviewPts = _draftRoutePreviewPts.reversed.toList();
    });
    _refreshDraftRoutePreview();
  }

  Future<bool> _showLocationConfirmationSheet({
    required String title,
    required String locationName,
    required String fullAddress,
    required Color accentColor,
  }) async {
    if (_isConfirmDialogOpen || !mounted) return false;
    _isConfirmDialogOpen = true;
    try {
      final theme = Theme.of(context);
      final isDark = theme.brightness == Brightness.dark;
      final cs = theme.colorScheme;
      final dialogBg = isDark ? cs.surface : Colors.white;
      final titleColor = isDark ? cs.onSurface : const Color(0xFF1E1B39);
      final subtitleColor =
          isDark ? cs.onSurfaceVariant : const Color(0xFF6B6880);
      final cardBg =
          isDark ? cs.surfaceContainerHighest : SafetyA4Colors.background;
      final borderColor =
          isDark ? cs.outline.withValues(alpha: 0.28) : SafetyA4Colors.border;

      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) => Dialog(
          backgroundColor: dialogBg,
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28.r),
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64.w,
                  height: 64.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accentColor.withValues(alpha: 0.12),
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: accentColor,
                    size: 30.sp,
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 19.sp,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                SizedBox(height: 8.h),
                Text(
                  'Do you want to confirm this location?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 13.5.sp,
                    height: 1.45,
                    color: subtitleColor,
                  ),
                ),
                SizedBox(height: 14.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        locationName,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                          color: titleColor,
                        ),
                      ),
                      if (fullAddress.trim().isNotEmpty &&
                          fullAddress.trim() != locationName.trim()) ...[
                        SizedBox(height: 4.h),
                        Text(
                          fullAddress,
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 12.sp,
                            color: subtitleColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: 22.h),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: SizedBox(
                        height: 46.h,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(false),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: SafetyA4Colors.primary,
                            padding: EdgeInsets.symmetric(horizontal: 8.w),
                            side: BorderSide(
                              color: SafetyA4Colors.primary
                                  .withValues(alpha: 0.35),
                              width: 1.2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Change',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      flex: 3,
                      child: SizedBox(
                        height: 46.h,
                        child: ElevatedButton(
                          onPressed: () => Navigator.of(dialogCtx).pop(true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: SafetyA4Colors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: EdgeInsets.symmetric(horizontal: 10.w),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16.r),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Confirm',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w700,
                              ),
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
    } finally {
      _isConfirmDialogOpen = false;
    }
  }

  void _animateMapTo(LatLng target, {double? zoom}) {
    _suppressNextCameraIdle = true;
    _mapCtrl?.animateCamera(
      zoom != null
          ? CameraUpdate.newLatLngZoom(target, zoom)
          : CameraUpdate.newLatLng(target),
    );
  }

  Future<void> _selectPlaceSuggestion(
    PlaceSuggestion suggestion, {
    required String target,
  }) async {
    FocusScope.of(context).unfocus();
    await _zoneCtrl.selectSuggestion(suggestion);
    if (!mounted) return;
    final pt = _zoneCtrl.selectedLocation.value;
    final label = _zoneCtrl.locationName.value.trim().isNotEmpty
        ? _zoneCtrl.locationName.value.trim()
        : suggestion.title;
    final fullAddr = suggestion.subtitle.trim().isNotEmpty
        ? '${suggestion.title}, ${suggestion.subtitle}'
        : label;

    final confirmed = await _showLocationConfirmationSheet(
      title: target == 'zone'
          ? 'Confirm Zone Location'
          : (target == 'from'
              ? context.l10n.safeRoute_confirmStartLocation
              : context.l10n.safeRoute_confirmEndLocation),
      locationName: suggestion.title.isNotEmpty ? suggestion.title : label,
      fullAddress: fullAddr,
      accentColor: target == 'zone'
          ? SafetyA4Colors.primary
          : (target == 'from' ? SafetyA4Colors.success : SafetyA4Colors.danger),
    );
    if (!confirmed || !mounted) {
      _openPlaceSearchModal(target: target);
      return;
    }

    setState(() {
      _isPickingOnMap = false;
      if (target == 'zone') {
        _hasCustomStartLocation = true;
        _draftZoneLatLng = pt;
        _draftFromLatLng = pt;
        _zoneSearchCtrl.text = label;
        _routeFromCtrl.text = label;
        if (_zoneNameCtrl.text.trim().isEmpty) {
          _zoneNameCtrl.text = label.split(',').first.trim();
        }
      } else if (target == 'from') {
        _hasCustomStartLocation = true;
        _draftFromLatLng = pt;
        _draftZoneLatLng = pt;
        _routeFromCtrl.text = label;
        _zoneSearchCtrl.text = label;
      } else {
        _draftToLatLng = pt;
        _routeToCtrl.text = label;
      }
    });
    _animateMapTo(
      pt,
      zoom: target == 'zone'
          ? _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble())
          : 14.5,
    );
    if (target == 'from' || target == 'to') {
      _refreshDraftRoutePreview();
    }
  }

  Future<void> _confirmPickedLocationFromMap(
    LatLng pt, {
    required String target,
  }) async {
    final addr = await resolveSafeAddressFromLatLng(pt.latitude, pt.longitude);
    if (!mounted) return;
    final displayAddr =
        (addr.isNotEmpty && addr != 'Current Location') ? addr : 'Selected location';
    final confirmed = await _showLocationConfirmationSheet(
      title: target == 'zone'
          ? 'Confirm Zone Location'
          : (target == 'from'
              ? context.l10n.safeRoute_confirmStartLocation
              : context.l10n.safeRoute_confirmEndLocation),
      locationName: displayAddr,
      fullAddress:
          '${pt.latitude.toStringAsFixed(5)}, ${pt.longitude.toStringAsFixed(5)}',
      accentColor: target == 'zone'
          ? SafetyA4Colors.primary
          : (target == 'from' ? SafetyA4Colors.success : SafetyA4Colors.danger),
    );
    if (!mounted) return;
    if (!confirmed) {
      _restorePrePickState(target: target);
      return;
    }
    setState(() {
      _isPickingOnMap = false;
      if (target == 'zone') {
        _hasCustomStartLocation = true;
        _draftZoneLatLng = pt;
        _draftFromLatLng = pt;
        _zoneSearchCtrl.text = displayAddr;
        _routeFromCtrl.text = displayAddr;
        if (_zoneNameCtrl.text.trim().isEmpty &&
            displayAddr != 'Selected location') {
          _zoneNameCtrl.text = displayAddr.split(',').first.trim();
        }
      } else if (target == 'from') {
        _hasCustomStartLocation = true;
        _draftFromLatLng = pt;
        _draftZoneLatLng = pt;
        _routeFromCtrl.text = displayAddr;
        _zoneSearchCtrl.text = displayAddr;
      } else {
        _draftToLatLng = pt;
        _routeToCtrl.text = displayAddr;
      }
    });
    _animateMapTo(
      pt,
      zoom: target == 'zone'
          ? _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble())
          : 14.5,
    );
    if (target == 'from' || target == 'to') {
      _refreshDraftRoutePreview();
    }
  }

  Future<void> _refreshDraftRoutePreview() async {
    if (_draftFromLatLng == null || _draftToLatLng == null) return;
    if (mounted) setState(() => _draftRoutePreviewPts = []);
    try {
      final dirs = await SafeModuleRepo.getDirections(
        originLat: _draftFromLatLng!.latitude,
        originLng: _draftFromLatLng!.longitude,
        destinationLat: _draftToLatLng!.latitude,
        destinationLng: _draftToLatLng!.longitude,
        mode: _draftRouteMode,
      );
      if (!mounted || dirs.isEmpty) return;
      final rawPts = dirs.first['points'];
      if (rawPts is List && rawPts.length >= 2) {
        final parsed = rawPts
            .whereType<Map>()
            .map((p) => LatLng(
                  (p['lat'] as num).toDouble(),
                  (p['lng'] as num).toDouble(),
                ))
            .toList();
        if (parsed.length >= 2 && mounted) {
          setState(() => _draftRoutePreviewPts = parsed);
        }
      }
    } catch (_) {}
  }

  Future<void> _updateRoutePointFromMap(
    LatLng pt, {
    required bool isStart,
    bool animateCamera = true,
  }) async {
    setState(() {
      if (isStart) {
        _hasCustomStartLocation = true;
        _draftFromLatLng = pt;
        _draftZoneLatLng = pt;
      } else {
        _draftToLatLng = pt;
      }
    });
    if (animateCamera) {
      _animateMapTo(pt);
    }
    _refreshDraftRoutePreview();
    final addr = await resolveSafeAddressFromLatLng(pt.latitude, pt.longitude);
    if (!mounted) return;
    if (addr.isNotEmpty && addr != 'Current Location') {
      setState(() {
        if (isStart) {
          _routeFromCtrl.text = addr;
        } else {
          _routeToCtrl.text = addr;
        }
      });
    } else if ((isStart ? _routeFromCtrl.text : _routeToCtrl.text).trim().isEmpty) {
      setState(() {
        if (isStart) {
          _routeFromCtrl.text = 'Selected location';
        } else {
          _routeToCtrl.text = 'Selected location';
        }
      });
    }
  }

  Future<void> _handleMapTap(LatLng pt, {bool animateCamera = true}) async {
    if (_sheetMode == _ComboSheetMode.zone) {
      setState(() {
        _hasCustomStartLocation = true;
        _draftZoneLatLng = pt;
        _draftFromLatLng = pt;
      });
      if (animateCamera) {
        _animateMapTo(pt);
      }
      final addr = await resolveSafeAddressFromLatLng(pt.latitude, pt.longitude);
      if (!mounted) return;
      if (addr.isNotEmpty && addr != 'Current Location') {
        setState(() {
          _zoneSearchCtrl.text = addr;
          _routeFromCtrl.text = addr;
          if (_zoneNameCtrl.text.trim().isEmpty) {
            _zoneNameCtrl.text = addr.split(',').first.trim();
          }
        });
      } else if (_zoneSearchCtrl.text.trim().isEmpty) {
        setState(() {
          _zoneSearchCtrl.text = 'Selected location';
          _routeFromCtrl.text = 'Selected location';
        });
      }
    } else if (_sheetMode == _ComboSheetMode.route) {
      await _updateRoutePointFromMap(
        pt,
        isStart: _routePickingStart,
        animateCamera: animateCamera,
      );
    }
  }

  Future<void> _saveZoneFromSheet() async {
    final name = _zoneNameCtrl.text.trim().isEmpty
        ? (_zoneSearchCtrl.text.trim().isEmpty
            ? 'Zone ${_items.where((e) => !e.isRoute).length + 1}'
            : _zoneSearchCtrl.text.trim())
        : _zoneNameCtrl.text.trim();

    final item = _ComboDraftItem(
      localId: _editingLocalId ?? 'z_${DateTime.now().millisecondsSinceEpoch}',
      existingId: _editingLocalId != null
          ? _items.firstWhereOrNull((e) => e.localId == _editingLocalId)?.existingId
          : null,
      isRoute: false,
      name: name,
      lat: _draftZoneLatLng.latitude,
      lng: _draftZoneLatLng.longitude,
      placeLabel: _zoneSearchCtrl.text.trim().isEmpty ? name : _zoneSearchCtrl.text.trim(),
      radiusMeters: _draftZoneRadius,
      scheduleEnabled: _formScheduleEnabled,
      activeDays: List<int>.from(_formActiveDays),
      startTime: _formStartTime,
      endTime: _formEndTime,
    );

    setState(() {
      final idx = _items.indexWhere((e) => e.localId == item.localId);
      if (idx >= 0) {
        _items[idx] = item;
      } else {
        _items.add(item);
      }
      if (!_isSingleEditMode) {
        _editingLocalId = null;
        _sheetMode = _ComboSheetMode.list;
      }
    });
    if (_isSingleEditMode) {
      await _activateCombo();
    }
  }

  Future<void> _saveRouteFromSheet() async {
    if (_draftFromLatLng == null || _draftToLatLng == null) {
      await SafeFeedbackDialog.showError(
        'Route Points Required',
        'Please set both From and To locations (search or tap on the map).',
      );
      return;
    }

    final fromLabel = _routeFromCtrl.text.trim().isEmpty ? 'Start' : _routeFromCtrl.text.trim();
    final toLabel = _routeToCtrl.text.trim().isEmpty ? 'Destination' : _routeToCtrl.text.trim();
    final routeName = '$fromLabel → $toLabel';

    List<LatLng> pts = [_draftFromLatLng!, _draftToLatLng!];
    try {
      final dirs = await SafeModuleRepo.getDirections(
        originLat: _draftFromLatLng!.latitude,
        originLng: _draftFromLatLng!.longitude,
        destinationLat: _draftToLatLng!.latitude,
        destinationLng: _draftToLatLng!.longitude,
        mode: _draftRouteMode,
      );
      if (dirs.isNotEmpty) {
        final rawPts = dirs.first['points'];
        if (rawPts is List && rawPts.length >= 2) {
          pts = rawPts
              .whereType<Map>()
              .map((p) => LatLng(
                    (p['lat'] as num).toDouble(),
                    (p['lng'] as num).toDouble(),
                  ))
              .toList();
        }
      }
    } catch (_) {}

    final item = _ComboDraftItem(
      localId: _editingLocalId ?? 'r_${DateTime.now().millisecondsSinceEpoch}',
      existingId: _editingLocalId != null
          ? _items.firstWhereOrNull((e) => e.localId == _editingLocalId)?.existingId
          : null,
      isRoute: true,
      name: routeName,
      originName: fromLabel,
      originLat: _draftFromLatLng!.latitude,
      originLng: _draftFromLatLng!.longitude,
      destName: toLabel,
      destLat: _draftToLatLng!.latitude,
      destLng: _draftToLatLng!.longitude,
      corridorWidthMeters: _draftCorridorWidth,
      routeMode: _draftRouteMode,
      routePoints: pts,
      scheduleEnabled: _formScheduleEnabled,
      activeDays: List<int>.from(_formActiveDays),
      startTime: _formStartTime,
      endTime: _formEndTime,
    );

    setState(() {
      final idx = _items.indexWhere((e) => e.localId == item.localId);
      if (idx >= 0) {
        _items[idx] = item;
      } else {
        _items.add(item);
      }
      if (!_isSingleEditMode) {
        _editingLocalId = null;
        _sheetMode = _ComboSheetMode.list;
      }
    });
    if (_isSingleEditMode) {
      await _activateCombo();
    }
  }

  void _deleteEditingItem() {
    if (_editingLocalId == null) return;
    setState(() {
      _items.removeWhere((e) => e.localId == _editingLocalId);
      _editingLocalId = null;
      _sheetMode = _items.isEmpty ? _ComboSheetMode.empty : _ComboSheetMode.list;
    });
  }

  Future<void> _activateCombo() async {
    if (_items.isEmpty || _isActivating) return;
    setState(() => _isActivating = true);
    try {
      for (final item in _items) {
        if (!item.isRoute) {
          final payload = <String, dynamic>{
            'name': item.name,
            'targetType': _isGroup ? 'group' : 'single',
            if (_isGroup && _zoneCtrl.selectedGroupId.value != null)
              'groupId': _zoneCtrl.selectedGroupId.value,
            if (!_isGroup && _zoneCtrl.selectedTargetUserId.value != null)
              'targetUserId': _zoneCtrl.selectedTargetUserId.value,
            'zoneShape': 'circle',
            'centerLat': item.lat,
            'centerLng': item.lng,
            'radiusMeters': item.radiusMeters,
            'scheduleEnabled': item.scheduleEnabled,
            'startTime': item.startTime,
            'endTime': item.endTime,
            'activeDays': item.activeDays,
            'notificationTimerMinutes': _alertIntervalMinutes,
            'isCombo': true,
          };
          if (item.existingId != null) {
            await SafeModuleRepo.updateSafeZone(item.existingId!, payload);
          } else {
            await SafeModuleRepo.createSafeZone(payload);
          }
        } else {
          final routePts = item.routePoints.length >= 2
              ? item.routePoints
              : <LatLng>[
                  if (item.originLat != null && item.originLng != null)
                    LatLng(item.originLat!, item.originLng!),
                  if (item.destLat != null && item.destLng != null)
                    LatLng(item.destLat!, item.destLng!),
                ];
          final payload = <String, dynamic>{
            'name': item.name,
            'targetType': _isGroup ? 'group' : 'single',
            if (_isGroup && _zoneCtrl.selectedGroupId.value != null)
              'groupId': _zoneCtrl.selectedGroupId.value,
            if (!_isGroup && _zoneCtrl.selectedTargetUserId.value != null)
              'targetUserId': _zoneCtrl.selectedTargetUserId.value,
            'originName': item.originName,
            'originLat': item.originLat,
            'originLng': item.originLng,
            'destinationName': item.destName,
            'destinationLat': item.destLat,
            'destinationLng': item.destLng,
            'waypoints': routePts
                .map((p) => {'lat': p.latitude, 'lng': p.longitude})
                .toList(),
            'corridorRadiusMeters': item.corridorWidthMeters,
            'routeMode': item.routeMode,
            'scheduleEnabled': item.scheduleEnabled,
            'startTime': item.startTime,
            'endTime': item.endTime,
            'activeDays': item.activeDays,
            'notificationTimerMinutes': _alertIntervalMinutes,
            'isCombo': true,
          };
          if (item.existingId != null) {
            await SafeModuleRepo.updateSafeRoute(item.existingId!, payload);
          } else {
            await SafeModuleRepo.createSafeRoute(payload);
          }
        }
      }

      await _dashCtrl.loadDashboardData();
      if (!mounted) return;
      if (_isComboEditMode) {
        await SafeFeedbackDialog.showSuccess(
          'Combo Updated',
          'Your Combo plan has been updated.',
        );
        Get.back(result: true);
        return;
      }
      setState(() {
        _isActivating = false;
        _step = 4; // Screen 10: Combo active
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isActivating = false);
      final msg = e.toString();
      if (msg.contains('Plan Required') ||
          msg.contains('Free Trial') ||
          msg.contains('402') ||
          msg.contains('403')) {
        await SafeFeedbackDialog.showError(
          'Combo Plan Required',
          msg.replaceFirst('Exception: ', ''),
        );
        Get.to(() => const SafePlansScreen(initialFeatureType: 'combo'));
      } else {
        await SafeFeedbackDialog.showError('Activation Failed', e);
      }
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = isStart ? _formStartTime : _formEndTime;
    final mins = _toMinutes(current) ?? 540;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: mins ~/ 60, minute: mins % 60),
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: false),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    setState(() {
      if (isStart) {
        _formStartTime = formatted;
      } else {
        _formEndTime = formatted;
      }
    });
  }

  String get _selectedTargetSummary {
    if (_isGroup) {
      final g = _zoneCtrl.availableGroups.firstWhereOrNull(
        (e) => e.id == _zoneCtrl.selectedGroupId.value,
      );
      final memberCount = _zoneCtrl.availableMembers
          .where((m) =>
              m.groupId == _zoneCtrl.selectedGroupId.value ||
              m.groupIds.contains(_zoneCtrl.selectedGroupId.value))
          .length;
      final name = g?.groupName ?? _zoneCtrl.selectedGroup.value;
      return '$name${memberCount > 0 ? ' · $memberCount members' : ''}';
    }
    return _zoneCtrl.selectedIndividualMember.value;
  }

  @override
  Widget build(BuildContext context) {
    if (_step == 4) {
      return _buildComboActiveScreen();
    }

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildStepper(),
            Expanded(
              child: _step == 0
                  ? _buildWhoStep()
                  : _step == 1
                      ? _buildPickTargetStep()
                      : _step == 2
                          ? _buildMapAndTimeStep()
                          : _buildReviewStep(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 8.h),
      child: Row(
        children: [
          AppBackButton(
            onTap: () {
            if (_step == 1) {
              if (_step == 1) {
                setState(() => _step = 0);
              }
            } else if (_step == 2 && !_isComboEditMode) {
              setState(() => _step = 1);
            } else if (_step == 3) {
              setState(() => _step = 2);
            } else {
              Get.back();
            }
            },
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isComboEditMode ? 'Edit Combo' : 'Create Combo',
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                Text(
                  'Safe Zone + Safe Route on one map',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepper() {
    final activeStepIdx = _step <= 1 ? 1 : (_step == 2 ? 2 : 3);
    return Padding(
      padding: EdgeInsets.fromLTRB(20.w, 2.h, 20.w, 10.h),
      child: Row(
        children: [
          _stepNode(1, 'Target', activeStepIdx),
          _stepLine(activeStepIdx > 1),
          _stepNode(2, 'Map + Time', activeStepIdx),
          _stepLine(activeStepIdx > 2),
          _stepNode(3, 'Review', activeStepIdx),
        ],
      ),
    );
  }

  Widget _stepNode(int num, String label, int activeStepIdx) {
    final done = activeStepIdx > num;
    final active = activeStepIdx == num;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24.w,
          height: 24.w,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? SafetyA4Colors.success
                : active
                    ? SafetyA4Colors.primary
                    : Colors.white,
            border: Border.all(
              color: done
                  ? SafetyA4Colors.success
                  : active
                      ? SafetyA4Colors.primary
                      : SafetyA4Colors.border,
            ),
          ),
          alignment: Alignment.center,
          child: done
              ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
              : Text(
                  '$num',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : SafetyA4Colors.textSecondary,
                  ),
                ),
        ),
        SizedBox(height: 3.h),
        Text(
          label,
          style: TextStyle(
            fontSize: 10.sp,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? SafetyA4Colors.primary
                : SafetyA4Colors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _stepLine(bool done) {
    return Expanded(
      child: Container(
        height: 2,
        margin: EdgeInsets.only(bottom: 14.h, left: 6.w, right: 6.w),
        color: done ? SafetyA4Colors.success : SafetyA4Colors.border,
      ),
    );
  }

  // Screen 2: Step 1 · Who
  Widget _buildWhoStep() {
    return Obx(() {
      final quota = _dashCtrl.checkPlanQuota(
        featureType: 'combo',
        planType: _isGroup ? 'group' : 'single',
        isEditing: _isSingleEditMode,
      );
      return Padding(
        padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'WHO IS THIS COMBO FOR?',
              style: TextStyle(
                fontSize: 11.sp,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(height: 12.h),
            _whoOptionCard(
              icon: Icons.person_outline_rounded,
              title: 'Single person',
              subtitle: 'One member, their own zones and routes',
              selected: !_isGroup,
              onTap: () => setState(() => _isGroup = false),
            ),
            SizedBox(height: 10.h),
            _whoOptionCard(
              icon: Icons.groups_rounded,
              title: 'Group',
              subtitle: 'Same zones and routes for everyone in a group',
              selected: _isGroup,
              onTap: () => setState(() => _isGroup = true),
            ),
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: quota.isBlocked
                    ? SafetyA4Colors.dangerSoft
                    : SafetyA4Colors.primarySoft,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Row(
                children: [
                  Icon(
                    quota.isBlocked
                        ? Icons.warning_amber_rounded
                        : Icons.verified_outlined,
                    size: 18,
                    color: quota.isBlocked
                        ? SafetyA4Colors.danger
                        : SafetyA4Colors.primary,
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      quota.isBlocked
                          ? (quota.blockingReason ?? quota.summaryText)
                          : quota.summaryText,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: quota.isBlocked
                            ? SafetyA4Colors.danger
                            : SafetyA4Colors.primary,
                      ),
                    ),
                  ),
                  if (!quota.hasEntitlement)
                    TextButton(
                      onPressed: () => Get.to(
                          () => const SafePlansScreen(initialFeatureType: 'combo')),
                      child: const Text('Plans'),
                    ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: () {
                  if (quota.isBlocked) {
                    _promptQuotaBlocked(quota, title: 'Combo Plan Required');
                    return;
                  }
                  setState(() => _step = 1);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafetyA4Colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(
                  'Next',
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _whoOptionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42.w,
              height: 42.w,
              decoration: BoxDecoration(
                color: selected
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.background,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected
                  ? SafetyA4Colors.primary
                  : SafetyA4Colors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  // Screen 3: Pick Group / Member
  Widget _buildPickTargetStep() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 8.h),
          child: TextField(
            controller: _targetSearchCtrl,
            onChanged: (v) => setState(() => _targetSearch = v.trim().toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: _isGroup ? 'Search groups' : 'Search members',
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.symmetric(vertical: 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: SafetyA4Colors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide(color: SafetyA4Colors.border),
              ),
            ),
          ),
        ),
        Expanded(
          child: Obx(() {
            final selectedUserId = _zoneCtrl.selectedTargetUserId.value;
            final selectedGroupId = _zoneCtrl.selectedGroupId.value;
            final isLoading = _zoneCtrl.isLoadingTargets.value;
            final allMembers = _zoneCtrl.availableMembers.toList();
            final allGroups = _zoneCtrl.availableGroups.toList();

            if (isLoading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!_isGroup) {
              ContactNameResolver.instance.version.value;
              final list = allMembers.where((m) {
                if (_targetSearch.isEmpty) return true;
                final resolved = ContactNameResolver.instance
                    .resolve(phone: m.mobileNo, dbName: m.name)
                    .toLowerCase();
                return resolved.contains(_targetSearch) ||
                    m.name.toLowerCase().contains(_targetSearch) ||
                    m.mobileNo.toLowerCase().contains(_targetSearch);
              }).toList();
              return ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                itemCount: list.length,
                itemBuilder: (_, i) {
                  final m = list[i];
                  final sel = selectedUserId == m.userId;
                  final displayName = ContactNameResolver.instance.resolve(
                    phone: m.mobileNo,
                    dbName: m.name,
                  );
                  return _targetTile(
                    initials: displayName.isNotEmpty
                        ? displayName[0].toUpperCase()
                        : 'M',
                    title: displayName,
                    subtitle: m.mobileNo,
                    isPrivateMode: !m.locationSharing,
                    selected: sel,
                    onTap: () => _zoneCtrl.selectMember(m),
                  );
                },
              );
            }
            final groups = allGroups.where((g) {
              if (_targetSearch.isEmpty) return true;
              return g.groupName.toLowerCase().contains(_targetSearch);
            }).toList();
            return ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              itemCount: groups.length,
              itemBuilder: (_, i) {
                final g = groups[i];
                final sel = selectedGroupId == g.id;
                final count = allMembers
                    .where((m) => m.groupId == g.id || m.groupIds.contains(g.id))
                    .length;
                return _targetTile(
                  initials: g.groupName.length >= 2
                      ? g.groupName.substring(0, 2).toUpperCase()
                      : g.groupName.toUpperCase(),
                  title: g.groupName,
                  subtitle: '$count members',
                  selected: sel,
                  onTap: () => _zoneCtrl.selectGroup(g),
                );
              },
            );
          }),
        ),
        Obx(() {
          final hasSelection = _isGroup
              ? _zoneCtrl.selectedGroupId.value != null
              : _zoneCtrl.selectedTargetUserId.value != null;
          final groupMemberCount = _isGroup && _zoneCtrl.selectedGroupId.value != null
              ? _zoneCtrl.availableMembers
                  .where((m) =>
                      m.groupId == _zoneCtrl.selectedGroupId.value ||
                      m.groupIds.contains(_zoneCtrl.selectedGroupId.value))
                  .length
              : 1;
          final targetQuota = hasSelection
              ? _dashCtrl.checkPlanQuota(
                  featureType: 'combo',
                  planType: _isGroup ? 'group' : 'single',
                  groupId: _zoneCtrl.selectedGroupId.value,
                  selectedMembersCount: groupMemberCount,
                  isEditing: _isSingleEditMode,
                )
              : null;
          return Container(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 14.h),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: SafetyA4Colors.border)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasSelection) ...[
                  Text(
                    targetQuota?.isBlocked == true
                        ? (targetQuota!.blockingReason ?? '')
                        : '✓ $_selectedTargetSummary selected · ${targetQuota?.summaryText ?? ''}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w600,
                      color: targetQuota?.isBlocked == true
                          ? SafetyA4Colors.danger
                          : SafetyA4Colors.primary,
                    ),
                  ),
                  SizedBox(height: 8.h),
                ],
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => setState(() => _step = 0),
                        style: OutlinedButton.styleFrom(
                          minimumSize: Size.fromHeight(46.h),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r)),
                        ),
                        child: const Text('Back'),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        onPressed: () {
                          if (!hasSelection) {
                            SafeFeedbackDialog.showError(
                              _isGroup ? 'Select Group' : 'Select Member',
                              _isGroup
                                  ? 'Please select a group to continue.'
                                  : 'Please select a member to continue.',
                            );
                            return;
                          }
                          if (targetQuota != null && targetQuota.isBlocked) {
                            _promptQuotaBlocked(targetQuota);
                            return;
                          }
                          setState(() => _step = 2);
                        },
                        style: ElevatedButton.styleFrom(
                          minimumSize: Size.fromHeight(46.h),
                          backgroundColor: SafetyA4Colors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14.r)),
                        ),
                        child: const Text('Next'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _targetTile({
    required String initials,
    required String title,
    required String subtitle,
    bool isPrivateMode = false,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.only(bottom: 8.h),
      elevation: 0,
      color: selected ? SafetyA4Colors.primarySoft : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14.r),
        side: BorderSide(
          color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: SafetyA4Colors.primary.withValues(alpha: 0.14),
          child: Text(
            initials,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.primary,
            ),
          ),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w700),
              ),
            ),
            if (isPrivateMode) ...[
              SizedBox(width: 6.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  'Private Mode',
                  style: TextStyle(
                    fontSize: 9.5.sp,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ],
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11.5.sp, color: SafetyA4Colors.textSecondary),
        ),
        trailing: Icon(
          selected
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected
              ? SafetyA4Colors.primary
              : SafetyA4Colors.textSecondary,
        ),
      ),
    );
  }

  // Screens 4, 5, 6, 7, 8: Step 2 · One map + Time
  Widget _buildMapAndTimeStep() {
    final circles = <Circle>{};
    final polylines = <Polyline>{};
    final markers = <Marker>{};

    final canTapSavedToEdit =
        _sheetMode == _ComboSheetMode.empty || _sheetMode == _ComboSheetMode.list;

    for (final item in _items) {
      if (item.localId == _editingLocalId) continue;
      if (!item.isRoute && item.lat != null && item.lng != null) {
        final pos = LatLng(item.lat!, item.lng!);
        circles.add(Circle(
          circleId: CircleId('item_c_${item.localId}'),
          center: pos,
          radius: item.radiusMeters.toDouble(),
          fillColor: SafetyA4Colors.primary.withValues(alpha: 0.14),
          strokeColor: SafetyA4Colors.primary,
          strokeWidth: 2,
        ));
        markers.add(Marker(
          markerId: MarkerId('item_m_${item.localId}'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueViolet),
          infoWindow: InfoWindow(title: item.name),
          onTap: () => canTapSavedToEdit
              ? _openEditSheet(item)
              : _handleMapTap(pos),
        ));
      } else if (item.isRoute && item.routePoints.length >= 2) {
        polylines.add(Polyline(
          polylineId: PolylineId('item_p_${item.localId}'),
          points: item.routePoints,
          color: const Color(0xFFEA580C),
          width: 4,
        ));
        markers.add(Marker(
          markerId: MarkerId('item_rs_${item.localId}'),
          position: item.routePoints.first,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
          infoWindow: InfoWindow(title: '${item.name} (Start)'),
          onTap: () => canTapSavedToEdit
              ? _openEditSheet(item)
              : _handleMapTap(item.routePoints.first),
        ));
        markers.add(Marker(
          markerId: MarkerId('item_re_${item.localId}'),
          position: item.routePoints.last,
          icon:
              BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
          infoWindow: InfoWindow(title: '${item.name} (End)'),
          onTap: () => canTapSavedToEdit
              ? _openEditSheet(item)
              : _handleMapTap(item.routePoints.last),
        ));
      }
    }

    if (_sheetMode == _ComboSheetMode.zone) {
      circles.add(Circle(
        circleId: const CircleId('draft_zone_c'),
        center: _draftZoneLatLng,
        radius: _draftZoneRadius.toDouble(),
        fillColor: SafetyA4Colors.primary.withValues(alpha: 0.2),
        strokeColor: SafetyA4Colors.primary,
        strokeWidth: 3,
      ));
    } else if (_sheetMode == _ComboSheetMode.route) {
      if (_draftToLatLng != null) {
        markers.add(Marker(
          markerId: const MarkerId('draft_r_to'),
          position: _draftToLatLng!,
          draggable: true,
          onDragEnd: (pt) => _updateRoutePointFromMap(pt, isStart: false),
          onTap: () => setState(() => _routePickingStart = false),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ));
      }
      if (_draftFromLatLng != null && _draftToLatLng != null) {
        final previewPts = _draftRoutePreviewPts.length >= 2
            ? _draftRoutePreviewPts
            : [_draftFromLatLng!, _draftToLatLng!];
        polylines.add(Polyline(
          polylineId: const PolylineId('draft_r_line'),
          points: previewPts,
          color: SafetyA4Colors.routeBlue,
          width: 5,
        ));
      }
    }

    final bottomPad = (_sheetMode == _ComboSheetMode.zone ||
            _sheetMode == _ComboSheetMode.route)
        ? 368.h
        : 185.h;

    return Stack(
      children: [
        GoogleMap(
          mapType: _mapType,
          initialCameraPosition: CameraPosition(
            target: _draftFromLatLng ?? _draftZoneLatLng,
            zoom: _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
          ),
          padding: EdgeInsets.only(top: 56.h, bottom: bottomPad),
          onMapCreated: (c) {
            _mapCtrl = c;
            final startPt = _draftFromLatLng ?? _draftZoneLatLng;
            _animateMapTo(
              startPt,
              zoom: _sheetMode == _ComboSheetMode.route
                  ? 14.5
                  : _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
            );
          },
          myLocationEnabled: _zoneCtrl.hasLocationPermission.value,
          circles: circles,
          polylines: polylines,
          markers: markers,
          onCameraMoveStarted: () {
            if (_sheetMode == _ComboSheetMode.zone ||
                _sheetMode == _ComboSheetMode.route) {
              _hasPannedMap = false;
              if (!_isCameraMoving) {
                setState(() => _isCameraMoving = true);
              }
            }
          },
          onCameraMove: (camPos) {
            if (_sheetMode == _ComboSheetMode.zone) {
              _hasPannedMap = true;
              _cameraCenter = camPos.target;
              setState(() => _draftZoneLatLng = camPos.target);
            } else if (_sheetMode == _ComboSheetMode.route) {
              _hasPannedMap = true;
              _cameraCenter = camPos.target;
            }
          },
          onCameraIdle: () {
            if (_isCameraMoving) {
              setState(() => _isCameraMoving = false);
            }
            if (_suppressNextCameraIdle) {
              _suppressNextCameraIdle = false;
              _hasPannedMap = false;
              return;
            }
            if (!_hasPannedMap || _cameraCenter == null) return;
            _hasPannedMap = false;
            final target = _cameraCenter!;
            _cameraGeocodeDebounce?.cancel();
            _cameraGeocodeDebounce =
                Timer(const Duration(milliseconds: 350), () async {
              if (!mounted) return;
              if (_sheetMode == _ComboSheetMode.zone) {
                await _handleMapTap(target, animateCamera: false);
              } else if (_sheetMode == _ComboSheetMode.route) {
                if (_routePickingStart) {
                  await _confirmPickedLocationFromMap(target, target: 'from');
                } else {
                  await _updateRoutePointFromMap(
                    target,
                    isStart: false,
                    animateCamera: false,
                  );
                }
              }
            });
          },
          onTap: (pt) {
            if (_isPickingOnMap ||
                (_sheetMode == _ComboSheetMode.route && _routePickingStart)) {
              final pickTarget = _sheetMode == _ComboSheetMode.route
                  ? (_routePickingStart ? 'from' : 'to')
                  : 'zone';
              _confirmPickedLocationFromMap(pt, target: pickTarget);
              return;
            }
            _handleMapTap(pt);
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),
        if (_sheetMode == _ComboSheetMode.zone ||
            _sheetMode == _ComboSheetMode.route ||
            ((_sheetMode == _ComboSheetMode.empty ||
                    _sheetMode == _ComboSheetMode.list) &&
                _items.isEmpty))
          Positioned.fill(
            child: SafeRapidoCenterPin(
              color: _sheetMode == _ComboSheetMode.zone
                  ? SafetyA4Colors.primary
                  : (_sheetMode == _ComboSheetMode.route && !_routePickingStart
                      ? SafetyA4Colors.danger
                      : SafetyA4Colors.success),
              stemColor: _sheetMode == _ComboSheetMode.zone
                  ? SafetyA4Colors.primaryDark
                  : SafetyA4Colors.textPrimary,
              topPadding: 56.h,
              bottomPadding: bottomPad,
              isMoving: _isCameraMoving,
            ),
          ),
        // Top floating + Zone / + Route pills
        Positioned(
          top: 10.h,
          left: 12.w,
          child: Row(
            children: [
              _mapFloatingPill(
                label: '+ Zone',
                selected: _sheetMode == _ComboSheetMode.zone,
                onTap: _openNewZoneSheet,
              ),
              SizedBox(width: 8.w),
              _mapFloatingPill(
                label: '+ Route',
                selected: _sheetMode == _ComboSheetMode.route,
                onTap: _openNewRouteSheet,
              ),
            ],
          ),
        ),
        // Top right floating map controls (Zoom + / - / Current Location)
        Positioned(
          top: 10.h,
          right: 12.w,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () {
                    _suppressNextCameraIdle = true;
                    _mapCtrl?.animateCamera(CameraUpdate.zoomIn());
                  },
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14.r)),
                  child: Padding(
                    padding: EdgeInsets.all(9.r),
                    child: const Icon(Icons.add_rounded, size: 20),
                  ),
                ),
                Container(width: 26.w, height: 1, color: SafetyA4Colors.border),
                InkWell(
                  onTap: () {
                    _suppressNextCameraIdle = true;
                    _mapCtrl?.animateCamera(CameraUpdate.zoomOut());
                  },
                  child: Padding(
                    padding: EdgeInsets.all(9.r),
                    child: const Icon(Icons.remove_rounded, size: 20),
                  ),
                ),
                Container(width: 26.w, height: 1, color: SafetyA4Colors.border),
                InkWell(
                  onTap: () => setState(() {
                    _mapType = _mapType == MapType.normal
                        ? MapType.hybrid
                        : MapType.normal;
                  }),
                  child: Padding(
                    padding: EdgeInsets.all(9.r),
                    child: Icon(
                      _mapType == MapType.normal
                          ? Icons.layers_outlined
                          : Icons.map_outlined,
                      size: 20,
                      color: _mapType == MapType.hybrid
                          ? SafetyA4Colors.primary
                          : SafetyA4Colors.textPrimary,
                    ),
                  ),
                ),
                Container(width: 26.w, height: 1, color: SafetyA4Colors.border),
                InkWell(
                  onTap: _useCurrentLocationOnMap,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(14.r)),
                  child: Padding(
                    padding: EdgeInsets.all(9.r),
                    child: _isLocating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location_rounded,
                            size: 20, color: SafetyA4Colors.primary),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Bottom floating sheet
        Positioned(
          left: 10.w,
          right: 10.w,
          bottom: 10.h,
          child: _buildBottomSheetCard(),
        ),
      ],
    );
  }

  Widget _mapFloatingPill({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? SafetyA4Colors.primary : Colors.white,
      borderRadius: BorderRadius.circular(20.r),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : SafetyA4Colors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomSheetCard() {
    return Container(
      constraints: BoxConstraints(maxHeight: 360.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: _sheetMode == _ComboSheetMode.empty
          ? _buildEmptySheet()
          : _sheetMode == _ComboSheetMode.zone
              ? _buildZoneSheet()
              : _sheetMode == _ComboSheetMode.route
                  ? _buildRouteSheet()
                  : _buildOnThisMapSheet(),
    );
  }

  // Screen 4: Empty state sheet
  Widget _buildEmptySheet() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Add zones and routes',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4.h),
        Text(
          'Set the place and its time together. Add as many as you need.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5.sp, color: SafetyA4Colors.textSecondary),
        ),
        SizedBox(height: 12.h),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _openNewZoneSheet,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('+ Zone'),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: OutlinedButton(
                onPressed: _openNewRouteSheet,
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('+ Route'),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _step = 1),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('Back'),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _items.isEmpty ? null : () => setState(() => _step = 3),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafetyA4Colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('Next'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Screen 5 & 8: + Zone · place + time
  Widget _buildZoneSheet() {
    final isEdit = _editingLocalId != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _badgeLetter('Z', SafetyA4Colors.primarySoft, SafetyA4Colors.primary),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                isEdit ? 'Edit zone' : 'New zone',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 15.sp.clamp(14.0, 17.0),
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
            ),
            if (isEdit) ...[
              TextButton(
                onPressed: _deleteEditingItem,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
              SizedBox(width: 4.w),
            ],
            InkWell(
              borderRadius: BorderRadius.circular(20.r),
              onTap: () => setState(() {
                _isPickingOnMap = false;
                _hasPannedMap = false;
                _editingLocalId = null;
                _sheetMode = _items.isEmpty
                    ? _ComboSheetMode.empty
                    : _ComboSheetMode.list;
              }),
              child: Padding(
                padding: EdgeInsets.all(6.w),
                child: Icon(
                  Icons.close_rounded,
                  size: 20.sp,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => _openPlaceSearchModal(target: 'zone'),
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 11.h),
              decoration: BoxDecoration(
                color: SafetyA4Colors.background,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(color: SafetyA4Colors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded,
                      size: 18, color: SafetyA4Colors.primary),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      _zoneSearchCtrl.text.trim().isNotEmpty
                          ? _zoneSearchCtrl.text.trim()
                          : 'Search place or tap map...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: _zoneSearchCtrl.text.trim().isNotEmpty
                            ? SafetyA4Colors.textPrimary
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(Icons.my_location_rounded,
                      size: 16, color: SafetyA4Colors.primary),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _zoneNameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Name',
                    hintText: 'Office',
                    isDense: true,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10.r)),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 10.h),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.background,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: Text(
                  'Radius $_draftZoneRadius m',
                  style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          Slider(
            min: 50,
            max: 5000,
            divisions: 99,
            value: _draftZoneRadius.toDouble().clamp(50, 5000),
            onChanged: (v) {
              setState(() => _draftZoneRadius = (v ~/ 50) * 50);
              _animateMapTo(
                _draftZoneLatLng,
                zoom: _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
              );
            },
          ),
          SizedBox(
            height: 34.h,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [50, 100, 250, 500, 1000, 2000, 5000].map((r) {
                final sel = _draftZoneRadius == r;
                final lbl = r >= 1000 ? '${r ~/ 1000} km' : '$r m';
                return Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: InkWell(
                    onTap: () {
                      setState(() => _draftZoneRadius = r);
                      _animateMapTo(
                        _draftZoneLatLng,
                        zoom: _zoneCtrl.getZoomLevel(r.toDouble()),
                      );
                    },
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 7.h,
                      ),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: sel
                            ? SafetyA4Colors.primarySoft
                            : SafetyA4Colors.background,
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(
                          color: sel
                              ? SafetyA4Colors.primary
                              : SafetyA4Colors.border,
                          width: sel ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        lbl,
                        style: TextStyle(
                          fontFamily: sel
                              ? FontFamily.interBold
                              : FontFamily.interMedium,
                          fontSize: 11.5.sp,
                          fontWeight: sel ? FontWeight.w700 : FontWeight.w600,
                          color: sel
                              ? SafetyA4Colors.primaryDark
                              : SafetyA4Colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          SizedBox(height: 4.h),
          _buildScheduleControls(),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton(
              onPressed: _saveZoneFromSheet,
              style: ElevatedButton.styleFrom(
                backgroundColor: SafetyA4Colors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
                child: Text(isEdit ? 'Save changes' : 'Save zone'),
              ),
            ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // Screen 6 & 8: + Route · path + time
  Widget _buildRouteSheet() {
    final isEdit = _editingLocalId != null;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _badgeLetter('R', const Color(0xFFFFEDD5), const Color(0xFFEA580C)),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                isEdit
                    ? (_routeFromCtrl.text.isNotEmpty
                        ? '${_routeFromCtrl.text} → ${_routeToCtrl.text}'
                        : 'Edit route')
                    : 'New route',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 15.sp.clamp(14.0, 17.0),
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
            ),
            if (isEdit) ...[
              TextButton(
                onPressed: _deleteEditingItem,
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('Delete', style: TextStyle(color: Colors.red)),
              ),
              SizedBox(width: 4.w),
            ],
            InkWell(
              borderRadius: BorderRadius.circular(20.r),
              onTap: () => setState(() {
                _isPickingOnMap = false;
                _hasPannedMap = false;
                _editingLocalId = null;
                _sheetMode = _items.isEmpty
                    ? _ComboSheetMode.empty
                    : _ComboSheetMode.list;
              }),
              child: Padding(
                padding: EdgeInsets.all(6.w),
                child: Icon(
                  Icons.close_rounded,
                  size: 20.sp,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () {
                    setState(() => _routePickingStart = true);
                    _openPlaceSearchModal(target: 'from');
                  },
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: SafetyA4Colors.background,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: _routePickingStart
                      ? SafetyA4Colors.primary
                      : SafetyA4Colors.border,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 11, color: Colors.green),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      _routeFromCtrl.text.trim().isNotEmpty
                          ? _routeFromCtrl.text.trim()
                          : 'From (search or tap map)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: _routeFromCtrl.text.trim().isNotEmpty
                            ? SafetyA4Colors.textPrimary
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(Icons.search_rounded,
                      size: 16, color: SafetyA4Colors.primary),
                ],
              ),
            ),
          ),
          Row(
            children: [
              const Expanded(child: SizedBox.shrink()),
              IconButton(
                tooltip: context.l10n.safeRoute_swapStartEnd,
                onPressed: _swapRoutePoints,
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.swap_vert_rounded,
                  size: 19,
                  color: SafetyA4Colors.primary,
                ),
              ),
            ],
          ),
          InkWell(
            onTap: () {
              setState(() => _routePickingStart = false);
              _openPlaceSearchModal(target: 'to');
            },
            borderRadius: BorderRadius.circular(10.r),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
              decoration: BoxDecoration(
                color: SafetyA4Colors.background,
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                  color: !_routePickingStart
                      ? SafetyA4Colors.primary
                      : SafetyA4Colors.border,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 11, color: Colors.red),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      _routeToCtrl.text.trim().isNotEmpty
                          ? _routeToCtrl.text.trim()
                          : 'To (search or tap map)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: _routeToCtrl.text.trim().isNotEmpty
                            ? SafetyA4Colors.textPrimary
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ),
                  const Icon(Icons.search_rounded,
                      size: 16, color: SafetyA4Colors.primary),
                ],
              ),
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              for (int idx = 0; idx < 3; idx++) ...[
                if (idx > 0) SizedBox(width: 8.w),
                Expanded(
                  child: () {
                    final modes = [
                      ('driving', 'Car', Icons.directions_car_rounded),
                      ('bike', 'Bike', Icons.two_wheeler_rounded),
                      ('walking', 'Walk', Icons.directions_walk_rounded),
                    ];
                    final m = modes[idx];
                    final sel = _draftRouteMode == m.$1;
                    return InkWell(
                      onTap: () {
                        setState(() => _draftRouteMode = m.$1);
                        _refreshDraftRoutePreview();
                      },
                      borderRadius: BorderRadius.circular(10.r),
                      child: Container(
                        padding: EdgeInsets.symmetric(vertical: 8.h),
                        decoration: BoxDecoration(
                          color: sel
                              ? SafetyA4Colors.primarySoft
                              : SafetyA4Colors.background,
                          borderRadius: BorderRadius.circular(10.r),
                          border: Border.all(
                            color: sel
                                ? SafetyA4Colors.primary
                                : SafetyA4Colors.border,
                            width: sel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              m.$3,
                              size: 16.sp,
                              color: sel
                                  ? SafetyA4Colors.primaryDark
                                  : SafetyA4Colors.textSecondary,
                            ),
                            SizedBox(width: 5.w),
                            Text(
                              m.$2,
                              style: TextStyle(
                                fontFamily: sel
                                    ? FontFamily.interBold
                                    : FontFamily.interMedium,
                                fontSize: 12.sp,
                                fontWeight:
                                    sel ? FontWeight.w700 : FontWeight.w600,
                                color: sel
                                    ? SafetyA4Colors.primaryDark
                                    : SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }(),
                ),
              ],
            ],
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              Text('Corridor width', style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w600)),
              Expanded(
                child: Slider(
                  min: 50,
                  max: 1000,
                  divisions: 19,
                  value: _draftCorridorWidth.toDouble().clamp(50, 1000),
                  onChanged: (v) => setState(() => _draftCorridorWidth = v.round()),
                ),
              ),
              Text('$_draftCorridorWidth m',
                  style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w700)),
            ],
          ),
          _buildScheduleControls(),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: ElevatedButton(
              onPressed: _saveRouteFromSheet,
              style: ElevatedButton.styleFrom(
                backgroundColor: SafetyA4Colors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r)),
              ),
              child: Text(isEdit ? 'Save changes' : 'Save route'),
            ),
          ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleControls() {
    const dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Active time',
          style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 8.h),
        if (_formScheduleEnabled) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(7, (d) {
              final active = _formActiveDays.contains(d);
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (active && _formActiveDays.length > 1) {
                      _formActiveDays.remove(d);
                    } else if (!active) {
                      _formActiveDays.add(d);
                    }
                  });
                },
                child: Container(
                  width: 32.w,
                  height: 32.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? SafetyA4Colors.primary : SafetyA4Colors.background,
                  ),
                  child: Text(
                    dayLabels[d],
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: active ? Colors.white : SafetyA4Colors.textSecondary,
                    ),
                  ),
                ),
              );
            }),
          ),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _pickTime(isStart: true),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      border: Border.all(color: SafetyA4Colors.border),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Start', style: TextStyle(fontSize: 10.sp, color: SafetyA4Colors.textSecondary)),
                        Text(formatSafeTime12h(_formStartTime), style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: InkWell(
                  onTap: () => _pickTime(isStart: false),
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      border: Border.all(color: SafetyA4Colors.border),
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('End', style: TextStyle(fontSize: 10.sp, color: SafetyA4Colors.textSecondary)),
                        Text(formatSafeTime12h(_formEndTime), style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  // Screen 7: On this map list
  Widget _buildOnThisMapSheet() {
    final zCount = _items.where((e) => !e.isRoute).length;
    final rCount = _items.where((e) => e.isRoute).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text('On this map', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
            const Spacer(),
            Text(
              '$zCount zones · $rCount routes',
              style: TextStyle(fontSize: 11.5.sp, color: SafetyA4Colors.textSecondary),
            ),
          ],
        ),
        SizedBox(height: 8.h),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _items.length,
            separatorBuilder: (_, __) => SizedBox(height: 6.h),
            itemBuilder: (_, i) {
              final item = _items[i];
              final sched = item.scheduleEnabled
                  ? '${_formatDays(item.activeDays)} · ${formatSafeTime12h(item.startTime)} – ${formatSafeTime12h(item.endTime)}'
                  : '24/7 Active';
              return InkWell(
                onTap: () => _openEditSheet(item),
                borderRadius: BorderRadius.circular(12.r),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.background,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Row(
                    children: [
                      _badgeLetter(
                        item.isRoute ? 'R' : 'Z',
                        item.isRoute ? const Color(0xFFFFEDD5) : SafetyA4Colors.primarySoft,
                        item.isRoute ? const Color(0xFFEA580C) : SafetyA4Colors.primary,
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              sched,
                              style: TextStyle(fontSize: 11.sp, color: SafetyA4Colors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        SizedBox(height: 10.h),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isSingleEditMode ? () => Get.back() : () => setState(() => _step = 1),
                style: OutlinedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text(_isSingleEditMode ? 'Cancel' : 'Back'),
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _items.isEmpty ? null : () => setState(() => _step = 3),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafetyA4Colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('Next · Review'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Screen 9: Step 3 · Review
  Widget _buildReviewStep() {
    final zones = _items.where((e) => !e.isRoute).toList();
    final routes = _items.where((e) => e.isRoute).toList();

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: SafetyA4Colors.border),
                  ),
                  child: Column(
                    children: [
                      _reviewRow('For', _selectedTargetSummary),
                      _reviewRow('Zones',
                          zones.isEmpty ? 'None' : zones.map((z) => z.name).join(', ')),
                      _reviewRow('Routes',
                          routes.isEmpty ? 'None' : routes.map((r) => r.name).join(', ')),
                      _reviewRow('Alert', 'Every $_alertIntervalMinutes min on exit'),
                    ],
                  ),
                ),
                SizedBox(height: 12.h),
                ..._items.map((item) {
                  final sched = item.scheduleEnabled
                      ? '${_formatDays(item.activeDays)} · ${formatSafeTime12h(item.startTime)} – ${formatSafeTime12h(item.endTime)}'
                      : '24/7 Active';
                  return Container(
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: SafetyA4Colors.border),
                    ),
                    child: Row(
                      children: [
                        _badgeLetter(
                          item.isRoute ? 'R' : 'Z',
                          item.isRoute
                              ? const Color(0xFFFFEDD5)
                              : SafetyA4Colors.primarySoft,
                          item.isRoute
                              ? const Color(0xFFEA580C)
                              : SafetyA4Colors.primary,
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name,
                                  style: TextStyle(
                                      fontSize: 13.sp, fontWeight: FontWeight.w700)),
                              Text(sched,
                                  style: TextStyle(
                                      fontSize: 11.5.sp,
                                      color: SafetyA4Colors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
          color: Colors.white,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => setState(() => _step = 2),
                  style: OutlinedButton.styleFrom(
                    minimumSize: Size.fromHeight(46.h),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  child: const Text('Back'),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                flex: 2,
                child: ElevatedButton(
                  onPressed: _isActivating ? null : _activateCombo,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size.fromHeight(46.h),
                    backgroundColor: SafetyA4Colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  child: Text(_isActivating
                      ? 'Activating...'
                      : (_isSingleEditMode ? 'Save changes' : 'Activate combo')),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Screen 10: Combo active
  Widget _buildComboActiveScreen() {
    final zCount = _items.where((e) => !e.isRoute).length;
    final rCount = _items.where((e) => e.isRoute).length;
    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(onTap: () => Get.back(result: true)),
              ),
              const Spacer(),
              Container(
                width: 68.w,
                height: 68.w,
                decoration: const BoxDecoration(
                  color: Color(0xFFE3F4EB),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded,
                    color: SafetyA4Colors.success, size: 34),
              ),
              SizedBox(height: 16.h),
              Text(
                'Combo is live',
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                '$zCount zones and $rCount routes are now watching $_selectedTargetSummary, each at its own time.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
              SizedBox(height: 14.h),
              Wrap(
                spacing: 6.w,
                runSpacing: 6.h,
                alignment: WrapAlignment.center,
                children: _items
                    .map((item) => Chip(
                          label: Text(item.name, style: TextStyle(fontSize: 11.sp)),
                          backgroundColor: Colors.white,
                        ))
                    .toList(),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 48.h,
                child: ElevatedButton(
                  onPressed: () {
                    Get.off(() => SafeComboLiveScreen(
                          targetTitle: _selectedTargetSummary,
                        ));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafetyA4Colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r)),
                  ),
                  child: const Text('View live map'),
                ),
              ),
              SizedBox(height: 8.h),
              TextButton(
                onPressed: () => Get.back(result: true),
                child: const Text('Done'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        children: [
          SizedBox(
            width: 72.w,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _useCurrentLocationOnMap({
    String? targetOverride,
    bool confirm = false,
  }) async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        await SafeFeedbackDialog.showError(
          appL10n.perm_locationTitle,
          appL10n.safeZone_locationPermissionMessage,
        );
        return;
      }
      _zoneCtrl.hasLocationPermission.value = true;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(const Duration(seconds: 6));
      final pt = LatLng(pos.latitude, pos.longitude);
      final target = targetOverride ??
          (_sheetMode == _ComboSheetMode.route
              ? (_routePickingStart ? 'from' : 'to')
              : 'zone');
      if (confirm) {
        if (mounted) setState(() => _isLocating = false);
        await _confirmPickedLocationFromMap(pt, target: target);
        return;
      }
      if (target == 'zone') {
        _animateMapTo(
          pt,
          zoom: _zoneCtrl.getZoomLevel(_draftZoneRadius.toDouble()),
        );
        await _handleMapTap(pt, animateCamera: false);
      } else {
        _animateMapTo(pt, zoom: 14.5);
        await _updateRoutePointFromMap(
          pt,
          isStart: target == 'from',
          animateCamera: false,
        );
      }
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError('Location Error', e);
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  Future<void> _openPlaceSearchModal({required String target}) async {
    _modalSearchCtrl.text = target == 'zone'
        ? _zoneSearchCtrl.text
        : (target == 'from' ? _routeFromCtrl.text : _routeToCtrl.text);
    final searchCtrl = _modalSearchCtrl;
    _zoneCtrl.suggestions.clear();
    Timer? debounce;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          void onQuery(String q) {
            debounce?.cancel();
            final trimmed = q.trim();
            if (trimmed.length < 2) {
              _zoneCtrl.suggestions.clear();
              _zoneCtrl.isSearching.value = false;
              setModalState(() {});
              return;
            }
            _zoneCtrl.isSearching.value = true;
            setModalState(() {});
            debounce = Timer(const Duration(milliseconds: 350), () async {
              await _zoneCtrl.fetchAutocompleteSuggestions(
                trimmed,
                force: true,
              );
              if (ctx.mounted) setModalState(() {});
            });
          }

          return DraggableScrollableSheet(
            initialChildSize: 0.82,
            minChildSize: 0.5,
            maxChildSize: 0.94,
            builder: (_, scrollCtrl) => Material(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
                child: Column(
                children: [
                  Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.border,
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                  SizedBox(height: 12.h),
                  TextField(
                    controller: searchCtrl,
                    autofocus: true,
                    onChanged: onQuery,
                    onSubmitted: (v) => _zoneCtrl.fetchAutocompleteSuggestions(
                      v,
                      force: true,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () {
                                searchCtrl.clear();
                                onQuery('');
                              },
                            )
                          : null,
                      hintText: 'Search area, society, landmark, pincode...',
                      filled: true,
                      fillColor: SafetyA4Colors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14.r),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  SizedBox(height: 6.h),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: SafetyA4Colors.primarySoft,
                      child: const Icon(Icons.my_location_rounded,
                          color: SafetyA4Colors.primary, size: 18),
                    ),
                    title: Text(
                      'Use current location',
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      'Live GPS',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      await _useCurrentLocationOnMap(
                        targetOverride: target,
                        confirm: true,
                      );
                    },
                  ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: SafetyA4Colors.primarySoft,
                      child: const Icon(Icons.add_location_alt_outlined,
                          color: SafetyA4Colors.primary, size: 18),
                    ),
                    title: Text(
                      context.l10n.safeRoute_selectOnMap,
                      style: TextStyle(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      target == 'zone'
                          ? 'Move map or tap to drop zone pin'
                          : (target == 'from'
                              ? context.l10n.safeRoute_moveMapDropStartPin
                              : context.l10n.safeRoute_moveMapDropEndPin),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _snapshotPrePickState();
                      setState(() {
                        _isPickingOnMap = true;
                        if (target == 'from') _routePickingStart = true;
                        if (target == 'to') _routePickingStart = false;
                      });
                    },
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: Obx(() {
                      if (_zoneCtrl.isSearching.value) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final results = _zoneCtrl.suggestions;
                      final recents = _zoneCtrl.recentPlaces;
                      if (searchCtrl.text.trim().length < 2) {
                        if (recents.isEmpty) {
                          return Center(
                            child: Text(
                              'Type a building, society, landmark, or area',
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                          );
                        }
                        return ListView.separated(
                          controller: scrollCtrl,
                          itemCount: recents.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (_, i) {
                            final s = recents[i];
                            return ListTile(
                              leading: const Icon(
                                Icons.history_rounded,
                                color: SafetyA4Colors.textSecondary,
                              ),
                              title: Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: s.subtitle.isNotEmpty
                                  ? Text(
                                      s.subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.sp,
                                        color: SafetyA4Colors.textSecondary,
                                      ),
                                    )
                                  : null,
                              onTap: () async {
                                Navigator.of(ctx).pop();
                                await _selectPlaceSuggestion(
                                  s,
                                  target: target,
                                );
                              },
                            );
                          },
                        );
                      }
                      if (results.isEmpty) {
                        return Center(
                          child: Text(
                            'No matching places found',
                            style: TextStyle(
                              fontSize: 12.5.sp,
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        controller: scrollCtrl,
                        itemCount: results.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final s = results[i];
                          return ListTile(
                            leading: const Icon(
                              Icons.location_on_outlined,
                              color: SafetyA4Colors.primary,
                            ),
                            title: Text(
                              s.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: s.subtitle.isNotEmpty
                                ? Text(
                                    s.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: SafetyA4Colors.textSecondary,
                                    ),
                                  )
                                : null,
                            onTap: () async {
                              Navigator.of(ctx).pop();
                              await _selectPlaceSuggestion(s, target: target);
                            },
                          );
                        },
                      );
                    }),
                  ),
                ],
                ),
              ),
            ),
          );
        },
      ),
    );
    debounce?.cancel();
  }

  Widget _badgeLetter(String letter, Color bg, Color fg) {
    return Container(
      width: 30.w,
      height: 30.w,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8.r),
      ),
      alignment: Alignment.center,
      child: Text(
        letter,
        style: TextStyle(fontWeight: FontWeight.w800, color: fg, fontSize: 13.sp),
      ),
    );
  }
}
