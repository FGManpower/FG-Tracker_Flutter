import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';

class WebSafeZoneWorkspace extends StatefulWidget {
  const WebSafeZoneWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebSafeZoneWorkspace> createState() => _WebSafeZoneWorkspaceState();
}

class _WebSafeZoneWorkspaceState extends State<WebSafeZoneWorkspace>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  bool _loading = true;
  List<Map<String, dynamic>> _zones = [];
  List<Map<String, dynamic>> _routes = [];
  List<Map<String, dynamic>> _subscriptions = [];
  List<Map<String, dynamic>> _alerts = [];

  GoogleMapController? _mapCtrl;
  Map<String, dynamic>? _selectedZone;
  Map<String, dynamic>? _selectedRoute;
  LatLng? _pickedCenter;
  StreamSubscription<Map<String, dynamic>>? _safeSub;

  static const CameraPosition _defaultCamera = CameraPosition(
    target: LatLng(20.5937, 78.9629),
    zoom: 5,
  );

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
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
      ]);

      if (mounted) {
        setState(() {
          _zones = _extractList(results[0].data, ['safeZones', 'zones', 'data']);
          _routes = _extractList(results[1].data, ['safeRoutes', 'routes', 'data']);
          _subscriptions = _extractList(results[2].data, ['subscriptions', 'data']);
          _alerts = _extractList(results[3].data, ['alerts', 'data']);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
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

  Future<void> _openCreateZoneDialog() async {
    final nameCtrl = TextEditingController();
    final radiusCtrl = TextEditingController(text: '250');
    final hasCombo = _subscriptions.any((s) => s['featureType'] == 'combo');
    bool useCombo = hasCombo;
    final center = _pickedCenter ?? const LatLng(20.5937, 78.9629);

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Create Safe Zone'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Center: ${center.latitude.toStringAsFixed(5)}, ${center.longitude.toStringAsFixed(5)}\n(Tip: click map first to set center)',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Zone Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: radiusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Radius (meters, 50-50000)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (hasCombo) ...[
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Use Combo Plan', style: TextStyle(fontSize: 13)),
                    value: useCombo,
                    onChanged: (v) => setDlgState(() => useCombo = v ?? false),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final name = nameCtrl.text.trim();
                final radius = int.tryParse(radiusCtrl.text.trim()) ?? 250;
                if (name.isEmpty) return;
                await _dio().post('safe-zones', data: {
                  'name': name,
                  'zoneType': 'circle',
                  'centerLat': center.latitude,
                  'centerLng': center.longitude,
                  'radiusMeters': radius,
                  'isCombo': useCombo,
                });
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    if (created == true) {
      await _loadAll();
    }
  }

  Set<Circle> _buildCircles() {
    final circles = <Circle>{};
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
          fillColor: (isSelected ? const Color(0xFF7B61FF) : Colors.teal).withValues(alpha: 0.18),
          strokeColor: isSelected ? const Color(0xFF7B61FF) : Colors.teal,
          strokeWidth: isSelected ? 3 : 2,
        ),
      );
    }
    return circles;
  }

  Set<Polyline> _buildPolylines() {
    final lines = <Polyline>{};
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
          color: isSelected ? const Color(0xFF7B61FF) : Colors.indigo,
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

  void _focusRoute(Map<String, dynamic> r) {
    setState(() {
      _selectedRoute = r;
      _selectedZone = null;
    });
    final waypoints = r['waypoints'];
    if (waypoints is List && waypoints.isNotEmpty && waypoints.first is Map) {
      final first = waypoints.first as Map;
      final lat = double.tryParse((first['lat'] ?? first['latitude'] ?? '').toString());
      final lng = double.tryParse((first['lng'] ?? first['longitude'] ?? '').toString());
      if (lat != null && lng != null) {
        _mapCtrl?.animateCamera(CameraUpdate.newLatLngZoom(LatLng(lat, lng), 13));
      }
    }
  }

  @override
  void dispose() {
    _safeSub?.cancel();
    _tabCtrl.dispose();
    _mapCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 380,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Safe Zone & Safe Route',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Create Safe Zone',
                      icon: const Icon(Icons.add_location_alt_rounded, color: Color(0xFF7B61FF)),
                      onPressed: _openCreateZoneDialog,
                    ),
                    IconButton(
                      tooltip: 'Refresh',
                      icon: const Icon(Icons.refresh_rounded),
                      onPressed: () => _loadAll(),
                    ),
                  ],
                ),
              ),
              TabBar(
                controller: _tabCtrl,
                labelColor: const Color(0xFF7B61FF),
                unselectedLabelColor: Colors.black54,
                labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                tabs: const [
                  Tab(text: 'Zones'),
                  Tab(text: 'Routes'),
                  Tab(text: 'Plans'),
                  Tab(text: 'Alerts'),
                ],
              ),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _buildZonesList(),
                          _buildRoutesList(),
                          _buildSubscriptionsList(),
                          _buildAlertsList(),
                        ],
                      ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GoogleMap(
            initialCameraPosition: _defaultCamera,
            circles: _buildCircles(),
            polylines: _buildPolylines(),
            onTap: (pos) => setState(() => _pickedCenter = pos),
            onMapCreated: (c) => _mapCtrl = c,
          ),
        ),
      ],
    );
  }

  Widget _buildZonesList() {
    if (_zones.isEmpty) {
      return const Center(child: Text('No Safe Zones configured'));
    }
    return ListView.separated(
      itemCount: _zones.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final z = _zones[i];
        final id = (z['id'] ?? '').toString();
        final name = (z['name'] ?? 'Safe Zone').toString();
        final consent = (z['consentStatus'] ?? '').toString();
        final isCombo = z['isCombo'] == true;
        return ListTile(
          onTap: () => _focusZone(z),
          title: Row(
            children: [
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
              if (isCombo)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEFD),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Combo', style: TextStyle(fontSize: 10, color: Color(0xFF7B61FF))),
                ),
            ],
          ),
          subtitle: Text('Radius: ${z['radiusMeters'] ?? '-'}m • ${consent.isNotEmpty ? consent : 'active'}'),
          trailing: consent == 'pending'
              ? TextButton(
                  onPressed: () => _respondConsent('zone', id, 'accepted'),
                  child: const Text('Accept'),
                )
              : null,
        );
      },
    );
  }

  Widget _buildRoutesList() {
    if (_routes.isEmpty) {
      return const Center(child: Text('No Safe Routes configured'));
    }
    return ListView.separated(
      itemCount: _routes.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final r = _routes[i];
        final id = (r['id'] ?? '').toString();
        final name = (r['name'] ?? 'Safe Route').toString();
        final consent = (r['consentStatus'] ?? '').toString();
        final isCombo = r['isCombo'] == true;
        return ListTile(
          onTap: () => _focusRoute(r),
          title: Row(
            children: [
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
              if (isCombo)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3EEFD),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text('Combo', style: TextStyle(fontSize: 10, color: Color(0xFF7B61FF))),
                ),
            ],
          ),
          subtitle: Text('Mode: ${r['routeMode'] ?? 'driving'} • ${r['status'] ?? 'active'}'),
          trailing: consent == 'pending'
              ? TextButton(
                  onPressed: () => _respondConsent('route', id, 'accepted'),
                  child: const Text('Accept'),
                )
              : null,
        );
      },
    );
  }

  Widget _buildSubscriptionsList() {
    if (_subscriptions.isEmpty) {
      return const Center(child: Text('No active Safe Zone / Route / Combo plans'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(12),
      itemCount: _subscriptions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final s = _subscriptions[i];
        final featureType = (s['featureType'] ?? '').toString();
        final isCombo = featureType == 'combo';
        final label = isCombo
            ? 'Combo Plan (Zone + Route)'
            : (featureType == 'safe_route' ? 'Safe Route' : 'Safe Zone');
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: const Color(0xFFF3EEFD),
              child: Icon(
                isCombo ? Icons.layers_rounded : Icons.shield_rounded,
                color: const Color(0xFF7B61FF),
              ),
            ),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              'Plan: ${s['planType'] ?? 'single'} • Seats: ${s['purchasedSeats'] ?? 1}'
              '${isCombo ? ' • Zones: ${s['maxZones'] ?? '-'} / Routes: ${s['maxRoutes'] ?? '-'}' : ''}',
            ),
          ),
        );
      },
    );
  }

  Widget _buildAlertsList() {
    if (_alerts.isEmpty) {
      return const Center(child: Text('No Safe alerts'));
    }
    return ListView.separated(
      itemCount: _alerts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final a = _alerts[i];
        final id = (a['id'] ?? '').toString();
        final isRead = a['isRead'] == true || a['isRead'] == 1;
        return ListTile(
          leading: Icon(
            Icons.warning_amber_rounded,
            color: isRead ? Colors.grey : Colors.red,
          ),
          title: Text((a['title'] ?? a['alertType'] ?? 'Safe Alert').toString()),
          subtitle: Text((a['message'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
          trailing: !isRead && id.isNotEmpty
              ? TextButton(
                  onPressed: () => _markAlertRead(id),
                  child: const Text('Read'),
                )
              : null,
        );
      },
    );
  }
}
