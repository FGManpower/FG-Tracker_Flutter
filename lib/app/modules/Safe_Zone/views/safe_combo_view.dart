import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeComboView extends StatefulWidget {
  final SafeZoneModel? editingZone;
  final SafeRouteModel? editingRoute;

  const SafeComboView({
    super.key,
    this.editingZone,
    this.editingRoute,
  });

  @override
  State<SafeComboView> createState() => _SafeComboViewState();
}

class _SafeComboViewState extends State<SafeComboView> {
  late final SafeZoneController _zoneCtrl;
  late final SafeRouteController _routeCtrl;
  late final SafetyDashboardController _dashCtrl;

  GoogleMapController? _comboMapCtrl;
  final TextEditingController _zoneNameCtrl = TextEditingController();
  final TextEditingController _routeStartCtrl = TextEditingController();
  final TextEditingController _routeDestCtrl = TextEditingController();

  int _step = 0; // 0: Select Single/Group & Target, 1: Unified Map Builder
  bool _isGroup = false;
  bool _builderIsRoute = false; // false = Zone, true = Route
  bool _routePickingStart = true;

  bool get _isEditing =>
      widget.editingZone != null || widget.editingRoute != null;

  @override
  void initState() {
    super.initState();
    _dashCtrl = Get.find<SafetyDashboardController>();
    _zoneCtrl = Get.put(SafeZoneController());
    _routeCtrl = Get.put(SafeRouteController());
    _zoneCtrl.scheduleEnabled.value = true;
    _routeCtrl.scheduleEnabled.value = true;

    if (widget.editingZone != null) {
      final z = widget.editingZone!;
      _step = 1;
      _builderIsRoute = false;
      _isGroup = z.targetType == 'group';
      _zoneCtrl.prefillForEdit(z);
      _zoneNameCtrl.text = z.name;
    } else if (widget.editingRoute != null) {
      final r = widget.editingRoute!;
      _step = 1;
      _builderIsRoute = true;
      _isGroup = r.targetType == 'group';
      _routeCtrl.prefillForEdit(r);
      _routeStartCtrl.text = r.originName ?? '';
      _routeDestCtrl.text = r.destinationName ?? '';
    } else {
      _zoneCtrl.resetForNewZone();
      _routeCtrl.resetForNewRoute();
    }
  }

  @override
  void dispose() {
    _comboMapCtrl?.dispose();
    _zoneNameCtrl.dispose();
    _routeStartCtrl.dispose();
    _routeDestCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleMapTap(LatLng pt) async {
    if (!_builderIsRoute) {
      _zoneCtrl.selectMapTapLocation(pt, isGroup: _isGroup);
    } else {
      final label =
          '${pt.latitude.toStringAsFixed(4)}, ${pt.longitude.toStringAsFixed(4)}';
      if (_routePickingStart) {
        await _routeCtrl.setStartPlace(label, pt.latitude, pt.longitude);
        _routeStartCtrl.text = _routeCtrl.startLocation.value;
        if (mounted) setState(() => _routePickingStart = false);
      } else {
        await _routeCtrl.setDestinationPlace(label, pt.latitude, pt.longitude);
        _routeDestCtrl.text = _routeCtrl.destinationLocation.value;
        if (mounted) setState(() => _routePickingStart = true);
      }
    }
    _comboMapCtrl?.animateCamera(CameraUpdate.newLatLng(pt));
  }

  Future<void> _searchAndPickRoutePlace(
    String query, {
    required bool isStart,
  }) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final results = await _routeCtrl.searchPlaces(q);
    if (results.isEmpty) return;
    await _routeCtrl.resolveAndSetPlace(results.first, isStart: isStart);
    final label = isStart
        ? _routeCtrl.startLocation.value
        : _routeCtrl.destinationLocation.value;
    if (label.isNotEmpty) {
      if (isStart) {
        _routeStartCtrl.text = label;
      } else {
        _routeDestCtrl.text = label;
      }
    }
    if (mounted) setState(() {});
  }

