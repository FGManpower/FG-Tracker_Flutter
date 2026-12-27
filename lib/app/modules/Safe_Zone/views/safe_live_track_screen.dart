import 'dart:async';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../Core/constant/pref_res.dart';
import '../../../Core/values/global.dart';

class SafeLiveTrackScreen extends StatefulWidget {
  final SafeZoneModel? zone;
  final SafeRouteModel? route;
  final VoidCallback? onEditPressed;

  const SafeLiveTrackScreen({
    Key? key,
    this.zone,
    this.route,
    this.onEditPressed,
  })  : assert(zone != null || route != null),
        super(key: key);

  @override
  State<SafeLiveTrackScreen> createState() => _SafeLiveTrackScreenState();
}

class _SafeLiveTrackScreenState extends State<SafeLiveTrackScreen> {
  GoogleMapController? _mapCtrl;
  StreamSubscription<Map<String, dynamic>>? _liveSub;
  StreamSubscription<Map<String, dynamic>>? _consentSub;

  bool _loading = true;
  bool _sendingManualAlert = false;
  bool _followTarget = true;
  int? _focusedUserId;
  String _parentConsentStatus = 'accepted';
  final List<SafeLiveMemberModel> _members = [];
  List<LatLng> _routePoints = [];

  bool get _isZone => widget.zone != null;
  int get _refId => _isZone ? widget.zone!.id : widget.route!.id;
  String get _title => _isZone ? widget.zone!.name : widget.route!.name;
  bool get _isCreatedByMe =>
      _isZone ? widget.zone!.isCreatedByMe : widget.route!.isCreatedByMe;
  bool get _isRecordActive =>
      _isZone ? widget.zone!.isActive : widget.route!.status == 'active';
  bool get _hasAcceptedMember =>
      _members.any((m) => m.consentStatus == 'accepted') ||
      _parentConsentStatus == 'accepted';

  @override
  void initState() {
    super.initState();
    _parentConsentStatus =
        _isZone ? widget.zone!.consentStatus : widget.route!.consentStatus;
    if (!_isZone && widget.route!.encodedPolyline != null) {
      _routePoints = _decodePolyline(widget.route!.encodedPolyline!);
    }
    _fetchLiveDetails();
    _listenSockets();
  }

  @override
  void dispose() {
    _liveSub?.cancel();
    _consentSub?.cancel();
    _mapCtrl?.dispose();
    super.dispose();
  }

  int? get _myUserId =>
      int.tryParse(Global.storageServices.get(PrefConst.userId)?.toString() ?? '');

  void _listenSockets() {
    final socketService = SocketService.instance;
    _liveSub = socketService.safeLiveUpdateStream.listen((data) {
      final cat = data['category']?.toString();
      final idKey = _isZone ? 'safeZoneId' : 'safeRouteId';
      final expectedCat = _isZone ? 'safe_zone' : 'safe_route';
      if (cat != expectedCat) return;
      if ((data[idKey] as num?)?.toInt() != _refId) return;

      final uid = (data['userId'] as num?)?.toInt();
      final myId = _myUserId;
      if (!_isCreatedByMe && myId != null && uid != myId) return;
      final lat = double.tryParse(data['latitude']?.toString() ?? '');
      final lng = double.tryParse(data['longitude']?.toString() ?? '');
      if (uid == null || lat == null || lng == null) return;

      if (!mounted) return;
      setState(() {
        _parentConsentStatus = 'accepted';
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
          _members.add(
            SafeLiveMemberModel(
              userId: uid,
              name: appL10n.safety_memberNumber(uid),
              status: memberStatus,
              consentStatus: 'accepted',
              latitude: lat,
              longitude: lng,
              isOnline: true,
              lastSeen: checkedAt ?? DateTime.now(),
              distanceMeters: dist,
            ),
          );
        }
      });

      if (_followTarget && (_focusedUserId == null || _focusedUserId == uid)) {
        _animateTo(LatLng(lat, lng));
      }
    });

