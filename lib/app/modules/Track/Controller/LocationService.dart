import 'dart:async';
import 'dart:developer';
import 'dart:math' as math;
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/global.dart';

import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/app/Data/Services/LocationPermission.dart';
import 'package:fgtracker/app/modules/Track/Controller/SocketServices.dart';
import 'package:fgtracker/app/modules/Track/Controller/TrackingController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:location/location.dart';

import 'package:geocoding/geocoding.dart' hide Location;
import 'package:fgtracker/l10n/l10n.dart';
import '../../../Core/values/Context_Utility.dart';
import 'GroupTrackController.dart';

class LocationService extends GetxService with WidgetsBindingObserver {
  static LocationService get instance => Get.put(LocationService());

  final Location _location = Location();
  LocationData? currentPosition;
  StreamSubscription<LocationData>? _positionStream;
  bool get isLocationEnabled => currentPosition != null;
  final SocketService socketService = SocketService.instance;

  bool _isInBackground = false;
  bool _isTrackingActive = false;
  bool _isGeocoding = false;
  double? _lastGeocodedLat;
  double? _lastGeocodedLng;
  String? _cachedAddress;
  String? _cachedArea;
  String? _cachedCity;

  bool get _isSharingEnabled {
    if (Get.isRegistered<GroupTrackingController>()) {
      return Get.find<GroupTrackingController>().isLocationSharing.value;
    }
    return Global.storageServices.getBoolSync(PrefConst.locationSharing) ?? true;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _isInBackground = false;
      if (_isTrackingActive && _isSharingEnabled) {
        _applyAdaptiveSettings(inBackground: false);
      }
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _isInBackground = true;
      if (_isTrackingActive) {
        if (_isSharingEnabled) {
          _applyAdaptiveSettings(inBackground: true);
        } else {
          unawaited(stopLocationTracking());
        }
      }
    }
  }

  Future<void> _applyAdaptiveSettings({required bool inBackground}) async {
    try {
      final mode = AppDataSettings.locationSyncMode.value;
      final LocationAccuracy acc;
      if (inBackground || mode == LocationSyncMode.low) {
        acc = LocationAccuracy.low;
      } else if (mode == LocationSyncMode.high) {
        acc = LocationAccuracy.high;
      } else {
        acc = LocationAccuracy.balanced;
      }

      final int interval = inBackground
          ? (AppDataSettings.locationIntervalMs < 30000
              ? 30000
              : AppDataSettings.locationIntervalMs)
          : AppDataSettings.locationIntervalMs;
      final double distanceFilter = inBackground
          ? (AppDataSettings.locationDistanceFilterMeters < 50.0
              ? 50.0
              : AppDataSettings.locationDistanceFilterMeters)
          : AppDataSettings.locationDistanceFilterMeters;

      await _location.changeSettings(
        accuracy: acc,
        interval: interval,
        distanceFilter: distanceFilter,
      );
    } catch (_) {}
  }

  /// Re-applies location accuracy/interval when the user changes Data & Storage settings.
  void refreshSettingsFromPreferences() {
    if (_isTrackingActive) {
      unawaited(_applyAdaptiveSettings(inBackground: _isInBackground));
    }
  }

  Future<void> stopLocationTracking() async {
    _isTrackingActive = false;
    await _positionStream?.cancel();
    _positionStream = null;
    try {
      await _location.enableBackgroundMode(enable: false);
    } catch (_) {}
  }

  Future<void> initLocationTracking() async {
    if (!_isSharingEnabled) {
      await stopLocationTracking();
      return;
    }
    if (_isTrackingActive && _positionStream != null) return;
    final hasPermission = await LocationPermissions().handleLocationPermission();
    bool serviceEnabled = await _location.serviceEnabled();

    if (hasPermission) {
      log("ServiceEnable--------$serviceEnabled");
      if (serviceEnabled==false) {
        Completer<void> completer = Completer<void>();

        CommonDialog.ConfirmationDialog(
          icon: Icons.gps_off,
          cancel: appL10n.common_cancel,
          confirm: appL10n.track_enable,
          onConfirm: () async {
            Navigator.pop(ContextUtility.context!);
            bool requested = await _location.requestService();
            if (requested) {
              completer.complete();

            } else {
              completer.completeError("GPS not enabled");
            }
          },
          onCancel: () {
            Navigator.pop(ContextUtility.context!);
            completer.completeError("User cancelled GPS enable dialog");
          },
          title: appL10n.track_enableGpsTitle,
          content: appL10n.track_enableGpsBody,
        );

        try {
          await completer.future;
          await _location.enableBackgroundMode(enable: true);
          Future.delayed(Duration(seconds: 2),() {
            _listenToLocationUpdates(
              Global.storageServices
                  .get(PrefConst.userId)
                  .toString(),
            );
          },);



        } catch (e) {
          log("GPS Enable Canceled or Failed: $e");
          return;
        }
      } else {

        try {
          // Loading().showloading();
          await _location.enableBackgroundMode(enable: true);
          _listenToLocationUpdates(Global.storageServices.get(PrefConst.userId).toString());
          // Loading().dismissloading();
        } catch (e) {
          // Loading().dismissloading();
        }
      }
    } else {
     log("Permission Denied");
    }
  }


  void _listenToLocationUpdates(String userId) {
    _positionStream?.cancel();
    _isTrackingActive = true;
    _applyAdaptiveSettings(inBackground: _isInBackground);
    _positionStream = _location.onLocationChanged.listen((location) async {
      currentPosition = location;

      if (!_isSharingEnabled) {
        return;
      }

      final lat = currentPosition?.latitude;
      final lng = currentPosition?.longitude;

      if (lat == null || lng == null) return;

      String? address = _cachedAddress;
      String? area = _cachedArea;
      String? city = _cachedCity;

      if (Get.isRegistered<TrackController>()) {
        final trackCtrl = Get.find<TrackController>();
        if (trackCtrl.currentLocationName.value != "Locating..." &&
            trackCtrl.currentLocationName.value != "Current Location") {
          address = trackCtrl.currentLocationName.value;
        }
        if (trackCtrl.currentArea.value.isNotEmpty) {
          area = trackCtrl.currentArea.value;
        }
        if (trackCtrl.currentCity.value.isNotEmpty) {
          city = trackCtrl.currentCity.value;
        }
      }

      final bool movedEnoughForGeocode = _lastGeocodedLat == null ||
          _lastGeocodedLng == null ||
          _approxDistanceMeters(_lastGeocodedLat!, _lastGeocodedLng!, lat, lng) >
              150.0;

      if ((area == null || area.isEmpty || movedEnoughForGeocode) &&
          !_isGeocoding) {
        _isGeocoding = true;
        try {
          final placemarks = await placemarkFromCoordinates(lat, lng)
              .timeout(const Duration(seconds: 4));
          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            area = (p.subLocality?.trim().isNotEmpty == true
                ? p.subLocality!.trim()
                : (p.thoroughfare?.trim().isNotEmpty == true
                    ? p.thoroughfare!.trim()
                    : p.subAdministrativeArea?.trim())) ?? '';
            city = (p.locality?.trim().isNotEmpty == true
                ? p.locality!.trim()
                : p.administrativeArea?.trim()) ?? '';
            if (address == null || address.isEmpty || movedEnoughForGeocode) {
              address = area.isNotEmpty && city.isNotEmpty
                  ? '$area, $city'
                  : (area.isNotEmpty ? area : city);
            }
            _lastGeocodedLat = lat;
            _lastGeocodedLng = lng;
            _cachedAddress = address;
            _cachedArea = area;
            _cachedCity = city;
          }
        } catch (_) {
        } finally {
          _isGeocoding = false;
        }
      }

      socketService.emitLocation(
        userId,
        lat,
        lng,
        address: address,
        area: area,
        city: city,
        battery: 23,
      );
    });
  }

  double _approxDistanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const double degToMeters = 111320.0;
    final double dLat = (lat2 - lat1) * degToMeters;
    final double dLng =
        (lng2 - lng1) * degToMeters * math.cos(lat1 * math.pi / 180.0);
    return math.sqrt(dLat * dLat + dLng * dLng);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionStream?.cancel();
    super.onClose();
  }
}