  int? _toMinutes(String? hhmm) {
    if (hhmm == null) return null;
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

  ({String start, String end}) _suggestNextWindow(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes, {
    required bool forRoute,
  }) {
    final items = <({int startMin, String? endStr})>[];
    for (final r in routes) {
      if (r.scheduleEnabled && r.startTime != null && r.endTime != null) {
        final s = _toMinutes(r.startTime);
        if (s != null) items.add((startMin: s, endStr: r.endTime));
      }
    }
    for (final z in zones) {
      if (z.scheduleEnabled && z.startTime != null && z.endTime != null) {
        final s = _toMinutes(z.startTime);
        if (s != null) items.add((startMin: s, endStr: z.endTime));
      }
    }
    if (items.isEmpty) {
      return forRoute
          ? (start: '08:30', end: '09:30')
          : (start: '09:30', end: '18:00');
    }
    items.sort((a, b) => a.startMin.compareTo(b.startMin));
    final lastEnd = items.last.endStr ?? '09:30';
    final dur = forRoute ? 60 : (8 * 60 + 30);
    return (start: lastEnd, end: _addMinutes(lastEnd, dur));
  }

  List<String> _findOverlaps(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes,
  ) {
    final slots = <({String label, int start, int end})>[];
    for (final z in zones) {
      if (!z.scheduleEnabled) continue;
      final s = _toMinutes(z.startTime);
      final e = _toMinutes(z.endTime);
      if (s != null && e != null && s < e) {
        slots.add((label: 'Zone: ${z.name}', start: s, end: e));
      }
    }
    for (final r in routes) {
      if (!r.scheduleEnabled) continue;
      final s = _toMinutes(r.startTime);
      final e = _toMinutes(r.endTime);
      if (s != null && e != null && s < e) {
        slots.add((label: 'Route: ${r.name}', start: s, end: e));
      }
    }
    final warnings = <String>[];
    for (int i = 0; i < slots.length; i++) {
      for (int j = i + 1; j < slots.length; j++) {
        final a = slots[i];
        final b = slots[j];
        if (a.start < b.end && b.start < a.end) {
          warnings.add('${a.label} overlaps with ${b.label}');
        }
      }
    }
    return warnings;
  }

  List<LatLng> _decodeRoutePolyline(SafeRouteModel r) {
    final encoded = r.encodedPolyline;
    if (encoded != null && encoded.isNotEmpty) {
      final pts = <LatLng>[];
      int index = 0, lat = 0, lng = 0;
      while (index < encoded.length) {
        int b, shift = 0, result = 0;
        do {
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20 && index < encoded.length);
        lat += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
        shift = 0;
        result = 0;
        do {
          if (index >= encoded.length) break;
          b = encoded.codeUnitAt(index++) - 63;
          result |= (b & 0x1f) << shift;
          shift += 5;
        } while (b >= 0x20 && index < encoded.length);
        lng += (result & 1) != 0 ? ~(result >> 1) : (result >> 1);
        pts.add(LatLng(lat / 1e5, lng / 1e5));
      }
      if (pts.length >= 2) return pts;
    }
    return [
      LatLng(r.originLat, r.originLng),
      LatLng(r.destinationLat, r.destinationLng),
    ];
  }

  void _syncTargetToRouteCtrl() {
    if (_isGroup) {
      _routeCtrl.selectedGroupId.value = _zoneCtrl.selectedGroupId.value;
      _routeCtrl.selectedGroup.value = _zoneCtrl.selectedGroup.value;
      _routeCtrl.selectedGroupMemberIds
          .assignAll(_zoneCtrl.selectedGroupMemberIds);
    } else {
      _routeCtrl.selectedTargetUserId.value =
          _zoneCtrl.selectedTargetUserId.value;
      _routeCtrl.selectedMember.value =
          _zoneCtrl.selectedIndividualMember.value;
    }
  }

  void _applyChainedSchedule({required bool forRoute}) {
    final comboZones = _dashCtrl.activeZones.where((z) => z.isCombo).toList();
    final comboRoutes = _dashCtrl.activeRoutes.where((r) => r.isCombo).toList();
    final win =
        _suggestNextWindow(comboZones, comboRoutes, forRoute: forRoute);
    if (forRoute) {
      _routeCtrl.scheduleEnabled.value = true;
      _routeCtrl.startTime.value = win.start;
      _routeCtrl.endTime.value = win.end;
    } else {
      _zoneCtrl.scheduleEnabled.value = true;
      _zoneCtrl.startTime.value = win.start;
      _zoneCtrl.endTime.value = win.end;
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final current = _builderIsRoute
        ? (isStart ? _routeCtrl.startTime.value : _routeCtrl.endTime.value)
        : (isStart ? _zoneCtrl.startTime.value : _zoneCtrl.endTime.value);
    final mins = _toMinutes(current) ?? 540;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: mins ~/ 60, minute: mins % 60),
    );
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    if (_builderIsRoute) {
      if (isStart) {
        _routeCtrl.startTime.value = formatted;
      } else {
        _routeCtrl.endTime.value = formatted;
      }
    } else {
      if (isStart) {
        _zoneCtrl.startTime.value = formatted;
      } else {
        _zoneCtrl.endTime.value = formatted;
      }
    }
  }

