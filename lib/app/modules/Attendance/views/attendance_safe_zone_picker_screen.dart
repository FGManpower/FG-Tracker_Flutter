import 'dart:async';
import 'package:dio/dio.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
  static const List<int> _radii = [100, 250, 500, 1000, 2000];

  final TextEditingController _searchController = TextEditingController();
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
    headers: {'User-Agent': 'FGTrackerApp/1.0'},
  ));
  Timer? _debounce;
  GoogleMapController? _mapController;

  late LatLng _selected;
  late int _radiusMeters;
  String _placeName = '';
  bool _searching = false;
  bool _resolvingAddress = false;
  List<Map<String, dynamic>> _suggestions = [];
  final Map<String, List<Map<String, dynamic>>> _searchCache = {};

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
    _debounce?.cancel();
    _searchController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final q = value.trim();
    if (q.length < 2) {
      if (_suggestions.isNotEmpty) setState(() => _suggestions = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchSuggestions(q);
    });
  }

  Future<void> _fetchSuggestions(String query) async {
    if (!mounted) return;
    final key = query.toLowerCase();
    final cached = _searchCache[key];
    if (cached != null) {
      setState(() => _suggestions = cached);
      return;
    }
    setState(() => _searching = true);
    try {
      final res = await _dio.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'jsonv2',
          'limit': 6,
          'addressdetails': 1,
        },
      );
      if (res.data is List && mounted) {
        final list = (res.data as List)
            .whereType<Map>()
            .map((e) => {
                  'lat': double.tryParse('${e['lat']}'),
                  'lng': double.tryParse('${e['lon']}'),
                  'name': (e['display_name'] ?? query).toString(),
                })
            .where((e) => e['lat'] != null && e['lng'] != null)
            .toList();
        if (_searchCache.length >= 50) {
          _searchCache.remove(_searchCache.keys.first);
        }
        _searchCache[key] = list;
        setState(() => _suggestions = list);
        return;
      }
    } catch (_) {
      // Fallback to device geocoder
      try {
        final locs =
            await locationFromAddress(query).timeout(const Duration(seconds: 5));
        if (mounted && locs.isNotEmpty) {
          final items = <Map<String, dynamic>>[];
          for (final l in locs.take(5)) {
            items.add({
              'lat': l.latitude,
              'lng': l.longitude,
              'name': '$query (${l.latitude.toStringAsFixed(4)}, ${l.longitude.toStringAsFixed(4)})',
            });
          }
          setState(() => _suggestions = items);
        }
      } catch (_) {}
    } finally {
      if (mounted) setState(() => _searching = false);
    }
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
    await _fetchSuggestions(query);
    if (_suggestions.isNotEmpty && mounted) {
      final first = _suggestions.first;
      await _selectSuggestion(first);
    } else {
      AttendanceFeedbackDialog.showWarning(
        context: context,
        title: context.l10n.att_locationNotFound,
        message: context.l10n.att_locationNotFoundMessage,
      );
    }
  }

  Future<void> _selectSuggestion(Map<String, dynamic> item) async {
    final lat = (item['lat'] as num).toDouble();
    final lng = (item['lng'] as num).toDouble();
    final name = item['name'].toString();
    FocusScope.of(context).unfocus();
    setState(() {
      _suggestions = [];
      _placeName = name;
    });
    await _moveSelection(LatLng(lat, lng), fallbackName: name);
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
      }
    } catch (_) {
      // Fallback handled in finally
    } finally {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceTokens.background,
      appBar: AppBar(
        backgroundColor: AttendanceTokens.primary,
        foregroundColor: AttendanceTokens.surface,
        elevation: 0,
        scrolledUnderElevation: AppBarStyle.scrolledUnderElevation,
        surfaceTintColor: AppBarStyle.surfaceTintColor,
        leadingWidth: AppBarStyle.leadingWidth,
        leading: AppBarStyle.leading(onTap: () => Navigator.of(context).pop()),
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.att_pickSafeZone,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AttendanceTokens.textStyle(
                size: 18,
                weight: FontWeight.w700,
                color: AttendanceTokens.surface,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              context.l10n.att_tapMapOrDragPin,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AttendanceTokens.textStyle(
                size: 12,
                weight: FontWeight.w400,
                color: AttendanceTokens.surface.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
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
                      fillColor:
                          AttendanceTokens.primary.withValues(alpha: 0.16),
                      strokeColor: AttendanceTokens.primary,
                      strokeWidth: 2,
                    ),
                  },
                ),

                // Search bar + suggestions dropdown overlay
                Positioned(
                  top: 14.h,
                  left: AttendanceTokens.screenPadding,
                  right: AttendanceTokens.screenPadding,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 6.h),
                        decoration: BoxDecoration(
                          color: AttendanceTokens.surface,
                          borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusTile),
                          border: Border.all(
                              color: AttendanceTokens.border, width: 1),
                          boxShadow: AttendanceTokens.cardShadow,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search_rounded,
                                color: AttendanceTokens.primary, size: 20.sp),
                            SizedBox(width: 8.w),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                textInputAction: TextInputAction.search,
                                onChanged: _onSearchChanged,
                                onSubmitted: (_) => _searchLocation(),
                                style: AttendanceTokens.textStyle(
                                  size: 14,
                                  weight: FontWeight.w500,
                                  color: AttendanceTokens.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: context.l10n.att_searchAreaHint,
                                  hintStyle: AttendanceTokens.textStyle(
                                    size: 14,
                                    weight: FontWeight.w400,
                                    color: AttendanceTokens.textSecondary,
                                  ),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(vertical: 8.h),
                                ),
                              ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              Semantics(
                                button: true,
                                label: context.l10n.att_clearSearch,
                                child: IconButton(
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _suggestions = []);
                                  },
                                  icon: Icon(Icons.close_rounded,
                                      size: 18.sp,
                                      color: AttendanceTokens.textSecondary),
                                  padding: EdgeInsets.zero,
                                  constraints: BoxConstraints(
                                      minWidth: 32.w, minHeight: 32.w),
                                ),
                              ),
                            SizedBox(width: 6.w),
                            if (_searching)
                              Padding(
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                                child: SizedBox(
                                  width: 18.w,
                                  height: 18.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AttendanceTokens.primary,
                                  ),
                                ),
                              )
                            else
                              Material(
                                color: AttendanceTokens.primarySoft,
                                borderRadius: BorderRadius.circular(10.r),
                                child: InkWell(
                                  onTap: _searchLocation,
                                  borderRadius: BorderRadius.circular(10.r),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 7.h,
                                    ),
                                    child: Text(
                                      context.l10n.att_go,
                                      style: AttendanceTokens.textStyle(
                                        size: 13,
                                        weight: FontWeight.w700,
                                        color: AttendanceTokens.primaryTextOnSoft,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (_suggestions.isNotEmpty)
                        Container(
                          margin: EdgeInsets.only(top: 8.h),
                          constraints: BoxConstraints(maxHeight: 240.h),
                          decoration: BoxDecoration(
                            color: AttendanceTokens.surface,
                            borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusTile),
                            border: Border.all(
                                color: AttendanceTokens.border, width: 1),
                            boxShadow: AttendanceTokens.cardShadow,
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.symmetric(vertical: 4.h),
                            itemCount: _suggestions.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              color: AttendanceTokens.divider,
                            ),
                            itemBuilder: (_, idx) {
                              final item = _suggestions[idx];
                              return ListTile(
                                dense: true,
                                leading: Container(
                                  width: 32.w,
                                  height: 32.w,
                                  decoration: BoxDecoration(
                                    color: AttendanceTokens.primarySoft,
                                    borderRadius: BorderRadius.circular(8.r),
                                  ),
                                  child: Icon(
                                    Icons.location_on_outlined,
                                    color: AttendanceTokens.primary,
                                    size: 18.sp,
                                  ),
                                ),
                                title: Text(
                                  item['name'].toString(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AttendanceTokens.textStyle(
                                    size: 13,
                                    weight: FontWeight.w500,
                                    color: AttendanceTokens.textPrimary,
                                  ),
                                ),
                                onTap: () => _selectSuggestion(item),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                // Current location FAB
                Positioned(
                  right: AttendanceTokens.screenPadding,
                  bottom: 230.h,
                  child: Semantics(
                    button: true,
                    label: context.l10n.att_useCurrentLocation,
                    child: Tooltip(
                      message: context.l10n.att_useCurrentLocation,
                      child: Material(
                        color: AttendanceTokens.surface,
                        borderRadius:
                            BorderRadius.circular(AttendanceTokens.radiusTile),
                        elevation: 4,
                        shadowColor:
                            AttendanceTokens.primary.withValues(alpha: 0.2),
                        child: InkWell(
                          onTap: _goToCurrentLocation,
                          borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusTile),
                          child: Container(
                            width: AttendanceTokens.minTouchTarget,
                            height: AttendanceTokens.minTouchTarget,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                  AttendanceTokens.radiusTile),
                              border: Border.all(
                                  color: AttendanceTokens.border, width: 1),
                            ),
                            child: Icon(
                              Icons.my_location_rounded,
                              color: AttendanceTokens.primary,
                              size: 20.sp,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Bottom confirm panel
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: EdgeInsets.fromLTRB(
                      AttendanceTokens.screenPadding,
                      10.h,
                      AttendanceTokens.screenPadding,
                      16.h,
                    ),
                    decoration: BoxDecoration(
                      color: AttendanceTokens.surface,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AttendanceTokens.radiusCard),
                      ),
                      boxShadow: AttendanceTokens.cardShadow,
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 40.w,
                              height: 4.h,
                              decoration: BoxDecoration(
                                color: AttendanceTokens.dragHandle,
                                borderRadius: BorderRadius.circular(
                                    AttendanceTokens.radiusPill),
                              ),
                            ),
                          ),
                          SizedBox(height: 12.h),
                          Row(
                            children: [
                              Container(
                                width: 38.w,
                                height: 38.w,
                                decoration: BoxDecoration(
                                  color: AttendanceTokens.successSoft,
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  color: AttendanceTokens.success,
                                  size: 20.sp,
                                ),
                              ),
                              SizedBox(width: 10.w),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context.l10n.att_selectedLocation,
                                      style: AttendanceTokens.textStyle(
                                        size: 11,
                                        weight: FontWeight.w600,
                                        color: AttendanceTokens.textSecondary,
                                      ),
                                    ),
                                    SizedBox(height: 2.h),
                                    Text(
                                      _resolvingAddress && _placeName.isEmpty
                                          ? context.l10n.att_resolvingAddress
                                          : (_placeName.isNotEmpty
                                              ? _placeName
                                              : '${_selected.latitude.toStringAsFixed(5)}, ${_selected.longitude.toStringAsFixed(5)}'),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AttendanceTokens.textStyle(
                                        size: 14,
                                        weight: FontWeight.w700,
                                        color: AttendanceTokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 12.h),
                          Text(
                            context.l10n.att_allowedRadius,
                            style: AttendanceTokens.textStyle(
                              size: 12,
                              weight: FontWeight.w600,
                              color: AttendanceTokens.textSecondary,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Row(
                            children: _radii.asMap().entries.map((entry) {
                              final i = entry.key;
                              final r = entry.value;
                              final sel = _radiusMeters == r;
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                      right: i < _radii.length - 1 ? 6.w : 0),
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _radiusMeters = r),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      height: 36.h,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: sel
                                            ? AttendanceTokens.primarySoft
                                            : AttendanceTokens.inputFill,
                                        borderRadius:
                                            BorderRadius.circular(10.r),
                                        border: Border.all(
                                          color: sel
                                              ? AttendanceTokens.primary
                                              : AttendanceTokens.border,
                                          width: sel ? 1.5 : 1.0,
                                        ),
                                      ),
                                      child: Text(
                                        r >= 1000
                                            ? context.l10n.att_distanceKm(r ~/ 1000)
                                            : context.l10n.att_distanceMeters(r),
                                        style: AttendanceTokens.textStyle(
                                          size: 12,
                                          weight: sel
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: sel
                                              ? AttendanceTokens
                                                  .primaryTextOnSoft
                                              : AttendanceTokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          SizedBox(height: 14.h),
                          SizedBox(
                            width: double.infinity,
                            height: 50.h,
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
                                backgroundColor: AttendanceTokens.primary,
                                foregroundColor: AttendanceTokens.surface,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      AttendanceTokens.radiusButton),
                                ),
                              ),
                              child: Text(
                                context.l10n.att_confirmSafeZone,
                                style: AttendanceTokens.textStyle(
                                  size: 15.5,
                                  weight: FontWeight.w700,
                                  color: AttendanceTokens.surface,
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
