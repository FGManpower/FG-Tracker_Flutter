import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class AttendanceSafeZonePickResult {
  final double lat;
  final double lng;
  final String name;
  final int radiusMeters;

  const AttendanceSafeZonePickResult({
    required this.lat,
    required this.lng,
    required this.name,
    required this.radiusMeters,
  });
}

class AttendanceSafeZonePickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String? initialName;
  final int initialRadiusMeters;

  const AttendanceSafeZonePickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.initialName,
    this.initialRadiusMeters = 250,
  });

  @override
  State<AttendanceSafeZonePickerScreen> createState() =>
      _AttendanceSafeZonePickerScreenState();
}

class _AttendanceSafeZonePickerScreenState
    extends State<AttendanceSafeZonePickerScreen> {
  static const Color _primary = AppColors.primaryDarkblue;
  static const Color _accent = Color(0xFF5A3EFE);
  static const List<int> _radii = [100, 250, 500, 1000, 2000];

  final TextEditingController _searchController = TextEditingController();
  GoogleMapController? _mapController;

  late LatLng _selected;
  late int _radiusMeters;
  String _placeName = '';
  bool _searching = false;
  bool _resolvingAddress = false;

  @override
  void initState() {
    super.initState();
    _selected = LatLng(
      widget.initialLat ?? 19.0760,
      widget.initialLng ?? 72.8777,
    );
    _radiusMeters = widget.initialRadiusMeters;
    _placeName = widget.initialName ?? '';
    if (widget.initialLat == null || widget.initialLng == null) {
      _goToCurrentLocation();
    } else if (_placeName.isEmpty) {
      _reverseGeocode(_selected);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _goToCurrentLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings:
            const LocationSettings(accuracy: LocationAccuracy.high),
      ).timeout(const Duration(seconds: 8));
      final target = LatLng(pos.latitude, pos.longitude);
      _moveSelection(target);
    } catch (_) {}
  }

  Future<void> _searchLocation() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _searching = true);
    try {
      final locations =
          await locationFromAddress(query).timeout(const Duration(seconds: 6));
      if (locations.isEmpty) {
        Fluttertoast.showToast(msg: 'Location not found. Try a fuller address.');
        return;
      }
      final first = locations.first;
      final target = LatLng(first.latitude, first.longitude);
      await _moveSelection(target, fallbackName: query);
    } catch (_) {
      Fluttertoast.showToast(msg: 'Could not find "$query".');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _moveSelection(LatLng target, {String? fallbackName}) async {
    setState(() {
      _selected = target;
      if (fallbackName != null && fallbackName.isNotEmpty) {
        _placeName = fallbackName;
      }
    });
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(target, _radiusMeters >= 1000 ? 14 : 16),
    );
    await _reverseGeocode(target, fallbackName: fallbackName);
  }

  Future<void> _reverseGeocode(LatLng target, {String? fallbackName}) async {
    setState(() => _resolvingAddress = true);
    try {
      final marks =
          await placemarkFromCoordinates(target.latitude, target.longitude)
              .timeout(const Duration(seconds: 4));
      if (marks.isNotEmpty && mounted) {
        final p = marks.first;
        final parts = [
          p.name,
          p.subLocality,
          p.locality,
          p.administrativeArea,
        ].where((e) => e != null && e.trim().isNotEmpty).toSet().toList();
        setState(() {
          _placeName = parts.isNotEmpty
              ? parts.take(3).join(', ')
              : (fallbackName ??
                  '${target.latitude.toStringAsFixed(5)}, ${target.longitude.toStringAsFixed(5)}');
        });
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        if (_placeName.isEmpty) {
          _placeName = fallbackName ??
              '${target.latitude.toStringAsFixed(5)}, ${target.longitude.toStringAsFixed(5)}';
        }
        _resolvingAddress = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick Safe Zone on Map'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _selected,
              zoom: _radiusMeters >= 1000 ? 14 : 16,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            onMapCreated: (c) => _mapController = c,
            onTap: (latLng) => _moveSelection(latLng),
            markers: {
              Marker(
                markerId: const MarkerId('safe_zone_center'),
                position: _selected,
                draggable: true,
                onDragEnd: (latLng) => _moveSelection(latLng),
              ),
            },
            circles: {
              Circle(
                circleId: const CircleId('safe_zone_circle'),
                center: _selected,
                radius: _radiusMeters.toDouble(),
                fillColor: _accent.withValues(alpha: 0.16),
                strokeColor: _accent,
                strokeWidth: 2,
              ),
            },
          ),

          // Search bar overlay
          Positioned(
            top: 12.h,
            left: 14.w,
            right: 14.w,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search_rounded, color: _accent),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _searchLocation(),
                        decoration: const InputDecoration(
                          hintText: 'Search area, office address, city...',
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_searching)
                      SizedBox(
                        width: 18.w,
                        height: 18.w,
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      TextButton(
                        onPressed: _searchLocation,
                        child: const Text('Go'),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Current location FAB
          Positioned(
            right: 14.w,
            bottom: 225.h,
            child: FloatingActionButton.small(
              heroTag: 'att_sz_my_loc',
              backgroundColor: Colors.white,
              foregroundColor: _primary,
              onPressed: _goToCurrentLocation,
              child: const Icon(Icons.my_location_rounded),
            ),
          ),

          // Bottom confirm panel
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 18.h),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 16,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.location_on_rounded,
                            color: _accent, size: 18.sp),
                        SizedBox(width: 6.w),
                        Expanded(
                          child: Text(
                            _resolvingAddress && _placeName.isEmpty
                                ? 'Resolving address...'
                                : (_placeName.isNotEmpty
                                    ? _placeName
                                    : '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 8.w,
                      runSpacing: 6.h,
                      children: _radii.map((r) {
                        final sel = _radiusMeters == r;
                        return ChoiceChip(
                          selected: sel,
                          label: Text(r >= 1000 ? '${r ~/ 1000} km' : '${r}m',
                              style: TextStyle(fontSize: 11.5.sp)),
                          onSelected: (_) => setState(() => _radiusMeters = r),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 12.h),
                    SizedBox(
                      width: double.infinity,
                      height: 46.h,
                      child: ElevatedButton(
                        onPressed: () {
                          final resolvedName = _placeName.isNotEmpty
                              ? _placeName
                              : '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}';
                          Navigator.pop(
                            context,
                            AttendanceSafeZonePickResult(
                              lat: _selected.latitude,
                              lng: _selected.longitude,
                              name: resolvedName,
                              radiusMeters: _radiusMeters,
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          'Confirm Safe Zone',
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
