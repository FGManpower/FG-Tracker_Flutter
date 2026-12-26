import 'dart:async';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeComboLiveScreen extends StatefulWidget {
  final String? targetTitle;
  final int? initialZoneId;
  final int? initialRouteId;

  const SafeComboLiveScreen({
    super.key,
    this.targetTitle,
    this.initialZoneId,
    this.initialRouteId,
  });

  @override
  State<SafeComboLiveScreen> createState() => _SafeComboLiveScreenState();
}

class _SafeComboLiveScreenState extends State<SafeComboLiveScreen> {
  GoogleMapController? _mapCtrl;
  String _filter = 'all'; // 'all' | 'zones' | 'routes'
  bool _loading = true;
  bool _toggling = false;

  List<SafeZoneModel> _zones = [];
  List<SafeRouteModel> _routes = [];

  SafeZoneModel? _selectedZone;
  SafeRouteModel? _selectedRoute;

  @override
  void initState() {
    super.initState();
    _loadComboItems();
  }

  @override
  void dispose() {
    _mapCtrl?.dispose();
    super.dispose();
  }

  Future<void> _loadComboItems() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        SafeModuleRepo.getSafeZones().catchError((_) => <SafeZoneModel>[]),
        SafeModuleRepo.getSafeRoutes().catchError((_) => <SafeRouteModel>[]),
      ]);
      if (!mounted) return;
      final zones =
          (results[0] as List<SafeZoneModel>).where((z) => z.isCombo).toList();
      final routes =
          (results[1] as List<SafeRouteModel>).where((r) => r.isCombo).toList();

      SafeZoneModel? selZ;
      SafeRouteModel? selR;
      if (widget.initialZoneId != null) {
        selZ = zones.firstWhereOrNull((z) => z.id == widget.initialZoneId);
      }
      if (selZ == null && widget.initialRouteId != null) {
        selR = routes.firstWhereOrNull((r) => r.id == widget.initialRouteId);
      }
      if (selZ == null && selR == null) {
        if (zones.isNotEmpty) {
          selZ = zones.first;
        } else if (routes.isNotEmpty) {
          selR = routes.first;
        }
      }

      setState(() {
        _zones = zones;
        _routes = routes;
        _selectedZone = selZ;
        _selectedRoute = selR;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> points = [];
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

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }
    return points;
  }

  List<LatLng> _routePoints(SafeRouteModel r) {
    if (r.encodedPolyline != null && r.encodedPolyline!.isNotEmpty) {
      final pts = _decodePolyline(r.encodedPolyline!);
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
      7: 'Sun',
    };
    if (days.isEmpty) return 'Daily';
    final sorted = days.toSet().toList()..sort();
    if (sorted.length == 6 && !sorted.contains(0) && !sorted.contains(7)) {
      return 'Mon–Sat';
    }
    if (sorted.length == 5 && sorted.first == 1 && sorted.last == 5) {
      return 'Mon–Fri';
    }
    return sorted.map((d) => names[d] ?? '').where((s) => s.isNotEmpty).join(', ');
  }

  Future<void> _toggleSelectedActive() async {
    if (_toggling) return;
    setState(() => _toggling = true);
    try {
      if (_selectedZone != null) {
        final z = _selectedZone!;
        await SafeModuleRepo.updateSafeZone(z.id, {
          'isActive': !z.isActive,
          'isCombo': true,
        });
      } else if (_selectedRoute != null) {
        final r = _selectedRoute!;
        final nextStatus = r.status == 'active' ? 'paused' : 'active';
        await SafeModuleRepo.updateSafeRoute(r.id, {
          'status': nextStatus,
          'isCombo': true,
        });
      }
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      await _loadComboItems();
    } catch (e) {
      if (mounted) {
        await SafeFeedbackDialog.showError('Update Failed', e);
      }
    } finally {
      if (mounted) setState(() => _toggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showZones = _filter == 'all' || _filter == 'zones';
    final showRoutes = _filter == 'all' || _filter == 'routes';

    final circles = <Circle>{};
    final polylines = <Polyline>{};
    final markers = <Marker>{};
    LatLng initialTarget = const LatLng(19.0522, 72.8973);

    if (showZones) {
      for (final z in _zones) {
        if (z.centerLat != null && z.centerLng != null) {
          final pos = LatLng(z.centerLat!, z.centerLng!);
          initialTarget = pos;
          final isSel = _selectedZone?.id == z.id;
          circles.add(Circle(
            circleId: CircleId('combo_z_${z.id}'),
            center: pos,
            radius: (z.radiusMeters ?? 250).toDouble(),
            fillColor: (isSel ? SafetyA4Colors.primary : Colors.deepPurple)
                .withValues(alpha: isSel ? 0.22 : 0.12),
            strokeColor: SafetyA4Colors.primary,
            strokeWidth: isSel ? 3 : 2,
          ));
          markers.add(Marker(
            markerId: MarkerId('combo_zm_${z.id}'),
            position: pos,
            infoWindow: InfoWindow(title: z.name),
            onTap: () {
              setState(() {
                _selectedZone = z;
                _selectedRoute = null;
              });
              _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pos));
            },
          ));
        }
      }
    }

    if (showRoutes) {
      for (final r in _routes) {
        final pts = _routePoints(r);
        if (pts.length >= 2) {
          initialTarget = pts.first;
          final isSel = _selectedRoute?.id == r.id;
          polylines.add(Polyline(
            polylineId: PolylineId('combo_r_${r.id}'),
            points: pts,
            color: isSel ? const Color(0xFFEA580C) : SafetyA4Colors.routeBlue,
            width: isSel ? 6 : 4,
          ));
          markers.add(Marker(
            markerId: MarkerId('combo_rs_${r.id}'),
            position: pts.first,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen),
            infoWindow: InfoWindow(title: '${r.name} (Start)'),
            onTap: () {
              setState(() {
                _selectedRoute = r;
                _selectedZone = null;
              });
              _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pts.first));
            },
          ));
          markers.add(Marker(
            markerId: MarkerId('combo_re_${r.id}'),
            position: pts.last,
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: InfoWindow(title: '${r.name} (End)'),
            onTap: () {
              setState(() {
                _selectedRoute = r;
                _selectedZone = null;
              });
              _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pts.last));
            },
          ));
        }
      }
    }

    final subtitle = widget.targetTitle ??
        _selectedZone?.targetName ??
        _selectedRoute?.targetName ??
        '${_zones.length} zones · ${_routes.length} routes';

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 8.h),
              child: Row(
                children: [
                  AppBackButton(onTap: () => Get.back()),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Combo · live',
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 17.sp,
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _loadComboItems,
                    icon: const Icon(Icons.refresh_rounded,
                        color: SafetyA4Colors.primary),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 8.h),
              child: Row(
                children: [
                  _filterChip('All', 'all'),
                  SizedBox(width: 8.w),
                  _filterChip('Zones (${_zones.length})', 'zones'),
                  SizedBox(width: 8.w),
                  _filterChip('Routes (${_routes.length})', 'routes'),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: initialTarget,
                      zoom: 13.5,
                    ),
                    onMapCreated: (c) => _mapCtrl = c,
                    circles: circles,
                    polylines: polylines,
                    markers: markers,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                  ),
                  if (_loading)
                    const Center(child: CircularProgressIndicator()),
                  if (_selectedZone != null || _selectedRoute != null)
                    Positioned(
                      left: 12.w,
                      right: 12.w,
                      bottom: 12.h,
                      child: _buildSelectedCard(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, String val) {
    final selected = _filter == val;
    return GestureDetector(
      onTap: () => setState(() => _filter = val),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primary : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : SafetyA4Colors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildSelectedCard() {
    final isZone = _selectedZone != null;
    final title = isZone ? _selectedZone!.name : _selectedRoute!.name;
    final isActive =
        isZone ? _selectedZone!.isActive : _selectedRoute!.status == 'active';
    final scheduleText = isZone
        ? (_selectedZone!.scheduleEnabled
            ? '${_formatDays(_selectedZone!.activeDays ?? const [])} · ${_selectedZone!.startTime ?? '09:00'} – ${_selectedZone!.endTime ?? '18:00'}'
            : '24/7 Active')
        : (_selectedRoute!.scheduleEnabled
            ? '${_formatDays(_selectedRoute!.activeDays ?? const [])} · ${_selectedRoute!.startTime ?? '08:15'} – ${_selectedRoute!.endTime ?? '09:00'}'
            : '24/7 Active');

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 34.w,
                height: 34.w,
                decoration: BoxDecoration(
                  color: isZone
                      ? SafetyA4Colors.primarySoft
                      : const Color(0xFFFFEDD5),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                alignment: Alignment.center,
                child: Text(
                  isZone ? 'Z' : 'R',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: isZone
                        ? SafetyA4Colors.primary
                        : const Color(0xFFEA580C),
                  ),
                ),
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
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    Text(
                      scheduleText,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFE3F4EB)
                      : SafetyA4Colors.dangerSoft,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  isActive ? 'Active' : 'Paused',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                    color:
                        isActive ? SafetyA4Colors.success : SafetyA4Colors.danger,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    final updated = await Get.to(() => isZone
                        ? SafeComboView(editingZone: _selectedZone)
                        : SafeComboView(editingRoute: _selectedRoute));
                    if (updated == true) _loadComboItems();
                  },
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                  ),
                  child: const Text('Edit'),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: OutlinedButton(
                  onPressed: _toggling ? null : _toggleSelectedActive,
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                  ),
                  child: Text(isActive ? 'Pause' : 'Resume'),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Get.to(() => isZone
                      ? SafeLiveTrackScreen(zone: _selectedZone)
                      : SafeLiveTrackScreen(route: _selectedRoute)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafetyA4Colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r)),
                  ),
                  child: const Text('Members'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