  Future<void> _saveCurrentItem() async {
    if (!_isEditing) {
      _syncTargetToRouteCtrl();
    }
    if (_builderIsRoute) {
      final ok = await _routeCtrl.saveAndActivateSafeRoute(
        isGroup: _isGroup,
        isCombo: true,
      );
      if (ok && mounted) {
        await _dashCtrl.loadDashboardData();
        if (!mounted) return;
        await SafeFeedbackDialog.showSuccess(
          _isEditing ? 'Combo Route Updated' : 'Combo Route Saved',
          _isEditing
              ? 'Your Combo route has been updated.'
              : 'Route added to your Combo schedule.',
        );
        if (_isEditing) {
          Get.back(result: true);
          return;
        }
        _applyChainedSchedule(forRoute: false);
        setState(() => _builderIsRoute = false);
      }
    } else {
      final ok = await _zoneCtrl.saveAndActivateSafeZone(
        isGroup: _isGroup,
        customName: _zoneNameCtrl.text.trim().isEmpty
            ? null
            : _zoneNameCtrl.text.trim(),
        isCombo: true,
      );
      if (ok && mounted) {
        await _dashCtrl.loadDashboardData();
        if (!mounted) return;
        if (!_isEditing) _zoneNameCtrl.clear();
        await SafeFeedbackDialog.showSuccess(
          _isEditing ? 'Combo Zone Updated' : 'Combo Zone Saved',
          _isEditing
              ? 'Your Combo zone has been updated.'
              : 'Zone added to your Combo schedule.',
        );
        if (_isEditing) {
          Get.back(result: true);
          return;
        }
        _applyChainedSchedule(forRoute: true);
        setState(() => _builderIsRoute = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: _step == 0 ? _buildTargetStep() : _buildMapBuilderStep(),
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
                setState(() => _step = 0);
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
                  'Combo (Zone + Route)',
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                Obx(() {
                  final comboSub = _dashCtrl.subscriptions.firstWhereOrNull(
                    (s) => s.isActive && s.featureType == 'combo',
                  );
                  return Text(
                    _step == 0
                        ? 'Step 1 of 2 · Choose Single or Group'
                        : (comboSub?.quotaSummary ??
                            'Step 2 of 2 · Set Zones, Routes & Times'),
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                  );
                }),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Get.to(
              () => const SafePlansScreen(initialFeatureType: 'combo'),
            ),
            child: Text(
              'Plans',
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetStep() {
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Row(
            children: [
              Expanded(
                child: _typeChip(
                  label: 'Single User',
                  icon: Icons.person_outline_rounded,
                  selected: !_isGroup,
                  onTap: () => setState(() => _isGroup = false),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _typeChip(
                  label: 'Group',
                  icon: Icons.groups_outlined,
                  selected: _isGroup,
                  onTap: () => setState(() => _isGroup = true),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        Expanded(
          child: Obx(() {
            if (_zoneCtrl.isLoadingTargets.value) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!_isGroup) {
              final members = _zoneCtrl.availableMembers;
              if (members.isEmpty) {
                return Center(
                  child: Text(
                    'No members available to monitor.',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                );
              }
              return ListView.builder(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                itemCount: members.length,
                itemBuilder: (_, i) {
                  final m = members[i];
                  final selected =
                      _zoneCtrl.selectedTargetUserId.value == m.userId;
                  return Card(
                    margin: EdgeInsets.only(bottom: 8.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      side: BorderSide(
                        color: selected
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.border,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: ListTile(
                      onTap: () => _zoneCtrl.selectMember(m),
                      leading: CircleAvatar(
                        backgroundColor: SafetyA4Colors.primarySoft,
                        child: Text(
                          m.name.isNotEmpty ? m.name[0].toUpperCase() : 'U',
                          style: const TextStyle(color: SafetyA4Colors.primary),
                        ),
                      ),
                      title: Text(m.name, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w600)),
                      subtitle: Text(m.mobileNo, style: TextStyle(fontSize: 11.5.sp)),
                      trailing: Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.textSecondary,
                      ),
                    ),
                  );
                },
              );
            }

            final groups = _zoneCtrl.availableGroups;
            if (groups.isEmpty) {
              return Center(
                child: Text(
                  'No admin groups available.',
                  style: TextStyle(
                    fontSize: 13.sp,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              );
            }
            return ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: 14.w),
              itemCount: groups.length,
              itemBuilder: (_, i) {
                final g = groups[i];
                final selected = _zoneCtrl.selectedGroupId.value == g.id;
                return Card(
                  margin: EdgeInsets.only(bottom: 8.h),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                    side: BorderSide(
                      color: selected
                          ? SafetyA4Colors.primary
                          : SafetyA4Colors.border,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: ListTile(
                    onTap: () => _zoneCtrl.selectGroup(g),
                    leading: const CircleAvatar(
                      backgroundColor: SafetyA4Colors.primarySoft,
                      child: Icon(Icons.groups_rounded, color: SafetyA4Colors.primary),
                    ),
                    title: Text(g.groupName, style: TextStyle(fontSize: 13.5.sp, fontWeight: FontWeight.w600)),
                    trailing: Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected
                          ? SafetyA4Colors.primary
                          : SafetyA4Colors.textSecondary,
                    ),
                  ),
                );
              },
            );
          }),
        ),
        Padding(
          padding: EdgeInsets.all(14.w),
          child: SizedBox(
            width: double.infinity,
            height: 48.h,
            child: ElevatedButton(
              onPressed: () {
                if (_isGroup && _zoneCtrl.selectedGroupId.value == null) {
                  SafeFeedbackDialog.showError('Select Group', 'Please select a group to continue.');
                  return;
                }
                if (!_isGroup && _zoneCtrl.selectedTargetUserId.value == null) {
                  SafeFeedbackDialog.showError('Select Member', 'Please select a member to continue.');
                  return;
                }
                _applyChainedSchedule(forRoute: _builderIsRoute);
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
                'Continue to Map',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _typeChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primary : Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : SafetyA4Colors.textPrimary),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapBuilderStep() {
    return Obx(() {
      final comboZones = _dashCtrl.activeZones.where((z) => z.isCombo).toList();
      final comboRoutes = _dashCtrl.activeRoutes.where((r) => r.isCombo).toList();
      final overlaps = _findOverlaps(comboZones, comboRoutes);

      final circles = <Circle>{};
      final polylines = <Polyline>{};
      final markers = <Marker>{};

      for (final z in comboZones) {
        if (z.centerLat != null && z.centerLng != null) {
          circles.add(Circle(
            circleId: CircleId('saved_z_${z.id}'),
            center: LatLng(z.centerLat!, z.centerLng!),
            radius: (z.radiusMeters ?? 250).toDouble(),
            fillColor: SafetyA4Colors.primary.withValues(alpha: 0.12),
            strokeColor: SafetyA4Colors.primary,
            strokeWidth: 2,
          ));
        }
      }
      for (final r in comboRoutes) {
        final pts = _decodeRoutePolyline(r);
        if (pts.length >= 2) {
          polylines.add(Polyline(
            polylineId: PolylineId('saved_r_${r.id}'),
            points: pts,
            color: SafetyA4Colors.routeBlue,
            width: 4,
          ));
        }
      }

      if (!_builderIsRoute) {
        final draftCenter = _zoneCtrl.selectedLocation.value;
        circles.add(Circle(
          circleId: const CircleId('draft_zone'),
          center: draftCenter,
          radius: _zoneCtrl.radiusFor(isGroup: _isGroup),
          fillColor: Colors.green.withValues(alpha: 0.16),
          strokeColor: Colors.green,
          strokeWidth: 2,
        ));
        markers.add(Marker(
          markerId: const MarkerId('draft_zone_pin'),
          position: draftCenter,
        ));
      } else {
        final draftPts = _routeCtrl.polylineFor(_routeCtrl.selectedRouteId.value);
        if (draftPts.length >= 2) {
          polylines.add(Polyline(
            polylineId: const PolylineId('draft_route'),
            points: draftPts,
            color: Colors.green,
            width: 5,
          ));
          markers.add(Marker(
            markerId: const MarkerId('draft_route_start'),
            position: draftPts.first,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen),
          ));
          markers.add(Marker(
            markerId: const MarkerId('draft_route_end'),
            position: draftPts.last,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueRed),
          ));
        }
      }

      final startStr = _builderIsRoute
          ? _routeCtrl.startTime.value
          : _zoneCtrl.startTime.value;
      final endStr = _builderIsRoute
          ? _routeCtrl.endTime.value
          : _zoneCtrl.endTime.value;
      final isSaving = _builderIsRoute
          ? _routeCtrl.isSaving.value
          : _zoneCtrl.isSaving.value;

      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(14.w, 4.h, 14.w, 24.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Switcher: Zone | Route right on Map Screen
            Row(
              children: [
                Expanded(
                  child: _typeChip(
                    label: 'Safe Zone',
                    icon: Icons.shield_outlined,
                    selected: !_builderIsRoute,
                    onTap: () {
                      _applyChainedSchedule(forRoute: false);
                      setState(() => _builderIsRoute = false);
                    },
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _typeChip(
                    label: 'Safe Route',
                    icon: Icons.alt_route_rounded,
                    selected: _builderIsRoute,
                    onTap: () {
                      _applyChainedSchedule(forRoute: true);
                      setState(() => _builderIsRoute = true);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            SizedBox(
              height: 230.h,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18.r),
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _zoneCtrl.selectedLocation.value,
                    zoom: 13.5,
                  ),
                  onMapCreated: (c) => _comboMapCtrl = c,
                  circles: circles,
                  polylines: polylines,
                  markers: markers,
                  onTap: _handleMapTap,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                ),
              ),
            ),
            if (_builderIsRoute) ...[
              SizedBox(height: 8.h),
              Row(
                children: [
                  Expanded(
                    child: _typeChip(
                      label: 'Tap map: Start',
                      icon: Icons.trip_origin_rounded,
                      selected: _routePickingStart,
                      onTap: () => setState(() => _routePickingStart = true),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _typeChip(
                      label: 'Tap map: Destination',
                      icon: Icons.flag_rounded,
                      selected: !_routePickingStart,
                      onTap: () => setState(() => _routePickingStart = false),
                    ),
                  ),
                ],
              ),
            ],
            SizedBox(height: 12.h),
            if (!_builderIsRoute) ...[
              TextField(
                controller: _zoneNameCtrl,
                decoration: InputDecoration(
                  hintText: 'Zone Name (e.g. Office, Home)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
              ),
              SizedBox(height: 8.h),
              Row(
                children: [
                  Text('Location: ', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600)),
                  Expanded(
                    child: Text(
                      _zoneCtrl.locationName.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.sp, color: SafetyA4Colors.textSecondary),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _zoneCtrl.useCurrentLocation(isGroup: _isGroup),
                    child: const Text('Use Current'),
                  ),
                ],
              ),
              Row(
                children: [
                  Text(
                    'Radius: ${_zoneCtrl.formatRadius(_zoneCtrl.radiusFor(isGroup: _isGroup))}',
                    style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                  ),
                  Expanded(
                    child: Slider(
                      min: 0,
                      max: (_zoneCtrl.radiusOptions.length - 1).toDouble(),
                      divisions: _zoneCtrl.radiusOptions.length - 1,
                      value: (_isGroup
                              ? _zoneCtrl.groupRadiusIndex.value
                              : _zoneCtrl.individualRadiusIndex.value)
                          .toDouble(),
                      onChanged: (v) => _zoneCtrl.onSliderChanged(v, isGroup: _isGroup),
                    ),
                  ),
                ],
              ),
            ] else ...[
              TextField(
                controller: _routeStartCtrl,
                onSubmitted: (q) =>
                    _searchAndPickRoutePlace(q, isStart: true),
                decoration: InputDecoration(
                  hintText: 'Start Location (e.g. Home)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
              ),
              SizedBox(height: 8.h),
              TextField(
                controller: _routeDestCtrl,
                onSubmitted: (q) =>
                    _searchAndPickRoutePlace(q, isStart: false),
                decoration: InputDecoration(
                  hintText: 'Destination (e.g. Office)',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
              ),
            ],
            SizedBox(height: 8.h),
            // Schedule time pickers
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: true),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Start Time', style: TextStyle(fontSize: 10.5.sp, color: SafetyA4Colors.textSecondary)),
                          Text(startStr, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                  Expanded(
                    child: InkWell(
                      onTap: () => _pickTime(isStart: false),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('End Time', style: TextStyle(fontSize: 10.5.sp, color: SafetyA4Colors.textSecondary)),
                          Text(endStr, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              height: 46.h,
              child: ElevatedButton(
                onPressed: isSaving ? null : _saveCurrentItem,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _builderIsRoute
                      ? SafetyA4Colors.routeBlue
                      : SafetyA4Colors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14.r),
                  ),
                ),
                child: Text(
                  isSaving
                      ? 'Saving...'
                      : (_builderIsRoute
                          ? 'Save Combo Route'
                          : 'Save Combo Zone'),
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            if (overlaps.isNotEmpty) ...[
              SizedBox(height: 10.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(10.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  'Overlap warning: ${overlaps.first}',
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: const Color(0xFF92400E),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (comboZones.isNotEmpty || comboRoutes.isNotEmpty) ...[
              SizedBox(height: 14.h),
              Text(
                'COMBO SCHEDULE (${comboZones.length} Zones · ${comboRoutes.length} Routes)',
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
              SizedBox(height: 8.h),
              ...comboZones.map((z) => _comboItemTile(
                    icon: Icons.shield_outlined,
                    color: SafetyA4Colors.primary,
                    title: z.name,
                    subtitle: '${z.startTime ?? '--:--'} – ${z.endTime ?? '--:--'}',
                    onTap: () => Get.to(() => SafeLiveTrackScreen(zone: z)),
                    onEdit: () async {
                      final updated = await Get.to(
                          () => SafeComboView(editingZone: z));
                      if (updated == true && mounted) {
                        _dashCtrl.loadDashboardData();
                      }
                    },
                  )),
              ...comboRoutes.map((r) => _comboItemTile(
                    icon: Icons.alt_route_rounded,
                    color: SafetyA4Colors.routeBlue,
                    title: r.name,
                    subtitle: '${r.startTime ?? '--:--'} – ${r.endTime ?? '--:--'}',
                    onTap: () => Get.to(() => SafeLiveTrackScreen(route: r)),
                    onEdit: () async {
                      final updated = await Get.to(
                          () => SafeComboView(editingRoute: r));
                      if (updated == true && mounted) {
                        _dashCtrl.loadDashboardData();
                      }
                    },
                  )),
            ],
          ],
        ),
      );
    });
  }

  Widget _comboItemTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required VoidCallback onEdit,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: TextStyle(fontSize: 11.5.sp, color: SafetyA4Colors.textSecondary)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 19),
              onPressed: onEdit,
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }
}
