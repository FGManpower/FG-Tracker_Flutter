import 'dart:async';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_combo_view.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../Core/constant/pref_res.dart';
import '../../../Core/values/global.dart';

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
  StreamSubscription<Map<String, dynamic>>? _liveSub;

  String _filter = 'all'; // 'all' | 'zones' | 'routes'
  bool _loading = true;
  bool _sendingAction = false;
  int? _focusedUserId;

  List<SafeZoneModel> _zones = [];
  List<SafeRouteModel> _routes = [];
  final List<SafeLiveMemberModel> _members = [];

  SafeZoneModel? _selectedZone;
  SafeRouteModel? _selectedRoute;

  @override
  void initState() {
    super.initState();
    _loadComboItems();
    _listenSockets();
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    _mapCtrl?.dispose();
    super.dispose();
  }

  int? get _myUserId =>
      int.tryParse(Global.storageServices.get(PrefConst.userId)?.toString() ?? '');

  void _listenSockets() {
    _liveSub = SocketService.instance.safeLiveUpdateStream.listen((data) {
      final cat = data['category']?.toString();
      final isZone = _selectedZone != null;
      if (isZone && (cat != 'safe_zone' || (data['safeZoneId'] as num?)?.toInt() != _selectedZone!.id)) {
        return;
      }
      if (!isZone && (_selectedRoute == null || cat != 'safe_route' || (data['safeRouteId'] as num?)?.toInt() != _selectedRoute!.id)) {
        return;
      }
      final uid = (data['userId'] as num?)?.toInt();
      final isCreator = _selectedZone?.isCreatedByMe ??
          _selectedRoute?.isCreatedByMe ??
          true;
      final myId = _myUserId;
      if (!isCreator && myId != null && uid != myId) return;
      final lat = double.tryParse(data['latitude']?.toString() ?? '');
      final lng = double.tryParse(data['longitude']?.toString() ?? '');
      if (uid == null || lat == null || lng == null || !mounted) return;

      setState(() {
        final idx = _members.indexWhere((m) => m.userId == uid);
        final memberStatus = (data['memberStatus'] ?? 'unknown').toString();
        final dist = (data['distanceMeters'] as num?)?.toDouble();
        final checkedAt = data['lastCheckedAt'] != null
            ? DateTime.tryParse(data['lastCheckedAt'].toString())
            : DateTime.now();
        if (idx >= 0) {
          _members[idx]
            ..latitude = lat
            ..longitude = lng
            ..status = memberStatus
            ..consentStatus = 'accepted'
            ..isOnline = true
            ..distanceMeters = dist
            ..lastSeen = checkedAt ?? DateTime.now();
        } else {
          _members.add(SafeLiveMemberModel(
            userId: uid,
            name: 'Member #$uid',
            status: memberStatus,
            consentStatus: 'accepted',
            latitude: lat,
            longitude: lng,
            isOnline: true,
            lastSeen: checkedAt ?? DateTime.now(),
            distanceMeters: dist,
          ));
        }
      });
    });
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

      SafeZoneModel? selZ = _selectedZone != null
          ? zones.firstWhereOrNull((z) => z.id == _selectedZone!.id)
          : null;
      SafeRouteModel? selR = _selectedRoute != null
          ? routes.firstWhereOrNull((r) => r.id == _selectedRoute!.id)
          : null;

      if (selZ == null && selR == null) {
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
      }

      setState(() {
        _zones = zones;
        _routes = routes;
        _selectedZone = selZ;
        _selectedRoute = selR;
      });
      await _fetchSelectedMembers();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchSelectedMembers() async {
    if (_selectedZone == null && _selectedRoute == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final detail = _selectedZone != null
          ? await SafeModuleRepo.getSafeZoneById(_selectedZone!.id)
          : await SafeModuleRepo.getSafeRouteById(_selectedRoute!.id);
      if (!mounted) return;
      final rawStates = (detail['memberStates'] as List?) ?? const [];
      final isCreator = _selectedZone?.isCreatedByMe ??
          _selectedRoute?.isCreatedByMe ??
          true;
      final myId = _myUserId;
      final parsed = rawStates
          .whereType<Map>()
          .map((e) => SafeLiveMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .where((m) => isCreator || myId == null || m.userId == myId)
          .toList();
      setState(() {
        _members
          ..clear()
          ..addAll(parsed);
        _loading = false;
      });
      final firstLoc = _members.firstWhereOrNull(
        (m) => m.consentStatus == 'accepted' && m.latitude != null && m.longitude != null,
      );
      if (firstLoc != null) {
        _focusedUserId ??= firstLoc.userId;
        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(
          LatLng(firstLoc.latitude!, firstLoc.longitude!),
          15.5,
        ));
      }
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
    return [
      LatLng(r.originLat, r.originLng),
      LatLng(r.destinationLat, r.destinationLng),
    ];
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

  Future<void> _sendManualAlert() async {
    if (_sendingAction) return;
    final isZone = _selectedZone != null;
    final refId = isZone ? _selectedZone!.id : _selectedRoute?.id;
    if (refId == null) return;
    setState(() => _sendingAction = true);
    try {
      await SafeModuleRepo.sendManualAlert(isZone: isZone, id: refId);
      if (mounted) {
        await SafeFeedbackDialog.showSuccess(
          'Alert Sent',
          'A live location alert notification has been sent.',
        );
      }
    } catch (e) {
      if (mounted) await SafeFeedbackDialog.showError('Alert Failed', e);
    } finally {
      if (mounted) setState(() => _sendingAction = false);
    }
  }

  Future<void> _triggerSos() async {
    if (_sendingAction) return;
    final isZone = _selectedZone != null;
    final refId = isZone ? _selectedZone!.id : _selectedRoute?.id;
    if (refId == null) return;
    setState(() => _sendingAction = true);
    try {
      await SafeModuleRepo.triggerSos(isZone: isZone, id: refId);
      if (mounted) {
        await SafeFeedbackDialog.showSuccess(
          'SOS Sent',
          'Emergency alert sent to the creator.',
        );
      }
    } catch (e) {
      if (mounted) await SafeFeedbackDialog.showError('SOS Failed', e);
    } finally {
      if (mounted) setState(() => _sendingAction = false);
    }
  }

  Future<void> _markReached() async {
    if (_sendingAction) return;
    final isZone = _selectedZone != null;
    final refId = isZone ? _selectedZone!.id : _selectedRoute?.id;
    if (refId == null) return;
    setState(() => _sendingAction = true);
    try {
      await SafeModuleRepo.markReachedSafely(isZone: isZone, id: refId);
      if (mounted) {
        await SafeFeedbackDialog.showSuccess(
          'Marked Reached',
          'Creator has been notified that you reached safely.',
        );
      }
    } catch (e) {
      if (mounted) await SafeFeedbackDialog.showError('Failed', e);
    } finally {
      if (mounted) setState(() => _sendingAction = false);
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
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueViolet),
            infoWindow: InfoWindow(title: z.name),
            onTap: () {
              setState(() {
                _selectedZone = z;
                _selectedRoute = null;
              });
              _fetchSelectedMembers();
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
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
            infoWindow: InfoWindow(title: '${r.name} (Start)'),
            onTap: () {
              setState(() {
                _selectedRoute = r;
                _selectedZone = null;
              });
              _fetchSelectedMembers();
              _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pts.first));
            },
          ));
          markers.add(Marker(
            markerId: MarkerId('combo_re_${r.id}'),
            position: pts.last,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange),
            infoWindow: InfoWindow(title: '${r.name} (End)'),
            onTap: () {
              setState(() {
                _selectedRoute = r;
                _selectedZone = null;
              });
              _fetchSelectedMembers();
              _mapCtrl?.animateCamera(CameraUpdate.newLatLng(pts.last));
            },
          ));
        }
      }
    }

    for (final m in _members) {
      if (m.consentStatus == 'accepted' &&
          m.latitude != null &&
          m.longitude != null) {
        final pos = LatLng(m.latitude!, m.longitude!);
        markers.add(Marker(
          markerId: MarkerId('live_m_${m.userId}'),
          position: pos,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            m.status == 'outside' || m.status == 'deviated'
                ? BitmapDescriptor.hueRed
                : BitmapDescriptor.hueGreen,
          ),
          infoWindow: InfoWindow(title: m.name, snippet: m.status),
        ));
      }
    }

    final isCreatedByMe = _selectedZone?.isCreatedByMe ??
        _selectedRoute?.isCreatedByMe ??
        (_zones.isNotEmpty ? _zones.first.isCreatedByMe : true);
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
                          'Combo · Live Tracking',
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
                  if (isCreatedByMe && (_zones.isNotEmpty || _routes.isNotEmpty))
                    IconButton(
                      tooltip: 'Edit Combo',
                      onPressed: () async {
                        final updated = await Get.to(() => SafeComboView(
                              editingZones: _zones,
                              editingRoutes: _routes,
                            ));
                        if (updated == true) _loadComboItems();
                      },
                      icon: const Icon(Icons.edit_outlined,
                          color: SafetyA4Colors.primary),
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
                  if (!isCreatedByMe)
                    Positioned(
                      top: 10.h,
                      right: 12.w,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: IconButton(
                          tooltip: 'My Location',
                          icon: const Icon(Icons.my_location_rounded,
                              color: SafetyA4Colors.primary, size: 20),
                          onPressed: () async {
                            try {
                              final pos = await Geolocator.getCurrentPosition(
                                desiredAccuracy: LocationAccuracy.high,
                              );
                              _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(
                                LatLng(pos.latitude, pos.longitude),
                                15.5,
                              ));
                            } catch (_) {}
                          },
                        ),
                      ),
                    ),
                  if (_selectedZone != null || _selectedRoute != null)
                    Positioned(
                      left: 10.w,
                      right: 10.w,
                      bottom: 10.h,
                      child: _buildLiveBottomSheet(isCreatedByMe),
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

  Widget _buildLiveBottomSheet(bool isCreatedByMe) {
    final isZone = _selectedZone != null;
    final title = isZone ? _selectedZone!.name : _selectedRoute!.name;
    final isActive =
        isZone ? _selectedZone!.isActive : _selectedRoute!.status == 'active';
    final hasAccepted = _members.any((m) => m.consentStatus == 'accepted');
    final scheduleText = isZone
        ? (_selectedZone!.scheduleEnabled
            ? '${_formatDays(_selectedZone!.activeDays ?? const [])} · ${formatSafeTime12h(_selectedZone!.startTime ?? '09:00')} – ${formatSafeTime12h(_selectedZone!.endTime ?? '18:00')}'
            : '24/7 Active')
        : (_selectedRoute!.scheduleEnabled
            ? '${_formatDays(_selectedRoute!.activeDays ?? const [])} · ${formatSafeTime12h(_selectedRoute!.startTime ?? '08:15')} – ${formatSafeTime12h(_selectedRoute!.endTime ?? '09:00')}'
            : '24/7 Active');

    return Container(
      constraints: BoxConstraints(maxHeight: 275.h),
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32.w,
                height: 32.w,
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
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    Text(
                      scheduleText,
                      style: TextStyle(
                        fontSize: 11.sp,
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: isActive
                      ? const Color(0xFFE3F4EB)
                      : SafetyA4Colors.dangerSoft,
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  isActive ? 'Active' : 'Paused',
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                    color:
                        isActive ? SafetyA4Colors.success : SafetyA4Colors.danger,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Text(
            'Members (${_members.length})',
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 6.h),
          if (_members.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 6.h),
              child: Text(
                'Waiting for member live updates...',
                style: TextStyle(
                  fontSize: 11.5.sp,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _members.length,
                separatorBuilder: (_, __) => SizedBox(height: 6.h),
                itemBuilder: (_, i) {
                  final m = _members[i];
                  final focused = _focusedUserId == m.userId;
                  final statusColor = m.status == 'outside' ||
                          m.status == 'deviated'
                      ? SafetyA4Colors.danger
                      : SafetyA4Colors.success;
                  return InkWell(
                    onTap: () {
                      setState(() => _focusedUserId = m.userId);
                      if (m.latitude != null && m.longitude != null) {
                        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(
                          LatLng(m.latitude!, m.longitude!),
                          16,
                        ));
                      }
                    },
                    borderRadius: BorderRadius.circular(10.r),
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
                      decoration: BoxDecoration(
                        color: focused
                            ? SafetyA4Colors.primarySoft
                            : SafetyA4Colors.background,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14.r,
                            backgroundColor:
                                SafetyA4Colors.primary.withValues(alpha: 0.14),
                            child: Text(
                              m.name.isNotEmpty
                                  ? m.name[0].toUpperCase()
                                  : 'M',
                              style: TextStyle(
                                fontSize: 11.sp,
                                fontWeight: FontWeight.w700,
                                color: SafetyA4Colors.primary,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              m.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            m.consentStatus != 'accepted'
                                ? m.consentStatus
                                : (m.status == 'unknown' &&
                                        m.latitude != null &&
                                        m.longitude != null
                                    ? 'Live'
                                    : m.status),
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w700,
                              color: m.consentStatus != 'accepted'
                                  ? const Color(0xFF975A16)
                                  : statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          if (isActive && hasAccepted) ...[
            SizedBox(height: 10.h),
            if (isCreatedByMe)
              SizedBox(
                width: double.infinity,
                height: 40.h,
                child: ElevatedButton.icon(
                  onPressed: _sendingAction ? null : _sendManualAlert,
                  icon: const Icon(Icons.notifications_active_outlined, size: 17),
                  label: Text(_sendingAction ? 'Sending...' : 'Send Live Alert'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafetyA4Colors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sendingAction ? null : _triggerSos,
                      icon: const Icon(Icons.sos_rounded,
                          size: 16, color: SafetyA4Colors.danger),
                      label: const Text('SOS',
                          style: TextStyle(color: SafetyA4Colors.danger)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: SafetyA4Colors.danger),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _sendingAction ? null : _markReached,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Reached'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafetyA4Colors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
