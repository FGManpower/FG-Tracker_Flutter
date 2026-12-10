import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:fgtracker/app/config/themes_data.dart';
import 'package:fgtracker/app/modules/banners/Widgets/banner_status_dialog.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class _MapSearchSuggestion {
  final String title;
  final String subtitle;
  final String? placeId;
  final LatLng? latLng;

  const _MapSearchSuggestion({
    required this.title,
    required this.subtitle,
    this.placeId,
    this.latLng,
  });
}

class BannerMapLocationPickerScreen extends StatefulWidget {
  final String targetScope;
  final List<BannerTargetLocation> initialLocations;
  final int maxLocations;

  const BannerMapLocationPickerScreen({
    super.key,
    required this.targetScope,
    this.initialLocations = const [],
    this.maxLocations = 3,
  });

  @override
  State<BannerMapLocationPickerScreen> createState() =>
      _BannerMapLocationPickerScreenState();
}

class _BannerMapLocationPickerScreenState
    extends State<BannerMapLocationPickerScreen> {
  static const LatLng _defaultCenter = LatLng(20.5937, 78.9629);
  static const String _googleApiKey =
      'AIzaSyAgt-V8kmcQJb_6Cj6LHArWfhWjVPh7N_Q';

  GoogleMapController? _mapCtrl;
  final TextEditingController _searchCtrl = TextEditingController();
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 6)));
  Timer? _searchDebounce;

  LatLng _currentCenter = _defaultCenter;
  bool _resolvingAddress = false;
  bool _searching = false;
  List<_MapSearchSuggestion> _suggestions = [];
  BannerTargetLocation? _pinnedLocation;
  late final List<BannerTargetLocation> _selectedLocations =
      List<BannerTargetLocation>.from(widget.initialLocations);

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    _mapCtrl?.dispose();
    _dio.close();
    super.dispose();
  }

  Future<void> _initLocation() async {
    if (widget.initialLocations.isNotEmpty) {
      final first = widget.initialLocations.last;
      _currentCenter = LatLng(first.latitude, first.longitude);
      await _reverseGeocode(_currentCenter);
      return;
    }
    await _goToCurrentLocation(silentFallback: true);
  }

  Future<void> _goToCurrentLocation({bool silentFallback = false}) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!silentFallback && mounted) {
          await BannerStatusDialog.showInfo(
            context,
            title: context.l10n.banner_locationDisabledTitle,
            message: context.l10n.banner_locationDisabledMessage,
          );
        }
        await _reverseGeocode(_currentCenter);
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!silentFallback && mounted) {
          await BannerStatusDialog.showError(
            context,
            title: context.l10n.banner_permissionRequiredTitle,
            message: context.l10n.banner_locationPermissionDeniedMessage,
          );
        }
        await _reverseGeocode(_currentCenter);
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      final target = LatLng(pos.latitude, pos.longitude);
      _currentCenter = target;
      await _mapCtrl?.animateCamera(
        CameraUpdate.newLatLngZoom(target, 14.5),
      );
      await _reverseGeocode(target);
    } catch (_) {
      await _reverseGeocode(_currentCenter);
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    final query = value.trim();
    if (query.length < 2) {
      if (_suggestions.isNotEmpty) {
        setState(() => _suggestions = []);
      }
      return;
    }
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _fetchSuggestions(query),
    );
  }

  Future<void> _fetchSuggestions(String query) async {
    if (!mounted) return;
    setState(() => _searching = true);
    final List<_MapSearchSuggestion> results = [];

    // 1. Try Google Places Autocomplete API for real-time dropdown suggestions
    try {
      final resp = await _dio.get(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
        queryParameters: {
          'input': query,
          'key': _googleApiKey,
        },
      );
      final data = resp.data;
      if (data is Map && data['status'] == 'OK') {
        final preds = (data['predictions'] as List?) ?? const [];
        for (final p in preds.take(6)) {
          if (p is! Map) continue;
          final sf = p['structured_formatting'] as Map?;
          final mainText = (sf?['main_text'] ?? p['description'] ?? '').toString();
          final secondaryText = (sf?['secondary_text'] ?? '').toString();
          final placeId = p['place_id']?.toString();
          if (mainText.isNotEmpty) {
            results.add(
              _MapSearchSuggestion(
                title: mainText,
                subtitle: secondaryText,
                placeId: placeId,
              ),
            );
          }
        }
      }
    } catch (_) {
      // Fall back to native geocoding below
    }

    // 2. Fallback to device geocoding (locationFromAddress + placemarkFromCoordinates)
    if (results.isEmpty) {
      try {
        final locs = await locationFromAddress(query);
        for (final loc in locs.take(5)) {
          final latLng = LatLng(loc.latitude, loc.longitude);
          String title = query;
          String subtitle =
              '${loc.latitude.toStringAsFixed(4)}, ${loc.longitude.toStringAsFixed(4)}';
          try {
            final pms =
                await placemarkFromCoordinates(loc.latitude, loc.longitude);
            if (pms.isNotEmpty) {
              final p = pms.first;
              final parts = [
                p.subLocality ?? '',
                p.locality ?? p.subAdministrativeArea ?? '',
                p.administrativeArea ?? '',
                p.postalCode ?? '',
              ].where((s) => s.trim().isNotEmpty).toSet().toList();
              if (parts.isNotEmpty) {
                title = parts.first;
                subtitle = parts.join(', ');
              }
            }
          } catch (_) {}
          results.add(
            _MapSearchSuggestion(
              title: title,
              subtitle: subtitle,
              latLng: latLng,
            ),
          );
        }
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _suggestions = results;
      _searching = false;
    });
  }

  Future<void> _selectSuggestion(_MapSearchSuggestion s) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _suggestions = [];
      _searchCtrl.text = s.subtitle.isNotEmpty ? '${s.title}, ${s.subtitle}' : s.title;
      _searching = true;
    });

    try {
      LatLng? target = s.latLng;
      if (target == null && s.placeId != null) {
        final resp = await _dio.get(
          'https://maps.googleapis.com/maps/api/place/details/json',
          queryParameters: {
            'place_id': s.placeId,
            'fields': 'geometry',
            'key': _googleApiKey,
          },
        );
        final loc = resp.data?['result']?['geometry']?['location'];
        if (loc is Map && loc['lat'] != null && loc['lng'] != null) {
          target = LatLng(
            (loc['lat'] as num).toDouble(),
            (loc['lng'] as num).toDouble(),
          );
        }
      }

      if (target == null) {
        final fallback = await locationFromAddress(
          s.subtitle.isNotEmpty ? '${s.title}, ${s.subtitle}' : s.title,
        );
        if (fallback.isNotEmpty) {
          target = LatLng(fallback.first.latitude, fallback.first.longitude);
        }
      }

      if (target != null) {
        _currentCenter = target;
        final zoom = widget.targetScope == 'state'
            ? 7.0
            : (widget.targetScope == 'city' ? 11.5 : 14.5);
        await _mapCtrl?.animateCamera(
          CameraUpdate.newLatLngZoom(target, zoom),
        );
        await _reverseGeocode(target);
      } else if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_locationNotFoundTitle,
          message: context.l10n.banner_locationNotFoundMessage,
        );
      }
    } catch (_) {
      if (mounted) {
        await BannerStatusDialog.showError(
          context,
          title: context.l10n.banner_searchErrorTitle,
          message: context.l10n.banner_searchErrorMessage,
        );
      }
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Future<void> _searchPlace() async {
    final query = _searchCtrl.text.trim();
    if (query.isEmpty) return;
    if (_suggestions.isNotEmpty) {
      await _selectSuggestion(_suggestions.first);
      return;
    }
    await _fetchSuggestions(query);
    if (_suggestions.isNotEmpty) {
      await _selectSuggestion(_suggestions.first);
    } else if (mounted) {
      await BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_noResultsTitle,
        message: context.l10n.banner_noResultsForQuery(query),
      );
    }
  }

  Future<void> _reverseGeocode(LatLng latLng) async {
    if (!mounted) return;
    setState(() => _resolvingAddress = true);
    try {
      final placemarks = await placemarkFromCoordinates(
        latLng.latitude,
        latLng.longitude,
      );
      if (!mounted) return;
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final state = (p.administrativeArea ?? '').trim();
        final city = (p.locality?.trim().isNotEmpty ?? false)
            ? p.locality!.trim()
            : (p.subAdministrativeArea ?? '').trim();
        final locality = (p.subLocality?.trim().isNotEmpty ?? false)
            ? p.subLocality!.trim()
            : ((p.thoroughfare?.trim().isNotEmpty ?? false)
                ? p.thoroughfare!.trim()
                : (p.name ?? '').trim());
        final pincode = (p.postalCode ?? '').trim();
        final addressParts = [
          locality,
          city,
          state,
          pincode,
        ].where((e) => e.isNotEmpty).toSet().toList();

        setState(() {
          _pinnedLocation = BannerTargetLocation(
            state: state,
            city: city,
            locality: locality,
            pincode: pincode,
            latitude: latLng.latitude,
            longitude: latLng.longitude,
            displayAddress: addressParts.isNotEmpty
                ? addressParts.join(', ')
                : '${latLng.latitude.toStringAsFixed(4)}, ${latLng.longitude.toStringAsFixed(4)}',
          );
        });
      }
    } catch (_) {
      // Keep previous or show coords
    } finally {
      if (mounted) setState(() => _resolvingAddress = false);
    }
  }

  void _addPinnedLocation() {
    final loc = _pinnedLocation;
    if (loc == null) return;
    if (!loc.isValidForScope(widget.targetScope)) {
      BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_incompleteAddressTitle,
        message: context.l10n.banner_incompleteAddressMessage(widget.targetScope),
      );
      return;
    }
    final key = loc.dedupKey(widget.targetScope);
    final exists = _selectedLocations
        .any((e) => e.dedupKey(widget.targetScope) == key);
    if (exists) {
      BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_alreadySelectedTitle,
        message: context.l10n
            .banner_alreadySelectedMessage(loc.shortLabel(widget.targetScope)),
      );
      return;
    }
    if (_selectedLocations.length >= widget.maxLocations) {
      BannerStatusDialog.showInfo(
        context,
        title: context.l10n.banner_locationLimitTitle,
        message: context.l10n.banner_locationLimitMessage(
          widget.maxLocations,
          widget.targetScope,
        ),
      );
      return;
    }
    setState(() => _selectedLocations.add(loc));
  }

  Set<Marker> get _markers => _selectedLocations
      .asMap()
      .entries
      .map(
        (entry) => Marker(
          markerId: MarkerId(
              'loc_${entry.key}_${entry.value.dedupKey(widget.targetScope)}'),
          position: LatLng(entry.value.latitude, entry.value.longitude),
          infoWindow: InfoWindow(
            title: entry.value.shortLabel(widget.targetScope),
            snippet: entry.value.displayAddress,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueViolet,
          ),
        ),
      )
      .toSet();

  @override
  Widget build(BuildContext context) {
    final scopeLabel = widget.targetScope.toUpperCase();
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: ToggleThemeData.darkPurple,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: ToggleThemeData.joinGroupGradient,
          ),
        ),
        foregroundColor: AppColors.white,
        elevation: 0,
        title: Text(
          context.l10n.banner_pickScopeOnMap(scopeLabel),
          style: TextStyle(
            fontSize: 15.sp,
            fontFamily: FontFamily.interBold,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _selectedLocations.isEmpty
                ? null
                : () => Navigator.pop(context, _selectedLocations),
            child: Text(
              context.l10n.banner_doneCount(_selectedLocations.length),
              style: TextStyle(
                color: _selectedLocations.isEmpty
                    ? Colors.white54
                    : Colors.white,
                fontFamily: FontFamily.interBold,
                fontWeight: FontWeight.w700,
                fontSize: 13.sp,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _currentCenter,
                    zoom: widget.initialLocations.isNotEmpty ? 12 : 5,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  markers: _markers,
                  onMapCreated: (ctrl) => _mapCtrl = ctrl,
                  onCameraMove: (pos) => _currentCenter = pos.target,
                  onCameraIdle: () => _reverseGeocode(_currentCenter),
                  onTap: (latLng) async {
                    if (_suggestions.isNotEmpty) {
                      setState(() => _suggestions = []);
                    }
                    _currentCenter = latLng;
                    await _mapCtrl?.animateCamera(
                      CameraUpdate.newLatLng(latLng),
                    );
                  },
                ),

                // Fixed Center Pin
                const IgnorePointer(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 36),
                      child: Icon(
                        Icons.location_pin,
                        size: 46,
                        color: Color(0xFF7B2CBF),
                      ),
                    ),
                  ),
                ),

                // Top Search Box + Real-Time Dropdown List
                Positioned(
                  top: 12.h,
                  left: 12.w,
                  right: 12.w,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        elevation: 4,
                        borderRadius: BorderRadius.circular(12.r),
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          padding: EdgeInsets.symmetric(horizontal: 10.w),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search,
                                color: ToggleThemeData.darkPurple,
                                size: 20.sp,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  textInputAction: TextInputAction.search,
                                  onChanged: _onSearchChanged,
                                  onSubmitted: (_) => _searchPlace(),
                                  decoration: InputDecoration(
                                    border: InputBorder.none,
                                    hintText:
                                        context.l10n.banner_searchLocationHint,
                                  ),
                                ),
                              ),
                              if (_searchCtrl.text.isNotEmpty && !_searching)
                                IconButton(
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _suggestions = []);
                                  },
                                  icon: const Icon(Icons.close, size: 18),
                                  color: Colors.grey.shade600,
                                ),
                              if (_searching)
                                SizedBox(
                                  width: 18.w,
                                  height: 18.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              else
                                IconButton(
                                  onPressed: _searchPlace,
                                  icon: const Icon(Icons.arrow_forward_rounded),
                                  color: ToggleThemeData.darkPurple,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (_suggestions.isNotEmpty)
                        Container(
                          margin: EdgeInsets.only(top: 4.h),
                          constraints: BoxConstraints(maxHeight: 230.h),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(12.r),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.14),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: EdgeInsets.symmetric(vertical: 4.h),
                            itemCount: _suggestions.length,
                            separatorBuilder: (_, __) => Divider(
                              height: 1,
                              color: Colors.grey.shade200,
                            ),
                            itemBuilder: (context, idx) {
                              final item = _suggestions[idx];
                              return ListTile(
                                dense: true,
                                leading: Icon(
                                  Icons.location_on_outlined,
                                  color: ToggleThemeData.darkPurple,
                                  size: 20.sp,
                                ),
                                title: Text(
                                  item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.authTextNavy,
                                  ),
                                ),
                                subtitle: item.subtitle.isNotEmpty
                                    ? Text(
                                        item.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.sp,
                                          color: Colors.grey.shade600,
                                        ),
                                      )
                                    : null,
                                onTap: () => _selectSuggestion(item),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                // My Location FAB
                Positioned(
                  right: 14.w,
                  bottom: 14.h,
                  child: FloatingActionButton.small(
                    heroTag: 'banner_map_my_loc',
                    backgroundColor: AppColors.white,
                    foregroundColor: ToggleThemeData.darkPurple,
                    onPressed: _goToCurrentLocation,
                    child: const Icon(Icons.my_location_rounded),
                  ),
                ),
              ],
            ),
          ),

          // Bottom Panel: Pinned Details + Add Button + Selected Chips
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 14.h),
            decoration: BoxDecoration(
              color: AppColors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _resolvingAddress
                                  ? context.l10n.banner_resolvingAddress
                                  : (_pinnedLocation
                                          ?.shortLabel(widget.targetScope) ??
                                      context.l10n.banner_moveMapToSelect),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5.sp,
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                                color: AppColors.authTextNavy,
                              ),
                            ),
                            if (_pinnedLocation != null)
                              Text(
                                _pinnedLocation!.displayAddress,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8.w),
                      ElevatedButton.icon(
                        onPressed:
                            _resolvingAddress ? null : _addPinnedLocation,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: ToggleThemeData.darkPurple,
                          foregroundColor: AppColors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                        ),
                        icon: const Icon(Icons.add_location_alt, size: 18),
                        label: Text(context.l10n.common_add),
                      ),
                    ],
                  ),
                  if (_selectedLocations.isNotEmpty) ...[
                    SizedBox(height: 10.h),
                    Text(
                      context.l10n.banner_selectedLocationsCount(
                        _selectedLocations.length,
                        widget.maxLocations,
                      ),
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: AppColors.authTextNavy,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: 96.h),
                      child: SingleChildScrollView(
                        child: Wrap(
                          spacing: 6.w,
                          runSpacing: 6.h,
                          children: _selectedLocations.asMap().entries.map((e) {
                            return Chip(
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              backgroundColor: ToggleThemeData.darkPurple
                                  .withValues(alpha: 0.08),
                              label: Text(
                                e.value.shortLabel(widget.targetScope),
                                style: TextStyle(
                                  fontSize: 11.sp,
                                  color: ToggleThemeData.darkPurple,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              deleteIcon: Icon(
                                Icons.close_rounded,
                                size: 16.sp,
                                color: ToggleThemeData.darkPurple,
                              ),
                              onDeleted: () {
                                setState(
                                  () => _selectedLocations.removeAt(e.key),
                                );
                              },
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: 10.h),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _selectedLocations.isEmpty
                          ? null
                          : () => Navigator.pop(context, _selectedLocations),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ToggleThemeData.darkPurple,
                        foregroundColor: AppColors.white,
                        padding: EdgeInsets.symmetric(vertical: 11.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        _selectedLocations.isEmpty
                            ? context.l10n.banner_tapAddToSelect
                            : context.l10n.banner_confirmLocationsCount(
                                _selectedLocations.length,
                              ),
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
}
