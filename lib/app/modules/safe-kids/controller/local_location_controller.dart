import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import '../../../Data/Services/Socket/Socket_Dashboard_Service.dart';
import '../../../Model/live_location_model.dart';
import 'package:fgtracker/app/modules/Track/Widget/Track_widget.dart';

import 'parent_dashboard_controller.dart';

class LocalLocationController extends GetxController {
  final ParentDashboardController dashboard =
      Get.find<ParentDashboardController>();

  final RxBool isRefreshingLocation = false.obs;

  final RxString currentAddress = 'Waiting for child location...'.obs;

  final Rxn<LatLng> childPosition = Rxn<LatLng>();

  final Rxn<BitmapDescriptor> childMarkerIcon = Rxn<BitmapDescriptor>();

  StreamSubscription<List<LiveLocationModel>>? _locationSubscription;

  GoogleMapController? _mapController;

  bool _hasCenteredInitialLocation = false;
  bool _isRequestingLocation = false;

  static const CameraPosition defaultCameraPosition = CameraPosition(
    target: LatLng(19.2176, 72.8267),
    zoom: 15,
  );

  SocketDashboardService get _dashboardSocket =>
      SocketDashboardService.instance;

  @override
  void onInit() {
    super.onInit();
    _listenToChildLocation();
  }

  @override
  void onReady() {
    super.onReady();

    if (dashboard.groupId.isEmpty) {
      Get.snackbar(
        'Group Required',
        'Please select a Safe Kid group.',
      );
    }

    requestChildLiveLocation();
  }

  void _listenToChildLocation() {
    final dashboardSocket = _dashboardSocket;

    debugPrint(
      '[LocalLocation] Socket connected: '
      '${dashboardSocket.isConnected}',
    );

    _locationSubscription?.cancel();

    _locationSubscription = dashboardSocket.liveLocationStream.listen(
      (locations) {
        debugPrint(
          '[LocalLocation] Received ${locations.length} locations',
        );

        for (final location in locations) {
          if (location.userId.toString() != dashboard.selectedChild!.userId) {
            continue;
          }

          final latitude = location.latitude;
          final longitude = location.longitude;

          if (latitude == 0 ||
              longitude == 0 ||
              latitude < -90 ||
              latitude > 90 ||
              longitude < -180 ||
              longitude > 180) {
            debugPrint('[LocalLocation] Invalid coordinates');
            continue;
          }

          childPosition.value = LatLng(
            latitude,
            longitude,
          );

          final address = location.address?.trim();

          currentAddress.value = (address != null && address.isNotEmpty)
              ? address
              : 'Location available';

          final battery = _parseBattery(location.battery);

          final index = dashboard.selectedChildIndex.value;

          if (index >= 0 && index < dashboard.children.length) {
            dashboard.children[index] = dashboard.selectedChild!.copyWith(
              name: location.fullName,
              isOnline: location.isOnline,
              batteryPercent: battery,
            );
          }

          _updateChildMarker(
            profileImage: location.profileImage,
            isOnline: location.isOnline,
            name: location.fullName,
          );

          _centerMapOnChild();

          break;
        }
      },
      onError: (error) {
        debugPrint(
          '[LocalLocation] Location stream error: $error',
        );
      },
    );
  }

  Future<void> _updateChildMarker({
    required String? profileImage,
    required bool isOnline,
    required String name,
  }) async {
    try {
      final icon = await getCustomIcon(
        profileImage ?? '',
        isOnline,
        name: name,
      );

      childMarkerIcon.value = icon;
    } catch (e) {
      debugPrint('[LocalLocation] Marker error: $e');

      childMarkerIcon.value = BitmapDescriptor.defaultMarkerWithHue(
        isOnline ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueAzure,
      );
    }
  }

  int? _parseBattery(dynamic value) {
    if (value == null) return null;

    final cleanedValue = value.toString().replaceAll('%', '').trim();

    final battery = int.tryParse(cleanedValue);

    if (battery == null || battery < 0 || battery > 100) {
      return null;
    }

    return battery;
  }

  Future<void> requestChildLiveLocation() async {
    if (_isRequestingLocation) return;

    _isRequestingLocation = true;

    try {
      debugPrint(
        '[LocalLocation] Getting parent device location...',
      );

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        Get.snackbar(
          'Location Required',
          'Please enable device location.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        Get.snackbar(
          'Permission Required',
          'Allow location permission to get child live location.',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      debugPrint(
        '[LocalLocation] Parent GPS: '
        '${position.latitude}, ${position.longitude}',
      );

      _dashboardSocket.requestLiveLocation(
        userLat: position.latitude,
        userLong: position.longitude,
        radius: 1000,
      );

      debugPrint(
        '[LocalLocation] Live location request sent',
      );
    } catch (e, stackTrace) {
      debugPrint(
        '[LocalLocation] Request error: $e',
      );

      debugPrintStack(stackTrace: stackTrace);

      Get.snackbar(
        'Location Error',
        'Unable to request child location.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      _isRequestingLocation = false;
    }
  }

  void onMapCreated(GoogleMapController mapController) {
    _mapController = mapController;
    _centerMapOnChild();
  }

  void _centerMapOnChild() {
    final position = childPosition.value;

    if (position == null || _mapController == null) {
      return;
    }

    if (!_hasCenteredInitialLocation) {
      _hasCenteredInitialLocation = true;

      _mapController!.animateCamera(
        CameraUpdate.newLatLngZoom(position, 16),
      );
    }
  }

  Set<Marker> get childMarkers {
    final position = childPosition.value;

    if (position == null) return {};

    return {
      Marker(
        markerId: MarkerId(
          'child-${dashboard.selectedChild?.userId}',
        ),
        position: position,
        icon: childMarkerIcon.value ??
            BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueViolet,
            ),
        infoWindow: InfoWindow(
          title: dashboard.selectedChild?.name,
          snippet: currentAddress.value,
        ),
      ),
    };
  }

  Future<void> refreshLocation() async {
    if (isRefreshingLocation.value) return;

    isRefreshingLocation.value = true;

    try {
      await requestChildLiveLocation();

      final position = childPosition.value;

      if (position != null && _mapController != null) {
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngZoom(position, 16),
        );
      }
    } catch (e) {
      debugPrint(
        '[LocalLocation] Map refresh error: $e',
      );
    } finally {
      isRefreshingLocation.value = false;
    }
  }

  void resetLocation() {
    currentAddress.value = 'Waiting for child location...';
    childPosition.value = null;
    childMarkerIcon.value = null;
    _hasCenteredInitialLocation = false;

    requestChildLiveLocation();
  }

  @override
  void onClose() {
    _locationSubscription?.cancel();
    _mapController = null;
    super.onClose();
  }
}
