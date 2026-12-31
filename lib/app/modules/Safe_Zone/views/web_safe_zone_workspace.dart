import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';

enum _SafeViewMode {
  dashboard,
  createZone,
  zoneActivated,
  createRoute,
  plans,
  checkout,
  paymentSuccess,
}

class WebSafeZoneWorkspace extends StatefulWidget {
  const WebSafeZoneWorkspace({
    super.key,
    required this.webToken,
    this.initialShowPlans = false,
  });

  final String webToken;
  final bool initialShowPlans;

  @override
  State<WebSafeZoneWorkspace> createState() => _WebSafeZoneWorkspaceState();
}

class _WebSafeZoneWorkspaceState extends State<WebSafeZoneWorkspace> {
  _SafeViewMode _viewMode = _SafeViewMode.dashboard;
  int _activeTab = 0; // 0 = Zones, 1 = Routes, 2 = Alerts
  int _ownerFilter = 0; // 0 = All, 1 = Created by Me, 2 = Assigned to Me

  bool _loading = true;
  List<Map<String, dynamic>> _zones = [];
  List<Map<String, dynamic>> _routes = [];
  List<Map<String, dynamic>> _subscriptions = [];
  List<Map<String, dynamic>> _alerts = [];
  List<Map<String, dynamic>> _members = [];
  bool _submittingRoute = false;
  String _scheduleStart = '09:00';
  String _scheduleEnd = '18:00';

  GoogleMapController? _mapCtrl;
  Map<String, dynamic>? _selectedZone;
  Map<String, dynamic>? _selectedRoute;
  LatLng? _pickedCenter;
  StreamSubscription<Map<String, dynamic>>? _safeSub;

  // Create Safe Zone wizard state
  int _zoneStep = 2; // 2 = Zone, 3 = Schedule
  bool _zoneIsGroup = false;
  int _selectedMemberIdx = 0;
  String _zoneShape = 'Circle';
  double _zoneRadius = 500;
  bool _scheduleEnabled = true;
  final List<bool> _scheduleDays = [false, true, true, true, true, true, false];
  String _notifyTimer = '5 min';
  final TextEditingController _zoneSearchCtrl = TextEditingController(text: 'Ghatkopar West, Mumbai');
  final TextEditingController _zoneNameCtrl = TextEditingController(text: 'Ghatkopar West, Mumbai');
  bool _submittingZone = false;

  // Create Safe Route wizard state
  final TextEditingController _routeFromCtrl = TextEditingController(text: 'Ghatkopar West, Mumbai');
  final TextEditingController _routeToCtrl = TextEditingController(text: 'Ghatkopar, Mumbai');
  int _routeModeIdx = 0; // 0 = driving, 1 = walk, 2 = corridor
  int _selectedRouteOption = 0; // 0 = Route A, 1 = Route B
  double _allowedDeviation = 500;

  // Plans & Checkout state
  bool _planIsRoute = false;
  bool _planIsGroup = true;
  int _planDurationIdx = 2; // 0 = Monthly, 1 = Quarterly, 2 = Yearly
  int _checkoutSeats = 10;
  final TextEditingController _promoCtrl = TextEditingController();
  bool _promoApplied = false;

  static const CameraPosition _defaultCamera = CameraPosition(
    target: LatLng(19.0868, 72.9080),
    zoom: 13,
  );