    _consentSub = socketService.safeConsentUpdateStream.listen((data) {
      final cat = data['category']?.toString();
      final expectedCat = _isZone ? 'safe_zone' : 'safe_route';
      if (cat != expectedCat) return;
      if ((data['referenceId'] as num?)?.toInt() != _refId) return;

      final uid = (data['userId'] as num?)?.toInt();
      final newConsent = (data['consentStatus'] ?? 'pending').toString();
      if (!mounted) return;

      setState(() {
        if ((_isZone ? widget.zone!.targetType : widget.route!.targetType) == 'single') {
          _parentConsentStatus = newConsent;
        }
        if (uid != null) {
          final idx = _members.indexWhere((m) => m.userId == uid);
          if (idx >= 0) {
            _members[idx].consentStatus = newConsent;
          }
        }
      });

      if (newConsent == 'accepted') {
        _fetchLiveDetails();
      }
    });
  }

  Future<void> _triggerSos() async {
    if (_sendingManualAlert) return;
    setState(() => _sendingManualAlert = true);
    try {
      final firstLoc = _members.firstWhereOrNull((m) => m.latitude != null && m.longitude != null);
      await SafeModuleRepo.triggerSos(
        isZone: _isZone,
        id: _refId,
        latitude: firstLoc?.latitude,
        longitude: firstLoc?.longitude,
      );
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        'SOS Sent',
        'Emergency SOS alert with your location has been sent to the creator.',
      );
    } catch (e) {
      if (!mounted) return;
      await SafeFeedbackDialog.showError('SOS Failed', e);
    } finally {
      if (mounted) setState(() => _sendingManualAlert = false);
    }
  }

  Future<void> _markReachedSafely() async {
    if (_sendingManualAlert) return;
    setState(() => _sendingManualAlert = true);
    try {
      final firstLoc = _members.firstWhereOrNull((m) => m.latitude != null && m.longitude != null);
      await SafeModuleRepo.markReachedSafely(
        isZone: _isZone,
        id: _refId,
        latitude: firstLoc?.latitude,
        longitude: firstLoc?.longitude,
      );
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        'Confirmed',
        'Your safe arrival / check-in has been sent to the creator.',
      );
      _fetchLiveDetails();
    } catch (e) {
      if (!mounted) return;
      await SafeFeedbackDialog.showError('Confirmation Failed', e);
    } finally {
      if (mounted) setState(() => _sendingManualAlert = false);
    }
  }

  Future<void> _openSummarySheet() async {
    try {
      final data = await SafeModuleRepo.getMonitorSummary(isZone: _isZone, id: _refId);
      if (!mounted) return;
      final alerts = (data['alerts'] as List?) ?? const [];
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${_isZone ? 'Safe Zone' : 'Safe Route'} Summary',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: _summaryStat('Total Alerts', '${data['totalAlerts'] ?? 0}'),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _summaryStat('Exits / Deviations', '${data['exitOrDeviationCount'] ?? 0}'),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: _summaryStat('Max Off', '${data['maxDistanceMeters'] ?? 0} m'),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Text(
                'Recent Timeline (${data['acceptedCount'] ?? 0}/${data['memberCount'] ?? 0} accepted)',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600, color: SafetyA4Colors.textSecondary),
              ),
              SizedBox(height: 8.h),
              Expanded(
                child: alerts.isEmpty
                    ? Center(child: Text('No alerts recorded yet.', style: TextStyle(fontSize: 12.sp, color: SafetyA4Colors.textSecondary)))
                    : ListView.separated(
                        itemCount: alerts.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final a = Map<String, dynamic>.from(alerts[i] as Map);
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.notifications_none_rounded, size: 18, color: SafetyA4Colors.primary),
                            title: Text((a['message'] ?? '').toString(), style: TextStyle(fontSize: 12.sp)),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) await SafeFeedbackDialog.showError('Summary Error', e);
    }
  }

  Widget _summaryStat(String label, String val) {
    return Container(
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: SafetyA4Colors.background,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 10.sp, color: SafetyA4Colors.textSecondary)),
          SizedBox(height: 3.h),
          Text(val, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700, color: SafetyA4Colors.textPrimary)),
        ],
      ),
    );
  }

  Future<void> _triggerManualAlert() async {
    if (_sendingManualAlert) return;
    setState(() => _sendingManualAlert = true);
    try {
      await SafeModuleRepo.sendManualAlert(
        isZone: _isZone,
        id: _refId,
        targetUserId: _focusedUserId,
      );
      if (!mounted) return;
      await SafeFeedbackDialog.showSuccess(
        'Alert Sent',
        'A live location alert notification has been sent to the accepted user(s).',
      );
    } catch (e) {
      if (!mounted) return;
      await SafeFeedbackDialog.showError('Alert Failed', e);
    } finally {
      if (mounted) setState(() => _sendingManualAlert = false);
    }
  }

  Future<void> _fetchLiveDetails() async {
    try {
      final detail = _isZone
          ? await SafeModuleRepo.getSafeZoneById(_refId)
          : await SafeModuleRepo.getSafeRouteById(_refId);
      if (!mounted) return;

      final rawStates = (detail['memberStates'] as List?) ?? const [];
      final myId = _myUserId;
      final parsedMembers = rawStates
          .whereType<Map>()
          .map((e) => SafeLiveMemberModel.fromJson(Map<String, dynamic>.from(e)))
          .where((m) => _isCreatedByMe || myId == null || m.userId == myId)
          .toList();

      List<LatLng> pts = _routePoints;
      if (!_isZone && detail['waypoints'] is List) {
        final wps = (detail['waypoints'] as List)
            .whereType<Map>()
            .map((e) {
              final la = double.tryParse(e['lat']?.toString() ?? '');
              final ln = double.tryParse(e['lng']?.toString() ?? '');
              return (la != null && ln != null) ? LatLng(la, ln) : null;
            })
            .whereType<LatLng>()
            .toList();
        if (wps.isNotEmpty) pts = wps;
      }

      setState(() {
        _parentConsentStatus =
            (detail['consentStatus'] ?? _parentConsentStatus).toString();
        _members
          ..clear()
          ..addAll(parsedMembers);
        _routePoints = pts;
        _loading = false;
      });

      // Focus first accepted member with coordinates
      final firstWithLoc = _members.firstWhereOrNull(
        (m) => m.consentStatus == 'accepted' && m.latitude != null && m.longitude != null,
      );
      if (firstWithLoc != null) {
        _focusedUserId ??= firstWithLoc.userId;
        _animateTo(LatLng(firstWithLoc.latitude!, firstWithLoc.longitude!));
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _animateTo(LatLng target) {
    _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(target, 16));
  }

  LatLng _initialCenter() {
    final live = _members.firstWhereOrNull(
      (m) => m.consentStatus == 'accepted' && m.latitude != null && m.longitude != null,
    );
    if (live != null) return LatLng(live.latitude!, live.longitude!);

    if (_isZone) {
      final z = widget.zone!;
      if (z.centerLat != null && z.centerLng != null) {
        return LatLng(z.centerLat!, z.centerLng!);
      }
      if (z.polygonCoords != null && z.polygonCoords!.isNotEmpty) {
        return LatLng(z.polygonCoords!.first['lat']!, z.polygonCoords!.first['lng']!);
      }
      return const LatLng(19.0760, 72.8777);
    } else {
      return LatLng(widget.route!.originLat, widget.route!.originLng);
    }
  }

  Set<Circle> _buildCircles() {
    if (_isZone && widget.zone!.zoneShape == 'circle') {
      final z = widget.zone!;
      if (z.centerLat != null && z.centerLng != null) {
        return {
          Circle(
            circleId: CircleId('zone_${z.id}'),
            center: LatLng(z.centerLat!, z.centerLng!),
            radius: (z.radiusMeters ?? 200).toDouble(),
            fillColor: SafeColors.primary.withOpacity(0.16),
            strokeColor: SafeColors.primary,
            strokeWidth: 2,
          ),
        };
      }
    }
    return {};
  }

  Set<Polygon> _buildPolygons() {
    if (_isZone &&
        widget.zone!.zoneShape == 'polygon' &&
        (widget.zone!.polygonCoords?.length ?? 0) >= 3) {
      final pts = widget.zone!.polygonCoords!
          .map((e) => LatLng(e['lat']!, e['lng']!))
          .toList();
      return {
        Polygon(
          polygonId: PolygonId('poly_${widget.zone!.id}'),
          points: pts,
          fillColor: SafeColors.primary.withOpacity(0.16),
          strokeColor: SafeColors.primary,
          strokeWidth: 2,
        ),
      };
    }
    return {};
  }

  Set<Polyline> _buildPolylines() {
    if (!_isZone && _routePoints.length >= 2) {
      return {
        Polyline(
          polylineId: PolylineId('route_${widget.route!.id}'),
          points: _routePoints,
          color: SafeColors.primary,
          width: 5,
        ),
      };
    }
    return {};
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};

    if (!_isZone) {
      final r = widget.route!;
      markers.add(
        Marker(
          markerId: const MarkerId('origin'),
          position: LatLng(r.originLat, r.originLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
          infoWindow: InfoWindow(
              title: context.l10n.safeRoute_start, snippet: r.originName ?? ''),
        ),
      );
      markers.add(
        Marker(
          markerId: const MarkerId('destination'),
          position: LatLng(r.destinationLat, r.destinationLng),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
          infoWindow: InfoWindow(
              title: context.l10n.safeRoute_destination,
              snippet: r.destinationName ?? ''),
        ),
      );
    }

    for (final m in _members) {
      if (m.consentStatus != 'accepted' || m.latitude == null || m.longitude == null) {
        continue;
      }
      double hue = BitmapDescriptor.hueOrange;
      if (m.status == 'inside' || m.status == 'on_route') {
        hue = BitmapDescriptor.hueGreen;
      } else if (m.status == 'outside' || m.status == 'deviated') {
        hue = BitmapDescriptor.hueRed;
      } else if (m.status == 'arrived') {
        hue = BitmapDescriptor.hueBlue;
      }
      markers.add(
        Marker(
          markerId: MarkerId('member_${m.userId}'),
          position: LatLng(m.latitude!, m.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(hue),
          infoWindow: InfoWindow(
            title: m.name,
            snippet: _formatStatusLabel(
              m.status,
              m.distanceMeters,
              hasLocation: m.latitude != null && m.longitude != null,
            ),
          ),
        ),
      );
    }
    return markers;
  }

  String _formatStatusLabel(
    String status,
    double? dist, {
    bool hasLocation = false,
  }) {
    switch (status) {
      case 'inside':
        return context.l10n.safeZone_statusInside;
      case 'outside':
        return context.l10n.safeZone_statusOutside;
      case 'on_route':
        return context.l10n.safety_statusOnRoute;
      case 'deviated':
        return dist != null
            ? context.l10n.safety_statusDeviatedMeters(dist.round())
            : context.l10n.safety_statusOffRoute;
      case 'arrived':
        return context.l10n.safety_statusArrived;
      default:
        return hasLocation
            ? 'Live'
            : context.l10n.safety_statusWaitingGps;
    }
  }

  Color _statusColor(String status, {bool hasLocation = false}) {
    switch (status) {
      case 'inside':
      case 'on_route':
        return Colors.green.shade700;
      case 'outside':
      case 'deviated':
        return Colors.red.shade700;
      case 'arrived':
        return Colors.blue.shade700;
      default:
        return hasLocation ? Colors.blue.shade700 : Colors.orange.shade700;
    }
  }

  String _timeAgo(DateTime? dt) {
    if (dt == null) return context.l10n.safety_noPingYet;
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 15) return context.l10n.common_justNow;
    if (diff.inSeconds < 60) {
      return context.l10n.safety_secondsAgo(diff.inSeconds);
    }
    if (diff.inMinutes < 60) {
      return context.l10n.safety_minutesAgoShort(diff.inMinutes);
    }
    return context.l10n.safety_hoursAgoShort(diff.inHours);
  }

  List<LatLng> _decodePolyline(String encoded) {
    final List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;
    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;
      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      final dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;
      poly.add(LatLng(lat / 1e5, lng / 1e5));
    }
    return poly;
  }

  @override
  Widget build(BuildContext context) {
    final socketConnected = SocketService.instance.isSocketConnected;
    final targetType = _isZone ? widget.zone!.targetType : widget.route!.targetType;

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition:
                CameraPosition(target: _initialCenter(), zoom: 15),
            onMapCreated: (ctrl) => _mapCtrl = ctrl,
            onCameraMoveStarted: () {
              if (_followTarget) setState(() => _followTarget = false);
            },
            circles: _buildCircles(),
            polygons: _buildPolygons(),
            polylines: _buildPolylines(),
            markers: _buildMarkers(),
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
          ),
          // Floating A4 Top Header
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 0),
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: SafetyA4Colors.border),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(23, 20, 43, 0.10),
                        blurRadius: 16,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 9.h,
                        ),
                        child: Row(
                          children: [
                            AppBackButton(
                              onTap: () => Navigator.of(context).pop(),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.sp.clamp(13.0, 15.5),
                                      fontFamily: FontFamily.interBold,
                                      fontWeight: FontWeight.w700,
                                      color: SafetyA4Colors.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 3.h),
                                  Row(
                                    children: [
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6.w,
                                          vertical: 2.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _isZone
                                              ? SafetyA4Colors.primarySoft
                                              : SafetyA4Colors.routeSoft,
                                          borderRadius:
                                              BorderRadius.circular(6.r),
                                        ),
                                        child: Text(
                                          _isZone
                                              ? context.l10n.safeZone_badgeCaps
                                              : context
                                                  .l10n.safety_routeBadgeCaps,
                                          style: TextStyle(
                                            fontSize: 9.sp.clamp(8.5, 10.0),
                                            fontFamily: FontFamily.interBold,
                                            fontWeight: FontWeight.w700,
                                            color: _isZone
                                                ? SafetyA4Colors.primary
                                                : SafetyA4Colors.routeBlue,
                                            letterSpacing: 0.3,
                                          ),
                                        ),
                                      ),
                                      SizedBox(width: 6.w),
                                      Icon(
                                        Icons.circle,
                                        size: 7.r,
                                        color: socketConnected
                                            ? SafetyA4Colors.success
                                            : Colors.orange,
                                      ),
                                      SizedBox(width: 4.w),
                                      Flexible(
                                        child: Text(
                                          socketConnected
                                              ? context
                                                  .l10n.safety_liveTrackingCaps
                                              : context
                                                  .l10n.safety_reconnectingCaps,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 9.5.sp.clamp(9.0, 10.5),
                                            fontFamily:
                                                FontFamily.interSemiBold,
                                            fontWeight: FontWeight.w600,
                                            color: socketConnected
                                                ? SafetyA4Colors.success
                                                : Colors.orange.shade800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(width: 6.w),
                            if (_isCreatedByMe && _isRecordActive && _hasAcceptedMember) ...[
                              Semantics(
                                button: true,
                                label: 'Send Live Location Alert',
                                child: Material(
                                  color: SafetyA4Colors.danger.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: InkWell(
                                    onTap: _sendingManualAlert ? null : _triggerManualAlert,
                                    borderRadius: BorderRadius.circular(10.r),
                                    child: Container(
                                      height: 36,
                                      padding: EdgeInsets.symmetric(horizontal: 10.w),
                                      alignment: Alignment.center,
                                      child: _sendingManualAlert
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: SafetyA4Colors.danger,
                                              ),
                                            )
                                          : Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.notifications_active_rounded,
                                                  color: SafetyA4Colors.danger,
                                                  size: 16,
                                                ),
                                                SizedBox(width: 4.w),
                                                Text(
                                                  'Alert',
                                                  style: TextStyle(
                                                    fontFamily: FontFamily.interBold,
                                                    fontSize: 11.sp,
                                                    fontWeight: FontWeight.w700,
                                                    color: SafetyA4Colors.danger,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                            ],
                            if (!_isCreatedByMe && _isRecordActive && _hasAcceptedMember) ...[
                              Material(
                                color: SafetyA4Colors.primarySoft,
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: () async {
                                    try {
                                      final pos =
                                          await Geolocator.getCurrentPosition(
                                        desiredAccuracy: LocationAccuracy.high,
                                      );
                                      _animateTo(LatLng(
                                          pos.latitude, pos.longitude));
                                    } catch (_) {}
                                  },
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.my_location_rounded,
                                      color: SafetyA4Colors.primary,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Material(
                                color: SafetyA4Colors.danger,
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: _sendingManualAlert ? null : _triggerSos,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8),
                                    child: Text(
                                      'SOS',
                                      style: TextStyle(
                                        fontFamily: FontFamily.interBold,
                                        fontSize: 11.sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Material(
                                color: SafetyA4Colors.success.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: _sendingManualAlert ? null : _markReachedSafely,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.check_circle_outline_rounded,
                                      color: SafetyA4Colors.success,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                            ],
                            if (_isCreatedByMe) ...[
                              Material(
                                color: SafetyA4Colors.background,
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: _openSummarySheet,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.analytics_outlined,
                                      color: SafetyA4Colors.textPrimary,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 6.w),
                            ],
                            Semantics(
                              button: true,
                              label: context.l10n.safety_refreshLiveLocation,
                              child: Material(
                                color: SafetyA4Colors.background,
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: _fetchLiveDetails,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: const SizedBox(
                                    width: 36,
                                    height: 36,
                                    child: Icon(
                                      Icons.refresh_rounded,
                                      color: SafetyA4Colors.textPrimary,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (widget.onEditPressed != null) ...[
                              SizedBox(width: 6.w),
                              Semantics(
                                button: true,
                                label: context.l10n.common_edit,
                                child: Material(
                                  color: SafetyA4Colors.primarySoft,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(context).pop();
                                      widget.onEditPressed?.call();
                                    },
                                    borderRadius: BorderRadius.circular(10.r),
                                    child: const SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: Icon(
                                        Icons.edit_outlined,
                                        color: SafetyA4Colors.primary,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_loading)
                        const LinearProgressIndicator(
                          minHeight: 2.5,
                          color: SafetyA4Colors.primary,
                          backgroundColor: SafetyA4Colors.primarySoft,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 14.w,
            bottom: 204.h,
            child: Semantics(
              button: true,
              label: context.l10n.safety_centerMapOnMember,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: SafetyA4Colors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(23, 20, 43, 0.12),
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14.r),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14.r),
                    onTap: () {
                      setState(() => _followTarget = true);
                      final focus = _members.firstWhereOrNull(
                        (m) =>
                            (_focusedUserId == null ||
                                m.userId == _focusedUserId) &&
                            m.consentStatus == 'accepted' &&
                            m.latitude != null &&
                            m.longitude != null,
                      );
                      if (focus != null) {
                        _animateTo(LatLng(focus.latitude!, focus.longitude!));
                      } else {
                        _animateTo(_initialCenter());
                      }
                    },
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        _followTarget ? Icons.gps_fixed : Icons.gps_not_fixed,
                        color: SafetyA4Colors.primary,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 12.w,
            right: 12.w,
            bottom: 14.h,
            child: SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(color: SafetyA4Colors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(23, 20, 43, 0.12),
                      blurRadius: 18,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: targetType == 'single' && _parentConsentStatus != 'accepted'
                    ? _buildConsentBanner(_parentConsentStatus)
                    : _buildMembersPanel(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConsentBanner(String consent) {
    final isPending = consent == 'pending';
    final badgeBg = isPending
        ? const Color(0xFFFFF4E5)
        : SafetyA4Colors.dangerSoft;
    final badgeColor =
        isPending ? Colors.orange.shade800 : SafetyA4Colors.danger;

    return Row(
      children: [
        Container(
          width: 42.w,
          height: 42.w,
          decoration: BoxDecoration(
            color: badgeBg,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(
            isPending ? Icons.hourglass_top_rounded : Icons.block_rounded,
            color: badgeColor,
            size: 22.r,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isPending
                    ? context.l10n.safety_waitingUserAcceptance
                    : context.l10n.safety_trackingDeclinedByUser,
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              SizedBox(height: 3.h),
              Text(
                isPending
                    ? context.l10n.safety_waitingAcceptanceDesc
                    : context.l10n.safety_trackingDeclinedDesc(_isZone
                        ? context.l10n.safeZone_title
                        : context.l10n.safeRoute_title),
                style: TextStyle(
                  fontSize: 11.5.sp.clamp(11.0, 13.0),
                  fontFamily: FontFamily.interRegular,
                  color: SafetyA4Colors.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Widget _buildMembersPanel() {
    if (_members.isEmpty) {
      return Row(
        children: [
          Container(
            width: 38.w,
            height: 38.w,
            decoration: BoxDecoration(
              color: SafetyA4Colors.primarySoft,
              borderRadius: BorderRadius.circular(11.r),
            ),
            child: Icon(
              Icons.gps_not_fixed_rounded,
              color: SafetyA4Colors.primary,
              size: 19.r,
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              context.l10n.safety_waitingInitialGps,
              style: TextStyle(
                fontSize: 12.5.sp.clamp(11.5, 13.5),
                fontFamily: FontFamily.interMedium,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(left: 2.w, right: 2.w, bottom: 8.h),
          child: Row(
            children: [
              Text(
                context.l10n.safety_monitoredMembersCount(_members.length),
                style: TextStyle(
                  fontSize: 11.5.sp.clamp(11.0, 12.5),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              const Spacer(),
              if (_members.length > 1)
                Text(
                  context.l10n.safety_tapToFocus,
                  style: TextStyle(
                    fontSize: 10.5.sp.clamp(10.0, 11.5),
                    fontFamily: FontFamily.interMedium,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 114.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _members.length,
            separatorBuilder: (_, __) => SizedBox(width: 10.w),
            itemBuilder: (_, i) {
              final m = _members[i];
              final accepted = m.consentStatus == 'accepted';
              final color =
                  accepted
                      ? _statusColor(
                          m.status,
                          hasLocation:
                              m.latitude != null && m.longitude != null,
                        )
                      : SafetyA4Colors.textSecondary;
              final isFocused = _focusedUserId == m.userId;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16.r),
                  onTap: () {
                    setState(() {
                      _focusedUserId = m.userId;
                      _followTarget = true;
                    });
                    if (accepted && m.latitude != null && m.longitude != null) {
                      _animateTo(LatLng(m.latitude!, m.longitude!));
                    }
                  },
                  child: Container(
                    width: _members.length == 1 ? 312.w : 244.w,
                    padding: EdgeInsets.all(11.w),
                    decoration: BoxDecoration(
                      color: isFocused
                          ? SafetyA4Colors.primarySoft.withValues(alpha: 0.65)
                          : SafetyA4Colors.background,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(
                        color: isFocused
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.border,
                        width: isFocused ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  width: 30.w,
                                  height: 30.w,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: isFocused
                                        ? SafetyA4Colors.primary
                                        : SafetyA4Colors.primaryDark,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    _initials(m.name),
                                    style: TextStyle(
                                      fontSize: 10.5.sp.clamp(9.5, 11.5),
                                      fontFamily: FontFamily.interBold,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: Container(
                                    width: 10.w,
                                    height: 10.w,
                                    decoration: BoxDecoration(
                                      color: accepted && m.isOnline
                                          ? SafetyA4Colors.success
                                          : Colors.grey.shade400,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: Text(
                                m.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.sp.clamp(12.0, 14.5),
                                  color: SafetyA4Colors.textPrimary,
                                ),
                              ),
                            ),
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 3.h,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8.r),
                              ),
                              child: Text(
                                accepted
                                    ? _formatStatusLabel(
                                        m.status,
                                        m.distanceMeters,
                                        hasLocation: m.latitude != null &&
                                            m.longitude != null,
                                      )
                                    : m.consentStatus.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9.5.sp.clamp(9.0, 10.5),
                                  fontFamily: FontFamily.interBold,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8.r),
                            border: Border.all(color: SafetyA4Colors.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.location_on_outlined,
                                size: 12.r,
                                color: SafetyA4Colors.primary,
                              ),
                              SizedBox(width: 4.w),
                              Flexible(
                                child: Text(
                                  accepted
                                      ? (m.latitude != null
                                          ? '${m.latitude!.toStringAsFixed(5)}, ${m.longitude!.toStringAsFixed(5)}'
                                          : context
                                              .l10n.safety_noCoordinatesYet)
                                      : context.l10n
                                          .safety_consentStatus(m.consentStatus),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5.sp.clamp(10.0, 11.5),
                                    fontFamily: FontFamily.interSemiBold,
                                    fontWeight: FontWeight.w600,
                                    color: SafetyA4Colors.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 11.r,
                              color: SafetyA4Colors.textSecondary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              context.l10n
                                  .safety_updatedAgo(_timeAgo(m.lastSeen)),
                              style: TextStyle(
                                fontSize: 10.sp.clamp(9.5, 11.0),
                                fontFamily: FontFamily.interMedium,
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
