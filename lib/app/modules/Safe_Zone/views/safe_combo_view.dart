import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_zone_view.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeComboView extends StatelessWidget {
  const SafeComboView({super.key});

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

  /// Suggests the next non-overlapping time window chained from existing zones/routes.
  ({String start, String end}) _suggestNextWindow(
    List<SafeZoneModel> zones,
    List<SafeRouteModel> routes, {
    required bool forRoute,
  }) {
    final allItems = <({int startMin, String? endStr})>[];
    for (final r in routes) {
      if (r.scheduleEnabled && r.startTime != null && r.endTime != null) {
        final s = _toMinutes(r.startTime);
        if (s != null) allItems.add((startMin: s, endStr: r.endTime));
      }
    }
    for (final z in zones) {
      if (z.scheduleEnabled && z.startTime != null && z.endTime != null) {
        final s = _toMinutes(z.startTime);
        if (s != null) allItems.add((startMin: s, endStr: z.endTime));
      }
    }
    if (allItems.isEmpty) {
      return forRoute
          ? (start: '08:30', end: '09:30')
          : (start: '09:30', end: '18:00');
    }
    allItems.sort((a, b) => a.startMin.compareTo(b.startMin));
    final lastEnd = allItems.last.endStr ?? '09:30';
    final defaultDur = forRoute ? 60 : (8 * 60 + 30);
    return (start: lastEnd, end: _addMinutes(lastEnd, defaultDur));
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

  @override
  Widget build(BuildContext context) {
    final dash = Get.find<SafetyDashboardController>();

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Obx(() {
          final zones = dash.activeZones.toList();
          final routes = dash.activeRoutes.toList();
          final comboSub = dash.subscriptions.firstWhereOrNull(
            (s) => s.isActive && s.featureType == 'combo',
          );
          final overlaps = _findOverlaps(zones, routes);

          final circles = <Circle>{};
          final polygons = <Polygon>{};
          final polylines = <Polyline>{};
          LatLng initialCenter = const LatLng(19.0760, 72.8777);

          for (final z in zones) {
            if (z.zoneShape == 'polygon' && (z.polygonCoords?.isNotEmpty ?? false)) {
              final pts = z.polygonCoords!
                  .map((p) => LatLng(p['lat'] ?? 0.0, p['lng'] ?? 0.0))
                  .toList();
              initialCenter = pts.first;
              polygons.add(Polygon(
                polygonId: PolygonId('combo_poly_${z.id}'),
                points: pts,
                fillColor: SafetyA4Colors.primary.withValues(alpha: 0.16),
                strokeColor: SafetyA4Colors.primary,
                strokeWidth: 2,
              ));
            } else if (z.centerLat != null && z.centerLng != null) {
              initialCenter = LatLng(z.centerLat!, z.centerLng!);
              circles.add(Circle(
                circleId: CircleId('combo_circle_${z.id}'),
                center: initialCenter,
                radius: (z.radiusMeters ?? 250).toDouble(),
                fillColor: SafetyA4Colors.primary.withValues(alpha: 0.16),
                strokeColor: SafetyA4Colors.primary,
                strokeWidth: 2,
              ));
            }
          }

          for (final r in routes) {
            final pts = _decodeRoutePolyline(r);
            if (pts.length >= 2) {
              initialCenter = pts.first;
              polylines.add(Polyline(
                polylineId: PolylineId('combo_route_${r.id}'),
                points: pts,
                color: SafetyA4Colors.routeBlue,
                width: 4,
              ));
            }
          }

          return Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 10.h),
                child: Row(
                  children: [
                    AppBackButton(onTap: () => Get.back()),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Combo Zone & Route',
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 17.sp,
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          if (comboSub != null)
                            Text(
                              comboSub.quotaSummary ??
                                  '${zones.length} Zones • ${routes.length} Routes',
                              style: TextStyle(
                                fontSize: 11.sp,
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 210.h,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18.r),
                    child: GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: initialCenter,
                        zoom: 12.5,
                      ),
                      circles: circles,
                      polygons: polygons,
                      polylines: polylines,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final win = _suggestNextWindow(zones, routes, forRoute: false);
                          final zc = Get.put(SafeZoneController());
                          zc.scheduleEnabled.value = true;
                          zc.startTime.value = win.start;
                          zc.endTime.value = win.end;
                          await Get.to(() => const SafeZoneView());
                          dash.loadDashboardData();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafetyA4Colors.primary,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        icon: const Icon(Icons.shield_outlined, size: 18),
                        label: Text('Add Zone', style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final win = _suggestNextWindow(zones, routes, forRoute: true);
                          final rc = Get.put(SafeRouteController());
                          rc.scheduleEnabled.value = true;
                          rc.startTime.value = win.start;
                          rc.endTime.value = win.end;
                          await Get.to(() => const SafeRouteView());
                          dash.loadDashboardData();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafetyA4Colors.routeBlue,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(vertical: 12.h),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        icon: const Icon(Icons.alt_route_rounded, size: 18),
                        label: Text('Add Route', style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
              if (overlaps.isNotEmpty)
                Padding(
                  padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Text(
                      'Schedule overlap: ${overlaps.first}',
                      style: TextStyle(fontSize: 11.5.sp, color: const Color(0xFF92400E), fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              SizedBox(height: 10.h),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 20.h),
                  children: [
                    if (zones.isEmpty && routes.isEmpty)
                      Padding(
                        padding: EdgeInsets.only(top: 24.h),
                        child: Center(
                          child: Text(
                            'Add your daily Zones (e.g. Home, Office) & Routes (Home → Office) with non-overlapping times.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12.5.sp, color: SafetyA4Colors.textSecondary),
                          ),
                        ),
                      ),
                    ...zones.map((z) => _itemTile(
                          icon: Icons.shield_outlined,
                          color: SafetyA4Colors.primary,
                          title: z.name,
                          subtitle: z.scheduleEnabled
                              ? '${z.startTime ?? '--:--'} – ${z.endTime ?? '--:--'}'
                              : 'Active 24/7',
                          onTap: () => Get.to(() => SafeLiveTrackScreen(zone: z)),
                        )),
                    ...routes.map((r) => _itemTile(
                          icon: Icons.alt_route_rounded,
                          color: SafetyA4Colors.routeBlue,
                          title: r.name,
                          subtitle: r.scheduleEnabled
                              ? '${r.startTime ?? '--:--'} – ${r.endTime ?? '--:--'}'
                              : 'Active 24/7',
                          onTap: () => Get.to(() => SafeLiveTrackScreen(route: r)),
                        )),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _itemTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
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
        leading: Container(
          width: 38.w,
          height: 38.w,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Icon(icon, color: color, size: 19.sp),
        ),
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 11.5.sp, color: SafetyA4Colors.textSecondary),
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    );
  }
}