  @override
  void initState() {
    super.initState();
    if (widget.initialShowPlans) {
      _viewMode = _SafeViewMode.plans;
    }
    _loadAll();
    _safeSub = WebSocketSyncService.instance.onSafeEvent.listen((event) {
      if (!mounted) return;
      final evtName = (event['_event'] ?? '').toString();
      if (evtName.contains('alert')) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade700,
            content: Text(
              (event['message'] ?? event['title'] ?? 'New Safe Alert: $evtName').toString(),
            ),
          ),
        );
      }
      _loadAll(silent: true);
    });
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  List<Map<String, dynamic>> _extractList(dynamic raw, List<String> keys) {
    if (raw is List) {
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (raw is Map) {
      for (final k in keys) {
        if (raw[k] is List) {
          return (raw[k] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
      if (raw['data'] is Map) {
        final nested = raw['data'] as Map;
        for (final k in keys) {
          if (nested[k] is List) {
            return (nested[k] as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
          }
        }
      }
    }
    return [];
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent && mounted) setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dio().get('safe-zones'),
        _dio().get('safe-routes'),
        _dio().get('safe/subscriptions/my'),
        _dio().get('safe/alerts'),
        _dio().get('chat-list', queryParameters: {'page': 1, 'limit': 20}).catchError((_) => Response(requestOptions: RequestOptions(path: 'chat-list'), data: const [])),
      ]);

      if (mounted) {
        setState(() {
          _zones = _extractList(results[0].data, ['safeZones', 'zones', 'data']);
          _routes = _extractList(results[1].data, ['safeRoutes', 'routes', 'data']);
          _subscriptions = _extractList(results[2].data, ['subscriptions', 'data']);
          _alerts = _extractList(results[3].data, ['alerts', 'data']);
          _members = _extractList(results[4].data, ['chats', 'data']);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteItem(String type, String id) async {
    if (id.isEmpty) return;
    final path = type == 'route' ? 'safe-routes/$id' : 'safe-zones/$id';
    try {
      await _dio().delete(path);
      await _loadAll(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete: $e')),
        );
      }
    }
  }

  Future<void> _submitCreateRoute() async {
    if (_submittingRoute) return;
    setState(() => _submittingRoute = true);
    try {
      await _dio().post('safe-routes', data: {
        'name': '${_routeFromCtrl.text.trim()} → ${_routeToCtrl.text.trim()}',
        'routeMode': _routeModeIdx == 0 ? 'driving' : 'walking',
        'deviationMeters': _allowedDeviation.round(),
        'waypoints': [
          {'lat': 19.0760, 'lng': 72.8980},
          {'lat': 19.0845, 'lng': 72.9080},
          {'lat': 19.0920, 'lng': 72.9180},
        ],
      });
      await _loadAll(silent: true);
    } catch (_) {}
    if (mounted) {
      setState(() {
        _submittingRoute = false;
        _viewMode = _SafeViewMode.dashboard;
        _activeTab = 1;
      });
    }
  }

  Future<void> _respondConsent(String type, String id, String decision) async {
    final path = type == 'zone' ? 'safe-zones/$id/respond' : 'safe-routes/$id/respond';
    try {
      await _dio().post(path, data: {'status': decision});
      await _loadAll(silent: true);
    } catch (_) {}
  }

  Future<void> _markAlertRead(String id) async {
    try {
      await _dio().patch('safe/alerts/$id/read');
      await _loadAll(silent: true);
    } catch (_) {}
  }

  Future<void> _submitCreateZone() async {
    if (_submittingZone) return;
    setState(() => _submittingZone = true);
    final name = _zoneNameCtrl.text.trim().isEmpty
        ? _zoneSearchCtrl.text.trim()
        : _zoneNameCtrl.text.trim();
    final center = _pickedCenter ?? const LatLng(19.0868, 72.9080);
    final hasCombo = _subscriptions.any((s) => s['featureType'] == 'combo');
    try {
      await _dio().post('safe-zones', data: {
        'name': name.isEmpty ? 'Safe Zone' : name,
        'zoneType': _zoneShape.toLowerCase(),
        'centerLat': center.latitude,
        'centerLng': center.longitude,
        'radiusMeters': _zoneRadius.round(),
        'isCombo': hasCombo,
      });
      await _loadAll(silent: true);
      if (mounted) {
        setState(() {
          _submittingZone = false;
          _viewMode = _SafeViewMode.zoneActivated;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _submittingZone = false;
          _viewMode = _SafeViewMode.zoneActivated;
        });
      }
    }
  }

  Set<Circle> _buildCircles() {
    final circles = <Circle>{};
    if (_viewMode == _SafeViewMode.createZone || _viewMode == _SafeViewMode.zoneActivated) {
      final center = _pickedCenter ?? const LatLng(19.0868, 72.9080);
      circles.add(
        Circle(
          circleId: const CircleId('draft_zone'),
          center: center,
          radius: _zoneRadius,
          fillColor: const Color(0xFF5B4CE6).withValues(alpha: 0.16),
          strokeColor: _viewMode == _SafeViewMode.zoneActivated
              ? const Color(0xFF10B981)
              : const Color(0xFF5B4CE6),
          strokeWidth: 2,
        ),
      );
      return circles;
    }

    for (final z in _zones) {
      final lat = double.tryParse((z['centerLat'] ?? '').toString());
      final lng = double.tryParse((z['centerLng'] ?? '').toString());
      final radius = double.tryParse((z['radiusMeters'] ?? '200').toString());
      final id = (z['id'] ?? '').toString();
      if (lat == null || lng == null || radius == null || id.isEmpty) continue;

      final isSelected = _selectedZone?['id']?.toString() == id;
      circles.add(
        Circle(
          circleId: CircleId('zone_$id'),
          center: LatLng(lat, lng),
          radius: radius,
          fillColor: (isSelected ? const Color(0xFF5B4CE6) : Colors.teal).withValues(alpha: 0.18),
          strokeColor: isSelected ? const Color(0xFF5B4CE6) : Colors.teal,
          strokeWidth: isSelected ? 3 : 2,
        ),
      );
    }
    return circles;
  }

  Set<Polyline> _buildPolylines() {
    final lines = <Polyline>{};
    if (_viewMode == _SafeViewMode.createRoute) {
      lines.add(
        Polyline(
          polylineId: const PolylineId('draft_route_a'),
          points: const [
            LatLng(19.0760, 72.8980),
            LatLng(19.0845, 72.9080),
            LatLng(19.0920, 72.9180),
          ],
          color: _selectedRouteOption == 0 ? const Color(0xFF5B4CE6) : Colors.grey.shade400,
          width: _selectedRouteOption == 0 ? 5 : 3,
        ),
      );
      lines.add(
        Polyline(
          polylineId: const PolylineId('draft_route_b'),
          points: const [
            LatLng(19.0760, 72.8980),
            LatLng(19.0790, 72.9110),
            LatLng(19.0920, 72.9180),
          ],
          color: _selectedRouteOption == 1 ? const Color(0xFF5B4CE6) : Colors.grey.shade400,
          width: _selectedRouteOption == 1 ? 5 : 3,
        ),
      );
      return lines;
    }

    for (final r in _routes) {
      final id = (r['id'] ?? '').toString();
      final waypoints = r['waypoints'];
      if (id.isEmpty || waypoints is! List || waypoints.length < 2) continue;
      final points = <LatLng>[];
      for (final wp in waypoints) {
        if (wp is Map) {
          final lat = double.tryParse((wp['lat'] ?? wp['latitude'] ?? '').toString());
          final lng = double.tryParse((wp['lng'] ?? wp['longitude'] ?? '').toString());
          if (lat != null && lng != null) points.add(LatLng(lat, lng));
        }
      }
      if (points.length < 2) continue;
      final isSelected = _selectedRoute?['id']?.toString() == id;
      lines.add(
        Polyline(
          polylineId: PolylineId('route_$id'),
          points: points,
          color: isSelected ? const Color(0xFF5B4CE6) : Colors.indigo,
          width: isSelected ? 5 : 3,
        ),
      );
    }
    return lines;
  }

  void _focusZone(Map<String, dynamic> z) {
    setState(() {
      _selectedZone = z;
      _selectedRoute = null;
    });
    final lat = double.tryParse((z['centerLat'] ?? '').toString());
    final lng = double.tryParse((z['centerLng'] ?? '').toString());
    if (lat != null && lng != null) {
      _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(lat, lng), 14));
    }
  }

  @override
  void dispose() {
    _safeSub?.cancel();
    _mapCtrl?.dispose();
    _zoneSearchCtrl.dispose();
    _zoneNameCtrl.dispose();
    _routeFromCtrl.dispose();
    _routeToCtrl.dispose();
    _promoCtrl.dispose();
    super.dispose();
  }

  Widget _buildHeader({
    required String title,
    required String subtitle,
    VoidCallback? onBack,
    Widget? trailing,
  }) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onBack != null) ...[
              InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE6E8F0)),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, size: 18, color: Color(0xFF5B4CE6)),
                ),
              ),
              const SizedBox(width: 14),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF131129),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ],
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: switch (_viewMode) {
        _SafeViewMode.dashboard => _buildDashboardView(),
        _SafeViewMode.createZone => _buildCreateZoneView(),
        _SafeViewMode.zoneActivated => _buildZoneActivatedView(),
        _SafeViewMode.createRoute => _buildCreateRouteView(),
        _SafeViewMode.plans => _buildPlansView(),
        _SafeViewMode.checkout => _buildCheckoutView(),
        _SafeViewMode.paymentSuccess => _buildPaymentSuccessView(),
      },
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 8: Zones, Routes & Alert Logs
  // ---------------------------------------------------------------------------
  Widget _buildDashboardView() {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 820;

    final unreadCount = _alerts.where((a) => a['isRead'] != true && a['isRead'] != 1).length;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Zones, Routes & Alert Logs',
            subtitle: 'Manage created Safe Zones, Safe Routes & Alerts',
            onBack: () => _loadAll(),
            trailing: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => setState(() => _viewMode = _SafeViewMode.plans),
                  icon: const Icon(Icons.workspace_premium_outlined, size: 17),
                  label: const Text('Plans'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF5B4CE6),
                    side: const BorderSide(color: Color(0xFF5B4CE6)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => setState(() => _viewMode = _SafeViewMode.createRoute),
                  icon: const Icon(Icons.alt_route_rounded, size: 17),
                  label: const Text('Create Safe Route'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF131129),
                    side: const BorderSide(color: Color(0xFFE2E4EE)),
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () => setState(() {
                    _zoneStep = 2;
                    _viewMode = _SafeViewMode.createZone;
                  }),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Create Safe Zone'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B4CE6),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Tabs + Filters
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _pillTab('Zones (${_zones.length})', _activeTab == 0, () => setState(() => _activeTab = 0)),
              _pillTab('Routes (${_routes.length})', _activeTab == 1, () => setState(() => _activeTab = 1)),
              _pillTab('Alerts (${_alerts.length})', _activeTab == 2, () => setState(() => _activeTab = 2)),
              const SizedBox(width: 10),
              _pillTab('All', _ownerFilter == 0, () => setState(() => _ownerFilter = 0)),
              _pillTab('Created by Me', _ownerFilter == 1, () => setState(() => _ownerFilter = 1)),
              _pillTab('Assigned to Me', _ownerFilter == 2, () => setState(() => _ownerFilter = 2)),
            ],
          ),
          const SizedBox(height: 20),

          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
          else if (_activeTab == 2)
            _buildLatestAlertsCard(unreadCount)
          else if (isMobile) ...[
            _buildZoneRouteGrid(isMobile),
            const SizedBox(height: 18),
            _buildLatestAlertsCard(unreadCount),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: _buildZoneRouteGrid(isMobile)),
                const SizedBox(width: 20),
                Expanded(flex: 5, child: _buildLatestAlertsCard(unreadCount)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _pillTab(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5B4CE6) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : const Color(0xFF374151),
          ),
        ),
      ),
    );
  }

  Widget _buildZoneRouteGrid(bool isMobile) {
    final source = _activeTab == 1 ? _routes : _zones;
    final filtered = source.where((item) {
      final isCreator = item['isCreator'] == true || item['createdByMe'] == true;
      if (_ownerFilter == 1) return isCreator;
      if (_ownerFilter == 2) return !isCreator;
      return true;
    }).toList();

    if (filtered.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFECEEF5)),
        ),
        child: Column(
          children: [
            Icon(
              _activeTab == 1 ? Icons.alt_route_rounded : Icons.verified_user_outlined,
              size: 40,
              color: const Color(0xFF9CA3AF),
            ),
            const SizedBox(height: 10),
            Text(
              _activeTab == 1 ? 'No Safe Routes found' : 'No Safe Zones found',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Color(0xFF374151)),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = isMobile ? 1 : 2;
        const spacing = 14.0;
        final cardWidth = (constraints.maxWidth - spacing * (cols - 1)) / cols;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: filtered.map((item) {
            final id = (item['id'] ?? '').toString();
            final name = (item['name'] ?? (_activeTab == 1 ? 'Safe Route' : 'Safe Zone')).toString();
            final isCreator = item['isCreator'] == true || item['createdByMe'] == true;
            final consent = (item['consentStatus'] ?? 'accepted').toString().toUpperCase();
            final radius = (item['radiusMeters'] ?? item['deviationMeters'] ?? '500').toString();
            final assignedBy = (item['creatorName'] ?? item['assignedBy'] ?? 'tester').toString();

            return Container(
              width: cardWidth,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFECEEF5)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF131129).withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FE),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _activeTab == 1 ? Icons.alt_route_rounded : Icons.verified_user_outlined,
                          color: const Color(0xFF5B4CE6),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isCreator ? const Color(0xFFEDE9FE) : const Color(0xFFDCFCE7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                isCreator ? 'CREATED BY YOU' : 'ASSIGNED BY $assignedBy',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: isCreator ? const Color(0xFF5B4CE6) : const Color(0xFF15803D),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF131129),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'GROUP · ${radius}m · Active · $consent',
                              style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
                            ),
                          ],
                        ),
                      ),
                      if (isCreator)
                        Switch(
                          value: item['isActive'] != false,
                          activeThumbColor: Colors.white,
                          activeTrackColor: const Color(0xFF5B4CE6),
                          onChanged: (_) => _focusZone(item),
                        ),
                    ],
                  ),
                  if (consent == 'PENDING') ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: () => _respondConsent(_activeTab == 1 ? 'route' : 'zone', id, 'accepted'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B4CE6),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Accept', style: TextStyle(fontSize: 12)),
                      ),
                    ),
                  ] else if (isCreator) ...[
                    const SizedBox(height: 10),
                    Divider(height: 14, color: Colors.grey.shade100),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          onTap: () => _focusZone(item),
                          child: const Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 15, color: Color(0xFF5B4CE6)),
                              SizedBox(width: 4),
                              Text('Edit', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5B4CE6))),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => _deleteItem(_activeTab == 1 ? 'route' : 'zone', id),
                          child: const Row(
                            children: [
                              Icon(Icons.delete_outline_rounded, size: 15, color: Color(0xFF991B1B)),
                              SizedBox(width: 4),
                              Text('Delete', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF991B1B))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildLatestAlertsCard(int unreadCount) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF131129).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Latest Alerts',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount UNREAD',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFB91C1C)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text('No recent alerts', style: TextStyle(color: Color(0xFF6B7280)))),
            )
          else
            ...List.generate(_alerts.take(5).length, (i) {
              final a = _alerts[i];
              final id = (a['id'] ?? '').toString();
              final isRead = a['isRead'] == true || a['isRead'] == 1;
              final title = (a['title'] ?? a['alertType'] ?? 'Safe Zone Alert').toString();
              final msg = (a['message'] ?? '').toString();
              final lat = a['lat'] ?? a['latitude'] ?? '19.0933';
              final lng = a['lng'] ?? a['longitude'] ?? '72.9163';

              return Column(
                children: [
                  if (i > 0) Divider(height: 22, color: Colors.grey.shade100),
                  InkWell(
                    onTap: () {
                      if (!isRead && id.isNotEmpty) _markAlertRead(id);
                    },
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.verified_user_outlined, size: 17, color: Color(0xFFB91C1C)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      title,
                                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
                                    ),
                                  ),
                                  if (!isRead)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'UNREAD',
                                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFFB91C1C)),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(msg, style: const TextStyle(fontSize: 12, color: Color(0xFF4B5563))),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF3F4F6),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$lat, $lng',
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF4B5563)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOTS 12 & 11: Create Safe Zone (4-Step Setup)
  // ---------------------------------------------------------------------------
  Widget _buildStepperBar(List<String> steps, int currentIdx) {
    return Row(
      children: List.generate(steps.length, (i) {
        final stepNum = i + 1;
        final isDone = stepNum < currentIdx;
        final isActive = stepNum == currentIdx;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < steps.length - 1 ? 10 : 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isActive ? const Color(0xFFF3F0FF) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isActive ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: (isDone || isActive) ? const Color(0xFF5B4CE6) : const Color(0xFFF3F4F6),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: isDone
                      ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                      : Text(
                          '$stepNum',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isActive ? Colors.white : const Color(0xFF6B7280),
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    steps[i],
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive ? const Color(0xFF5B4CE6) : const Color(0xFF4B5563),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildCreateZoneView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Create Safe Zone',
            subtitle: 'Area protection · 4-step setup',
            onBack: () => setState(() => _viewMode = _SafeViewMode.dashboard),
          ),
          const SizedBox(height: 18),
          _buildStepperBar(const ['Target', 'Zone', 'Schedule', 'Review'], _zoneStep),
          const SizedBox(height: 20),
          if (_zoneStep == 2) _buildZoneStep2(isMobile) else _buildZoneStep3(isMobile),
        ],
      ),
    );
  }

  Widget _buildZoneStep2(bool isMobile) {
    final members = _members.isNotEmpty
        ? _members.take(8).map((m) {
            final name = (m['groupName'] ?? m['name'] ?? m['otherUserName'] ?? 'Member').toString();
            final sub = (m['phone'] ?? m['otherUserPhone'] ?? m['chatType'] ?? 'Active').toString();
            return (name, sub);
          }).toList()
        : const [
            ('46Solution', '+91 9076464513 · Private Mode'),
            ('abcdef', '+91 1111111116'),
            ('banner2', '+91 1111111104'),
            ('banner3', '+91 1111111105'),
            ('banner4', '+91 1111111106'),
            ('gaus', '+91 9833887750'),
            ('new', '+91 1111111115'),
          ];

    final targetCard = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('STEP 1 · TARGET', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _zoneIsGroup = false),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: !_zoneIsGroup ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Text('Single User', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _zoneIsGroup = true),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: _zoneIsGroup ? Colors.white : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      alignment: Alignment.center,
                      child: const Text('Group', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text('SELECT MEMBER', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
          const SizedBox(height: 8),
          ...List.generate(members.length, (i) {
            final m = members[i];
            final selected = _selectedMemberIdx == i;
            return InkWell(
              onTap: () => setState(() => _selectedMemberIdx = i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: const Color(0xFFEDE9FE),
                      child: Text(m.$1[0].toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.$1, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          Text(m.$2, style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                        ],
                      ),
                    ),
                    Icon(
                      selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                      color: selected ? const Color(0xFF5B4CE6) : const Color(0xFF9CA3AF),
                      size: 20,
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );

    final mapCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('STEP 2 · SET ZONE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
              Wrap(
                spacing: 8,
                children: ['Circle', 'Polygon', 'Current location'].map((s) {
                  final active = _zoneShape == s;
                  return InkWell(
                    onTap: () => setState(() => _zoneShape = s),
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF5B4CE6) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0)),
                      ),
                      child: Text(
                        s,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : const Color(0xFF374151)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _zoneSearchCtrl,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              isDense: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE6E8F0))),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE6E8F0))),
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 300,
              width: double.infinity,
              child: GoogleMap(
                initialCameraPosition: _defaultCamera,
                circles: _buildCircles(),
                onTap: (pos) => setState(() => _pickedCenter = pos),
                onMapCreated: (c) => _mapCtrl = c,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Zone Radius · drag pin to move', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              Text('${_zoneRadius.round()} m', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
            ],
          ),
          Slider(
            value: _zoneRadius,
            min: 50,
            max: 5000,
            activeColor: const Color(0xFF5B4CE6),
            onChanged: (v) => setState(() => _zoneRadius = v),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('50 m', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('100 m', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('250 m', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('500 m', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('1 km', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('2 km', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
                Text('5 km', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280))),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => setState(() => _viewMode = _SafeViewMode.dashboard),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF131129),
                  side: const BorderSide(color: Color(0xFF5B4CE6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('Back'),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () => setState(() => _zoneStep = 3),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B4CE6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text('Continue'),
              ),
            ],
          ),
        ],
      ),
    );

    if (isMobile) {
      return Column(children: [targetCard, const SizedBox(height: 16), mapCard]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 3, child: targetCard),
        const SizedBox(width: 18),
        Expanded(flex: 7, child: mapCard),
      ],
    );
  }

  Widget _buildZoneStep3(bool isMobile) {
    const dayLabels = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    const timers = ['5 min', '10 min', '15 min', '30 min', '1 hr', '24 hr'];

    final leftCol = Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.access_time_rounded, size: 18, color: Color(0xFF5B4CE6)),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Active Time Schedule', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                        Text('Active during selected hours', style: TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
                      ],
                    ),
                  ),
                  Switch(
                    value: _scheduleEnabled,
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF5B4CE6),
                    onChanged: (v) => setState(() => _scheduleEnabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Start', style: TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
                            if (picked != null && mounted) {
                              setState(() => _scheduleStart = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE6E8F0)),
                            ),
                            child: Text(_scheduleStart, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('End', style: TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
                        const SizedBox(height: 4),
                        InkWell(
                          onTap: () async {
                            final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 18, minute: 0));
                            if (picked != null && mounted) {
                              setState(() => _scheduleEnd = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}');
                            }
                          },
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFE6E8F0)),
                            ),
                            child: Text(_scheduleEnd, style: const TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(7, (i) {
                  final active = _scheduleDays[i];
                  return InkWell(
                    onTap: () => setState(() => _scheduleDays[i] = !active),
                    borderRadius: BorderRadius.circular(16),
                    child: CircleAvatar(
                      radius: 16,
                      backgroundColor: active ? const Color(0xFF5B4CE6) : const Color(0xFFF3F4F6),
                      child: Text(
                        dayLabels[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : const Color(0xFF374151),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.notifications_none_rounded, size: 18, color: Color(0xFF5B4CE6)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Notification Timer', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                    Text('Repeat every $_notifyTimer', style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: timers.map((t) {
                        final active = _notifyTimer == t;
                        return InkWell(
                          onTap: () => setState(() => _notifyTimer = t),
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: active ? const Color(0xFF5B4CE6) : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0)),
                            ),
                            child: Text(t, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : const Color(0xFF374151))),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Zone Name (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              TextField(
                controller: _zoneNameCtrl,
                decoration: InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Color(0xFFE6E8F0))),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final rightCol = Column(
      children: [
        _buildLivePreviewSummaryCard(
          rows: [
            ('Target', _zoneIsGroup ? 'Group' : 'Single: 46Solution'),
            ('Location', _zoneSearchCtrl.text),
            ('Boundary', '$_zoneShape (${_zoneRadius.round()} m)'),
            ('Schedule', _scheduleEnabled ? '09:00 – 18:00 · Mon–Fri' : 'Always active'),
            ('Notification Timer', _notifyTimer),
            ('Alert Trigger', 'Notifies Admin when member exits zone'),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 145,
            width: double.infinity,
            child: GoogleMap(
              initialCameraPosition: _defaultCamera,
              circles: _buildCircles(),
              liteModeEnabled: false,
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _zoneStep = 2),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF131129),
                  side: const BorderSide(color: Color(0xFF5B4CE6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _submittingZone ? null : _submitCreateZone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B4CE6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(_submittingZone ? 'Creating...' : 'Create Safe Zone'),
              ),
            ),
          ],
        ),
      ],
    );

    if (isMobile) {
      return Column(children: [leftCol, const SizedBox(height: 16), rightCol]);
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 6, child: leftCol),
        const SizedBox(width: 18),
        Expanded(flex: 5, child: rightCol),
      ],
    );
  }

  Widget _buildLivePreviewSummaryCard({required List<(String, String)> rows}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1754),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LIVE PREVIEW SUMMARY',
            style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.6),
          ),
          const SizedBox(height: 12),
          ...rows.map((r) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 120,
                      child: Text(r.$1, style: const TextStyle(color: Colors.white60, fontSize: 12)),
                    ),
                    Expanded(
                      child: Text(
                        r.$2,
                        style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 10: Safe Zone Activated
  // ---------------------------------------------------------------------------
  Widget _buildZoneActivatedView() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Create Safe Zone',
            subtitle: 'All set',
            onBack: () => setState(() => _viewMode = _SafeViewMode.dashboard),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  GoogleMap(
                    initialCameraPosition: _defaultCamera,
                    circles: _buildCircles(),
                  ),
                  Container(
                    width: 380,
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.14),
                          blurRadius: 28,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const CircleAvatar(
                            radius: 22,
                            backgroundColor: Color(0xFF10B981),
                            child: Icon(Icons.check_rounded, color: Colors.white, size: 24),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Safe Zone Activated',
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '46Solution · $_zoneShape (${_zoneRadius.round()} m) · ${_zoneNameCtrl.text}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => setState(() => _viewMode = _SafeViewMode.dashboard),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5B4CE6),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 9: Create Safe Route (Corridor)
  // ---------------------------------------------------------------------------
  Widget _buildCreateRouteView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Create Safe Route',
            subtitle: 'Route protection · 4-step guided setup',
            onBack: () => setState(() => _viewMode = _SafeViewMode.dashboard),
          ),
          const SizedBox(height: 18),
          _buildStepperBar(const ['Target', 'Route', 'Corridor', 'Action'], 3),
          const SizedBox(height: 20),
          if (isMobile) ...[
            _buildRouteLeftCard(),
            const SizedBox(height: 16),
            _buildRouteRightCol(),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: _buildRouteLeftCard()),
                const SizedBox(width: 18),
                Expanded(flex: 4, child: _buildRouteRightCol()),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildRouteLeftCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    TextField(
                      controller: _routeFromCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.circle, size: 10, color: Color(0xFFEF4444)),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _routeToCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.circle, size: 10, color: Color(0xFF10B981)),
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Row(
                children: [
                  _modeBtn(Icons.directions_car_rounded, 0),
                  const SizedBox(width: 6),
                  _modeBtn(Icons.directions_walk_rounded, 1),
                  const SizedBox(width: 6),
                  _modeBtn(Icons.alt_route_rounded, 2),
                ],
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              height: 290,
              width: double.infinity,
              child: GoogleMap(
                initialCameraPosition: _defaultCamera,
                polylines: _buildPolylines(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _routeOptionCard(0, 'Route A', '1.8 km · 3 min', badge: 'BEST'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _routeOptionCard(1, 'Route B', '4.4 km · 8 min'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(IconData icon, int idx) {
    final active = _routeModeIdx == idx;
    return InkWell(
      onTap: () => setState(() => _routeModeIdx = idx),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: active ? const Color(0xFF5B4CE6) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: active ? Colors.white : const Color(0xFF4B5563)),
      ),
    );
  }

  Widget _routeOptionCard(int idx, String title, String sub, {String? badge}) {
    final active = _selectedRouteOption == idx;
    return InkWell(
      onTap: () => setState(() => _selectedRouteOption = idx),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0), width: active ? 1.5 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: active ? const Color(0xFF5B4CE6) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.alt_route_rounded, size: 17, color: active ? Colors.white : const Color(0xFF6B7280)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  Text(sub, style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
                ],
              ),
            ),
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFFDCFCE7), borderRadius: BorderRadius.circular(8)),
                child: Text(badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteRightCol() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Allowed Deviation', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  Text('${_allowedDeviation.round()} m', style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
                ],
              ),
              Slider(
                value: _allowedDeviation,
                min: 100,
                max: 2000,
                activeColor: const Color(0xFF5B4CE6),
                onChanged: (v) => setState(() => _allowedDeviation = v),
              ),
              Text(
                'An alert is sent if a member moves more than ${_allowedDeviation.round()} m off the selected route.',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildLivePreviewSummaryCard(
          rows: [
            ('Target', 'Single: 46Solution'),
            ('Route', '${_routeFromCtrl.text} → ${_routeToCtrl.text} (${_selectedRouteOption == 0 ? 'Route A' : 'Route B'})'),
            ('Mode', _routeModeIdx == 0 ? 'Driving · 1.8 km · 3 min' : 'Walking'),
            ('Allowed Deviation', '${_allowedDeviation.round()} m'),
            ('Notification Timer', '5 min'),
            ('Alert Trigger', 'Notifies Admin when member deviates from route'),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _viewMode = _SafeViewMode.dashboard),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF131129),
                  side: const BorderSide(color: Color(0xFF5B4CE6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: const Text('Back'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _submittingRoute ? null : _submitCreateRoute,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B4CE6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(_submittingRoute ? 'Creating...' : 'Create Safe Route'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 15: Plans
  // ---------------------------------------------------------------------------
  Widget _buildPlansView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final durations = [('Monthly', '₹49'), ('Quarterly', '₹149'), ('Yearly', '₹599')];

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          children: [
            _pillTab('Safe Zone', !_planIsRoute, () => setState(() => _planIsRoute = false)),
            _pillTab('Safe Route', _planIsRoute, () => setState(() => _planIsRoute = true)),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF9E7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: const Row(
            children: [
              Icon(Icons.access_time_rounded, size: 17, color: Color(0xFF92400E)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '7-Day Free Trial Used — Choose a plan below',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF78350F)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('CHOOSE A PLAN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _planTypeCard(
                selected: !_planIsGroup,
                title: 'Single',
                subtitle: 'Just for 1 person',
                price: '₹249',
                unit: '/quarterly',
                bullets: const ['3 Monitored User', 'Circle & Polygon Zones'],
                onTap: () => setState(() => _planIsGroup = false),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _planTypeCard(
                selected: _planIsGroup,
                title: 'Group',
                subtitle: 'Family, staff, team · 10–50',
                price: '₹149',
                unit: '/member/quarterly',
                bullets: const ['Group-Wide Safe Zones', 'Circle & Polygon Zones', 'Time Schedules'],
                badge: 'Best for teams',
                onTap: () => setState(() => _planIsGroup = true),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Text('PICK DURATION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
        const SizedBox(height: 10),
        Row(
          children: List.generate(durations.length, (i) {
            final active = _planDurationIdx == i;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < 2 ? 12 : 0),
                child: InkWell(
                  onTap: () => setState(() => _planDurationIdx = i),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: active
                          ? const LinearGradient(colors: [Color(0xFF5B4CE6), Color(0xFF6D5DF6)])
                          : null,
                      color: active ? null : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(durations[i].$1, style: TextStyle(fontSize: 12.5, color: active ? Colors.white70 : const Color(0xFF6B7280))),
                        const SizedBox(height: 4),
                        Text(durations[i].$2, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: active ? Colors.white : const Color(0xFF131129))),
                        const SizedBox(height: 2),
                        Text('per member', style: TextStyle(fontSize: 11, color: active ? Colors.white70 : const Color(0xFF15803D))),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );

    final summaryCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('YOUR SELECTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
          const SizedBox(height: 6),
          Text(
            '${_planIsRoute ? 'Safe Route' : 'Safe Zone'} – ${_planIsGroup ? 'Group' : 'Single'}',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          _kvRow('Plan', _planIsGroup ? 'Group' : 'Single'),
          _kvRow('Duration', durations[_planDurationIdx].$1),
          _kvRow('Price', '${durations[_planDurationIdx].$2} per member'),
          _kvRow('Members', _planIsGroup ? '$_checkoutSeats' : '1'),
          const Divider(height: 24),
          _kvRow('Starts at', '₹5,990 + GST', bold: true),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _viewMode = _SafeViewMode.checkout),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B4CE6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: const Text('Continue', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Plans',
            subtitle: 'Safe Zone – alert when someone leaves a zone',
            onBack: () => setState(() => _viewMode = _SafeViewMode.dashboard),
          ),
          const SizedBox(height: 18),
          if (isMobile) ...[
            leftCol,
            const SizedBox(height: 16),
            summaryCard,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: leftCol),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: summaryCard),
              ],
            ),
        ],
      ),
    );
  }

  Widget _planTypeCard({
    required bool selected,
    required String title,
    required String subtitle,
    required String price,
    required String unit,
    required List<String> bullets,
    String? badge,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? const Color(0xFF5B4CE6) : const Color(0xFFE6E8F0), width: selected ? 1.6 : 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(subtitle, style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
                    ],
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(color: const Color(0xFF9A3412), borderRadius: BorderRadius.circular(12)),
                    child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(price, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF5B4CE6))),
                const SizedBox(width: 4),
                Text(unit, style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
              ],
            ),
            const SizedBox(height: 10),
            ...bullets.map((b) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      const Icon(Icons.check_rounded, size: 15, color: Color(0xFF15803D)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(b, style: const TextStyle(fontSize: 12, color: Color(0xFF374151)))),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 14: Checkout
  // ---------------------------------------------------------------------------
  Widget _buildCheckoutView() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final subtotal = _checkoutSeats * 599.0;
    final discount = _promoApplied ? subtotal * 0.10 : 0.0;
    final gst = (subtotal - discount) * 0.18;
    final total = subtotal - discount + gst;

    final leftCol = Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Members', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: List.generate(5, (i) {
                        const colors = [Color(0xFFEF4444), Color(0xFFF59E0B), Color(0xFF10B981), Color(0xFF3B82F6), Color(0xFF7C3AED)];
                        return CircleAvatar(
                          radius: 13,
                          backgroundColor: colors[i],
                          child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: const Color(0xFFF3F0FF), borderRadius: BorderRadius.circular(10)),
                      child: const Text('Pick members from chats', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5B4CE6))),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  IconButton(
                    onPressed: _checkoutSeats > 1 ? () => setState(() => _checkoutSeats--) : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                  ),
                  Text('$_checkoutSeats', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  IconButton(
                    onPressed: () => setState(() => _checkoutSeats++),
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Promo code', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _promoCtrl,
                      decoration: InputDecoration(
                        hintText: 'Have a promo code? Enter here',
                        isDense: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () => setState(() => _promoApplied = _promoCtrl.text.trim().isNotEmpty),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5B4CE6),
                      side: const BorderSide(color: Color(0xFF5B4CE6)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    ),
                    child: const Text('Apply'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );

    final rightCol = Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF5B4CE6), Color(0xFF6D5DF6)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total payable', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 4),
              Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('GST included · $_checkoutSeats seats · Yearly', style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            children: [
              _kvRow('Subtotal ($_checkoutSeats seats)', '₹${subtotal.toStringAsFixed(2)}'),
              _kvRow('GST (18%)', '₹${gst.toStringAsFixed(2)}'),
              const Divider(height: 20),
              _kvRow('Total', '₹${total.toStringAsFixed(2)}', bold: true),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => setState(() => _viewMode = _SafeViewMode.paymentSuccess),
            icon: const Icon(Icons.lock_outline_rounded, size: 17),
            label: Text('Pay ₹${total.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B4CE6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Text('UPI, Cards & Netbanking · Secured by Razorpay', style: TextStyle(fontSize: 11, color: Color(0xFF6B7280))),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Checkout',
            subtitle: 'Safe Zone – Group · Yearly plan',
            onBack: () => setState(() => _viewMode = _SafeViewMode.plans),
          ),
          const SizedBox(height: 18),
          _buildStepperBar(const ['Seats', 'Review & Pay'], 2),
          const SizedBox(height: 18),
          if (isMobile) ...[
            leftCol,
            const SizedBox(height: 16),
            rightCol,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: leftCol),
                const SizedBox(width: 20),
                Expanded(flex: 4, child: rightCol),
              ],
            ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 13: Payment Successful
  // ---------------------------------------------------------------------------
  Widget _buildPaymentSuccessView() {
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Payment',
            subtitle: 'Checkout complete',
          ),
          const SizedBox(height: 24),
          Center(
            child: Container(
              width: 480,
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFECEEF5)),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF131129).withValues(alpha: 0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(color: Color(0xFFEDE9FE), shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: const CircleAvatar(
                      radius: 24,
                      backgroundColor: Color(0xFF5B4CE6),
                      child: Icon(Icons.check_rounded, color: Colors.white, size: 26),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Purchase Successful!', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  const Text('Your payment is complete. Your receipt is below.', style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFECEEF5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Payment Receipt', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(8)),
                              child: const Text('RAZORPAY VERIFIED', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _kvRow('Amount Paid', '₹7,068.20', bold: true),
                        _kvRow('Payment ID', 'pay_UCbXdET7xXt9FO'),
                        _kvRow('Payment Mode', 'Razorpay Payment'),
                        _kvRow('Status', 'Successful'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            const ClipboardData(text: 'FG-Tracker Payment Receipt • ID: pay_UCbXdET7xXt9FO • Amount: ₹7,068.20 • Status: Successful'),
                          );
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Receipt copied to clipboard')),
                            );
                          }
                        },
                        icon: const Icon(Icons.share_outlined, size: 16),
                        label: const Text('Share Receipt'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF131129),
                          side: const BorderSide(color: Color(0xFF5B4CE6)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton(
                        onPressed: () => setState(() => _viewMode = _SafeViewMode.dashboard),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF5B4CE6),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        ),
                        child: const Text('Go to Safety'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kvRow(String k, String v, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(k, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 14 : 12.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: const Color(0xFF131129),
            ),
          ),
        ],
      ),
    );
  }
}
