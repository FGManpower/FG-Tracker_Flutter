import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';
import 'package:fgtracker/app/config/web_l10n.dart';

class WebTrackWorkspace extends StatefulWidget {
  const WebTrackWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebTrackWorkspace> createState() => _WebTrackWorkspaceState();
}

class _WebTrackWorkspaceState extends State<WebTrackWorkspace> {
  bool _loading = true;
  bool _locationSharing = true;
  List<Map<String, dynamic>> _members = [];
  GoogleMapController? _mapCtrl;
  StreamSubscription<Map<String, dynamic>>? _locSub;

  static const CameraPosition _defaultCamera = CameraPosition(
    target: LatLng(20.5937, 78.9629),
    zoom: 5,
  );

  @override
  void initState() {
    super.initState();
    _loadLocations();
    _locSub = WebSocketSyncService.instance.onLocationUpdate.listen(_handleLiveUpdate);
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadLocations() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dio().get('getGrouplocationsData'),
        _dio().get('getContactsLocations'),
      ]);

      final mapById = <String, Map<String, dynamic>>{};
      for (final res in results) {
        final raw = res.data;
        final list = raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is List ? raw : <dynamic>[]);
        for (final item in list) {
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            final uid = (m['userId'] ?? m['UserId'] ?? m['id'] ?? '').toString();
            if (uid.isNotEmpty) {
              mapById[uid] = m;
            }
          }
        }
      }

      if (mounted) {
        setState(() {
          _members = mapById.values.toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _handleLiveUpdate(Map<String, dynamic> event) {
    final uid = (event['userId'] ?? event['UserId'] ?? '').toString();
    if (uid.isEmpty || !mounted) return;

    setState(() {
      final idx = _members.indexWhere(
        (m) => (m['userId'] ?? m['UserId'] ?? '').toString() == uid,
      );
      if (idx >= 0) {
        _members[idx] = {..._members[idx], ...event};
      } else {
        _members.add(event);
      }
    });
  }

  Future<void> _toggleGhostMode(bool enabled) async {
    setState(() => _locationSharing = enabled);
    try {
      await _dio().post('location-sharing/update', data: {
        'locationSharing': enabled,
      });
    } catch (_) {}
  }

  void _focusMember(Map<String, dynamic> m) {
    final lat = double.tryParse((m['latitude'] ?? m['lat'] ?? '').toString());
    final lng = double.tryParse((m['longitude'] ?? m['lng'] ?? '').toString());
    if (lat != null && lng != null) {
      _mapCtrl?.animateCamera(
        CameraUpdate.newLatLngZoom(LatLng(lat, lng), 15),
      );
    }
  }

  Set<Marker> _buildMarkers() {
    final markers = <Marker>{};
    for (final m in _members) {
      final uid = (m['userId'] ?? m['UserId'] ?? '').toString();
      final lat = double.tryParse((m['latitude'] ?? m['lat'] ?? '').toString());
      final lng = double.tryParse((m['longitude'] ?? m['lng'] ?? '').toString());
      if (uid.isEmpty || lat == null || lng == null) continue;

      final name = (m['Name'] ?? m['name'] ?? 'User $uid').toString();
      final area = (m['area'] ?? m['city'] ?? '').toString();
      markers.add(
        Marker(
          markerId: MarkerId('member_$uid'),
          position: LatLng(lat, lng),
          infoWindow: InfoWindow(title: name, snippet: area),
        ),
      );
    }
    return markers;
  }

  @override
  void dispose() {
    _locSub?.cancel();
    _mapCtrl = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 340,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(right: BorderSide(color: Color(0xFFE5E7EB))),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            WebL10n.tr(context, 'live_map'),
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Refresh locations',
                          icon: const Icon(Icons.refresh_rounded),
                          onPressed: _loadLocations,
                        ),
                      ],
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(WebL10n.tr(context, 'private_mode'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        _locationSharing
                            ? WebL10n.tr(context, 'private_off_sub')
                            : WebL10n.tr(context, 'private_on_sub'),
                        style: const TextStyle(fontSize: 11),
                      ),
                      value: _locationSharing,
                      onChanged: _toggleGhostMode,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _members.isEmpty
                        ? const Center(child: Text('No live locations available'))
                        : ListView.separated(
                            itemCount: _members.length,
                            separatorBuilder: (_, __) => const Divider(height: 1),
                            itemBuilder: (_, i) {
                              final m = _members[i];
                              final name = (m['Name'] ?? m['name'] ?? 'Member').toString();
                              final area = (m['area'] ?? m['city'] ?? 'Location hidden').toString();
                              final isOnline = m['isOnline'] == true || m['isOnline'] == 1;
                              return ListTile(
                                onTap: () => _focusMember(m),
                                leading: CircleAvatar(
                                  backgroundColor: isOnline
                                      ? Colors.green.withValues(alpha: 0.15)
                                      : Colors.grey.withValues(alpha: 0.15),
                                  child: Icon(
                                    Icons.location_on_rounded,
                                    color: isOnline ? Colors.green : Colors.grey,
                                  ),
                                ),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                                subtitle: Text(area, maxLines: 1, overflow: TextOverflow.ellipsis),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GoogleMap(
            initialCameraPosition: _defaultCamera,
            markers: _buildMarkers(),
            onMapCreated: (c) => _mapCtrl = c,
          ),
        ),
      ],
    );
  }
}
