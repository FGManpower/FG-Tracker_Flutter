import 'dart:async';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeRouteView extends StatefulWidget {
  final SafeRouteModel? editingRoute;

  const SafeRouteView({super.key, this.editingRoute});

  @override
  State<SafeRouteView> createState() => _SafeRouteViewState();
}

class _SafeRouteViewState extends State<SafeRouteView> {
  final SafeRouteController controller = Get.put(SafeRouteController());

  // 0: Target (Step 1/4), 1: Route (Step 2/4), 2: Corridor (Step 3/4), 3: Review (Step 4/4)
  int _currentStep = 0;

  // Step 1 sub-stages:
  // 0: Who is this route for? (Single user / Group cards)
  // 1: Choose a group (with inline members) OR Choose a person
  int _step1Stage = 0;

  // Step 2 sub-stages:
  // 0: Set the route (Start & End location selection)
  // 1: Pick a route (Travel mode & route alternatives)
  int _step2Stage = 0;
  bool _isGroup = false;
  bool _routeSuccess = false;
  MapType _mapType = MapType.normal;
  LatLng? _pendingMapPin;
  bool _pendingPinIsStart = false;
  bool _isCameraMoving = false;
  bool _hasPannedOnMap = false;
  LatLng? _cameraCenter;
  String _cameraPreviewAddress = '';
  bool _resolvingCameraAddress = false;
  Timer? _cameraGeocodeDebounce;

  final TextEditingController _groupSearchCtrl = TextEditingController();
  final TextEditingController _memberSearchCtrl = TextEditingController();
  String _groupQuery = '';
  String _memberQuery = '';

  @override
  void initState() {
    super.initState();
    final r = widget.editingRoute;
    if (r != null) {
      _isGroup = r.targetType == 'group';
      _currentStep = 1;
      _step2Stage = 1;
      controller.applyEditingRoute(r);
    }
  }

  @override
  void dispose() {
    _cameraGeocodeDebounce?.cancel();
    _groupSearchCtrl.dispose();
    _memberSearchCtrl.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (_routeSuccess) {
      Navigator.of(context).pop(widget.editingRoute != null);
      return;
    }
    if (controller.isPickingOnMap.value) {
      controller.isPickingOnMap.value = false;
      return;
    }
    if (_currentStep == 0) {
      if (_step1Stage > 0) {
        setState(() => _step1Stage--);
      } else {
        Navigator.of(context).pop();
      }
      return;
    }
    if (_currentStep == 1) {
      if (_step2Stage > 0) {
        setState(() => _step2Stage = 0);
        return;
      }
      if (widget.editingRoute != null) {
        Navigator.of(context).pop();
        return;
      }
    }
    setState(() => _currentStep--);
    if (_currentStep == 1) {
      controller.fitRouteBounds(isGroup: _isGroup);
    }
  }

  Future<bool> _showLocationConfirmationSheet({
    required bool isStart,
    required String locationName,
    required String fullAddress,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) => Container(
        padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 20.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.dragHandle,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Container(
                    width: 40.w,
                    height: 40.w,
                    decoration: BoxDecoration(
                      color: (isStart
                              ? SafetyA4Colors.success
                              : SafetyA4Colors.danger)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Icon(
                      Icons.location_on_rounded,
                      color: isStart
                          ? SafetyA4Colors.success
                          : SafetyA4Colors.danger,
                      size: 22.sp,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isStart
                              ? context.l10n.safeRoute_confirmStartLocation
                              : context.l10n.safeRoute_confirmEndLocation,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          context.l10n.safeRoute_verifyLocationBeforeSaving,
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 12.sp,
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.background,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      locationName,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    if (fullAddress.trim().isNotEmpty &&
                        fullAddress.trim() != locationName.trim()) ...[
                      SizedBox(height: 4.h),
                      Text(
                        fullAddress,
                        style: TextStyle(
                          fontFamily: FontFamily.interRegular,
                          fontSize: 12.5.sp,
                          color: SafetyA4Colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48.h,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SafetyA4Colors.textPrimary,
                          side: const BorderSide(color: SafetyA4Colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          context.l10n.safeRoute_changeLocation,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: SizedBox(
                      height: 48.h,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(sheetCtx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafetyA4Colors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          context.l10n.safeRoute_confirmLocation,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return result == true;
  }

  Future<void> _confirmMapLocationSelection(
    LatLng latLng, {
    required bool isStart,
  }) async {
    setState(() {
      _pendingMapPin = latLng;
      _pendingPinIsStart = isStart;
    });

    final resolvedAddress = await resolveSafeAddressFromLatLng(
      latLng.latitude,
      latLng.longitude,
    );
    if (!mounted) return;

    final parts = resolvedAddress
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    final locationName = parts.isNotEmpty ? parts.first : resolvedAddress;

    final confirmed = await _showLocationConfirmationSheet(
      isStart: isStart,
      locationName: locationName,
      fullAddress: resolvedAddress,
    );

    if (!mounted) return;
    setState(() => _pendingMapPin = null);

    if (confirmed) {
      controller.isPickingOnMap.value = false;
      setState(() {
        _hasPannedOnMap = false;
        _cameraPreviewAddress = '';
      });
      if (isStart) {
        await controller.setStartPlace(
          resolvedAddress,
          latLng.latitude,
          latLng.longitude,
        );
      } else {
        await controller.setDestinationPlace(
          resolvedAddress,
          latLng.latitude,
          latLng.longitude,
        );
      }
      controller.fitRouteBounds(isGroup: _isGroup);
    }
  }

  Future<void> _activate() async {
    final ok = await controller.saveAndActivateSafeRoute(
      isGroup: _isGroup,
      editingRouteId: widget.editingRoute?.id,
    );
    if (ok && mounted) {
      setState(() => _routeSuccess = true);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final raw = isStart ? controller.startTime.value : controller.endTime.value;
    final parts = raw.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.isNotEmpty ? parts[0] : '9') ?? 9,
      minute: int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final hh = picked.hour.toString().padLeft(2, '0');
      final mm = picked.minute.toString().padLeft(2, '0');
      if (isStart) {
        controller.startTime.value = '$hh:$mm';
      } else {
        controller.endTime.value = '$hh:$mm';
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: SafetyA4Colors.background,
        resizeToAvoidBottomInset: true,
        body: Stack(
          children: [
            // Persistent Full-Screen Map
            Positioned.fill(
              child: Obx(() {
                final isCorridorStep = _currentStep == 2;
                final isCustom =
                    _currentStep == 1 && controller.routeMode.value == 'custom';
                final isPickingPin = controller.isPickingOnMap.value;
                final devIdx = _isGroup
                    ? controller.groupDeviationIndex.value
                    : controller.individualDeviationIndex.value;
                final devMeters = controller.deviationOptions[devIdx];
                final polylines = isCorridorStep
                    ? controller.corridorPolylinesFor(devMeters)
                    : controller.currentPolylines;
                final markers = Set<Marker>.from(controller.routeMarkers);
                if (_pendingMapPin != null) {
                  markers.add(
                    Marker(
                      markerId: const MarkerId('pending_map_pin'),
                      position: _pendingMapPin!,
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        _pendingPinIsStart
                            ? BitmapDescriptor.hueGreen
                            : BitmapDescriptor.hueRed,
                      ),
                    ),
                  );
                }

                final showCenterPin = controller.isPickingOnMap.value ||
                    (_currentStep == 1 &&
                        _step2Stage == 0 &&
                        (!controller.hasStart.value ||
                            !controller.hasDestination.value));

                return SizedBox.expand(
                  child: GoogleMap(
                    key: ValueKey('map_first_route_$_isGroup'),
                    mapType: _mapType,
                    initialCameraPosition: CameraPosition(
                        target: controller.startLatLng, zoom: 13.8),
                    padding: EdgeInsets.only(
                      top: 76.h,
                      bottom: _sheetBottomPadding(),
                      left: 12.w,
                      right: 12.w,
                    ),
                    onMapCreated: (m) =>
                        controller.onMapCreated(m, isGroup: _isGroup),
                    onCameraMoveStarted: () {
                      if (showCenterPin && !_isCameraMoving) {
                        setState(() => _isCameraMoving = true);
                      }
                    },
                    onCameraMove: (camPos) {
                      if (showCenterPin) {
                        _cameraCenter = camPos.target;
                        if (!_hasPannedOnMap) {
                          _hasPannedOnMap = true;
                        }
                      }
                    },
                    onCameraIdle: () {
                      if (_isCameraMoving) {
                        setState(() => _isCameraMoving = false);
                      }
                      if (showCenterPin &&
                          _hasPannedOnMap &&
                          _cameraCenter != null) {
                        final target = _cameraCenter!;
                        _cameraGeocodeDebounce?.cancel();
                        _cameraGeocodeDebounce =
                            Timer(const Duration(milliseconds: 350), () async {
                          if (!mounted) return;
                          setState(() => _resolvingCameraAddress = true);
                          final addr = await resolveSafeAddressFromLatLng(
                            target.latitude,
                            target.longitude,
                          );
                          if (!mounted) return;
                          setState(() {
                            _cameraPreviewAddress = addr;
                            _resolvingCameraAddress = false;
                          });
                        });
                      }
                    },
                    onTap: (latLng) {
                      if (isPickingPin) {
                        _confirmMapLocationSelection(
                          latLng,
                          isStart: !controller.pickingEndOnMap.value,
                        );
                        return;
                      }
                      if (_currentStep == 1 &&
                          _step2Stage == 0 &&
                          (!controller.hasStart.value ||
                              !controller.hasDestination.value)) {
                        _confirmMapLocationSelection(
                          latLng,
                          isStart: !controller.hasStart.value,
                        );
                        return;
                      }
                      if (isCustom) {
                        controller.addCustomWaypoint(latLng);
                      }
                    },
                    markers: markers,
                    polylines: polylines,
                    zoomControlsEnabled: false,
                    zoomGesturesEnabled: true,
                    scrollGesturesEnabled: true,
                    rotateGesturesEnabled: true,
                    tiltGesturesEnabled: true,
                    myLocationEnabled: false,
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: false,
                    compassEnabled: true,
                  ),
                );
              }),
            ),

            // Fixed Rapido/SafeZone-style Center Pin while moving map to pick location
            Positioned.fill(
              child: Obx(() {
                final showPin = controller.isPickingOnMap.value ||
                    (_currentStep == 1 &&
                        _step2Stage == 0 &&
                        (!controller.hasStart.value ||
                            !controller.hasDestination.value));
                if (!showPin) return const SizedBox.shrink();
                final isStartPin = controller.isPickingOnMap.value
                    ? !controller.pickingEndOnMap.value
                    : !controller.hasStart.value;
                return _buildRapidoCenterPin(isStart: isStartPin);
              }),
            ),

            // Floating Top Pill: Back + Create Safe Route · Step X/4
            Positioned(
              top: MediaQuery.of(context).padding.top + 10.h,
              left: 14.w,
              right: 14.w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                      Row(
                        children: [
                          Material(
                            color: Colors.white.withValues(alpha: 0.96),
                            shape: const CircleBorder(),
                            elevation: 3,
                            shadowColor: const Color.fromRGBO(23, 20, 43, 0.14),
                            child: InkWell(
                              onTap: _handleBack,
                              customBorder: const CircleBorder(),
                              child: SizedBox(
                                width: 40.w,
                                height: 40.w,
                                child: Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 17.sp,
                                  color: SafetyA4Colors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 9.h,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(24.r),
                              border: Border.all(color: SafetyA4Colors.border),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromRGBO(23, 20, 43, 0.10),
                                  blurRadius: 12,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Text(
                              widget.editingRoute != null
                                  ? context.l10n
                                      .safeRoute_editStepOf4(_currentStep + 1)
                                  : context.l10n.safeRoute_createStepOf4(
                                      _currentStep + 1),
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 12.5.sp.clamp(11.5, 14.0),
                                fontWeight: FontWeight.w700,
                                color: SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Obx(() {
                        if (!controller.isPickingOnMap.value) {
                          return const SizedBox.shrink();
                        }
                        final isEnd = controller.pickingEndOnMap.value;
                        return Container(
                          margin: EdgeInsets.only(top: 8.h),
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          decoration: BoxDecoration(
                            color: SafetyA4Colors.primaryDark,
                            borderRadius: BorderRadius.circular(14.r),
                            boxShadow: const [
                              BoxShadow(
                                color: Color.fromRGBO(23, 20, 43, 0.18),
                                blurRadius: 12,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                color: Colors.white,
                                size: 17.sp,
                              ),
                              SizedBox(width: 8.w),
                              Expanded(
                                child: Text(
                                  isEnd
                                      ? context.l10n.safeRoute_tapMapDropEndPin
                                      : context.l10n
                                          .safeRoute_tapMapDropStartPin,
                                  style: TextStyle(
                                    fontFamily: FontFamily.interSemiBold,
                                    fontSize: 12.sp,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  visualDensity: VisualDensity.compact,
                                ),
                                onPressed: () =>
                                    controller.isPickingOnMap.value = false,
                                child: Text(context.l10n.common_cancel),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
            ),

            // Floating Right Map Controls (available on ALL steps)
            Positioned(
              right: 12.w,
              bottom: _sheetBottomPadding() + 12.h,
              child: Container(
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: SafetyA4Colors.border),
                  boxShadow: const [
                    BoxShadow(
                      color: Color.fromRGBO(23, 20, 43, 0.12),
                      blurRadius: 12,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _mapBtn(
                      icon: Icons.add_rounded,
                      tooltip: context.l10n.safeRoute_zoomIn,
                      onTap: () => controller.zoomIn(isGroup: _isGroup),
                    ),
                    const Divider(height: 1, color: SafetyA4Colors.divider),
                    _mapBtn(
                      icon: Icons.remove_rounded,
                      tooltip: context.l10n.safeRoute_zoomOut,
                      onTap: () => controller.zoomOut(isGroup: _isGroup),
                    ),
                    const Divider(height: 1, color: SafetyA4Colors.divider),
                    _mapBtn(
                      icon: Icons.my_location_rounded,
                      tooltip: context.l10n.safeRoute_myLocation,
                      color: SafetyA4Colors.primary,
                      onTap: () async {
                        await controller.useCurrentLocation(isStart: true);
                        controller.fitRouteBounds(isGroup: _isGroup);
                      },
                    ),
                    const Divider(height: 1, color: SafetyA4Colors.divider),
                    _mapBtn(
                      icon: Icons.fit_screen_rounded,
                      tooltip: context.l10n.safeRoute_fitRoute,
                      onTap: () => controller.fitRouteBounds(isGroup: _isGroup),
                    ),
                    const Divider(height: 1, color: SafetyA4Colors.divider),
                    _mapBtn(
                      icon: _mapType == MapType.normal
                          ? Icons.layers_outlined
                          : Icons.map_outlined,
                      tooltip: context.l10n.safeRoute_mapStyle,
                      color: _mapType == MapType.hybrid
                          ? SafetyA4Colors.primary
                          : SafetyA4Colors.textPrimary,
                      onTap: () => setState(() {
                        _mapType = _mapType == MapType.normal
                            ? MapType.hybrid
                            : MapType.normal;
                      }),
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Sheet Content for Current Step
            Align(
              alignment: Alignment.bottomCenter,
              child: _buildBottomSheetContainer(),
            ),
          ],
        ),
      ),
    );
  }

  /// Rapido/SafeZone-style fixed center pin that lifts while panning and settles on idle.
  Widget _buildRapidoCenterPin({required bool isStart}) {
    final pinColor = isStart ? SafetyA4Colors.success : SafetyA4Colors.danger;
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.only(bottom: _sheetBottomPadding() - 40.h),
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            transform: Matrix4.translationValues(
              0,
              _isCameraMoving ? -10.h : 0,
              0,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 30.w,
                  height: 30.w,
                  decoration: BoxDecoration(
                    color: pinColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: pinColor.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Container(
                      width: 8.w,
                      height: 8.w,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 3.w,
                  height: 10.h,
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.textPrimary,
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                Container(
                  width: _isCameraMoving ? 8.w : 12.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _sheetBottomPadding() {
    if (_routeSuccess) return 210.h;
    switch (_currentStep) {
      case 0:
        return _step1Stage == 0 ? 250.h : 390.h;
      case 1:
        return (_step2Stage == 1 && controller.hasDestination.value)
            ? 265.h
            : 230.h;
      case 2:
        return 190.h;
      case 3:
        return 330.h;
      default:
        return 240.h;
    }
  }

  Widget _mapBtn({
    required IconData icon,
    required VoidCallback onTap,
    String? tooltip,
    Color? color,
  }) {
    final btn = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: SizedBox(
        width: 38,
        height: 36,
        child: Icon(icon, size: 19, color: color ?? SafetyA4Colors.textPrimary),
      ),
    );
    if (tooltip == null) return btn;
    return Tooltip(message: tooltip, child: btn);
  }

  Widget _buildBottomSheetContainer() {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.64,
      ),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(23, 20, 43, 0.14),
            blurRadius: 24,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 8.h),
            Container(
              width: 38.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: SafetyA4Colors.dragHandle,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
                child: _buildActiveSheetBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSheetBody() {
    if (_routeSuccess) return _buildSuccessSheet();
    switch (_currentStep) {
      case 0:
        return _buildStep1Sheet();
      case 1:
        return _buildStep2Sheet();
      case 2:
        return _buildStep3CorridorSheet();
      case 3:
      default:
        return _buildStep4ReviewSheet();
    }
  }

  // ---------------------------------------------------------------------------
  // STEP 1/4: Who is this route for? -> Group / Person Search -> Members
  // ---------------------------------------------------------------------------
  Widget _buildStep1Sheet() {
    if (_step1Stage == 0) {
      return Obx(() {
        final cap = controller.maxGroupSeats.value;
        final selectedCount = controller.selectedGroupMemberIds.length;
        final groupSub = cap != null
            ? context.l10n.safeRoute_wholeGroupWithCap(selectedCount, cap)
            : context.l10n.safeRoute_wholeGroupSelected(selectedCount);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.safeRoute_whoIsRouteFor,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
            SizedBox(height: 12.h),
            _whoForCard(
              icon: Icons.person_outline_rounded,
              title: context.l10n.safeRoute_singleUser,
              subtitle: context.l10n.safeRoute_onePerson,
              selected: !_isGroup,
              onTap: () => setState(() => _isGroup = false),
            ),
            SizedBox(height: 10.h),
            _whoForCard(
              icon: Icons.groups_outlined,
              title: context.l10n.safeRoute_group,
              subtitle: groupSub,
              selected: _isGroup,
              onTap: () => setState(() => _isGroup = true),
            ),
            if (widget.editingRoute == null &&
                Get.isRegistered<SafetyDashboardController>()) ...[
              SizedBox(height: 10.h),
              Builder(
                builder: (_) {
                  final quota = Get.find<SafetyDashboardController>()
                      .checkPlanQuota(
                    featureType: 'safe_route',
                    planType: _isGroup ? 'group' : 'single',
                  );
                  return Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(10.w),
                    decoration: BoxDecoration(
                      color: quota.isBlocked
                          ? SafetyA4Colors.dangerSoft
                          : SafetyA4Colors.primarySoft,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          quota.isBlocked
                              ? Icons.warning_amber_rounded
                              : Icons.verified_outlined,
                          size: 17,
                          color: quota.isBlocked
                              ? SafetyA4Colors.danger
                              : SafetyA4Colors.primary,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            quota.isBlocked
                                ? (quota.blockingReason ?? quota.summaryText)
                                : quota.summaryText,
                            style: TextStyle(
                              fontSize: 11.sp,
                              fontWeight: FontWeight.w600,
                              color: quota.isBlocked
                                  ? SafetyA4Colors.danger
                                  : SafetyA4Colors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            SizedBox(height: 14.h),
            _primarySheetBtn(
              label: context.l10n.common_continue,
              onTap: () async {
                if (widget.editingRoute == null &&
                    Get.isRegistered<SafetyDashboardController>()) {
                  final quota = Get.find<SafetyDashboardController>()
                      .checkPlanQuota(
                    featureType: 'safe_route',
                    planType: _isGroup ? 'group' : 'single',
                  );
                  if (quota.isBlocked) {
                    await SafeFeedbackDialog.showError(
                      'Plan Limit Reached',
                      quota.blockingReason ?? quota.summaryText,
                    );
                    if (!quota.hasEntitlement) {
                      Get.to(() => const SafePlansScreen(
                          initialFeatureType: 'safe_route'));
                    }
                    return;
                  }
                }
                setState(() => _step1Stage = 1);
              },
            ),
          ],
        );
      });
    }

    if (_step1Stage == 1 && _isGroup) {
      return _buildChooseGroupSheet();
    }

    return _buildChoosePersonSheet();
  }

  Widget _whoForCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: selected
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.primarySoft,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : SafetyA4Colors.primary,
                size: 20.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 11.5.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            _radioDot(selected),
          ],
        ),
      ),
    );
  }

  Widget _buildChooseGroupSheet() {
    return Obx(() {
      final q = _groupQuery.trim().toLowerCase();
      final groups = controller.availableGroups.where((g) {
        if (q.isEmpty) return true;
        final nameMatch = g.groupName.toLowerCase().contains(q);
        final memberMatch = controller.availableMembers.any((m) =>
            (m.groupId == g.id || m.groupIds.contains(g.id)) &&
            (m.name.toLowerCase().contains(q) ||
                m.mobileNo.toLowerCase().contains(q)));
        return nameMatch || memberMatch;
      }).toList();
      final selectedCount = controller.selectedGroupMemberIds.length;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.l10n.safeRoute_chooseGroup,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              const Spacer(),
              if (controller.selectedGroupId.value != null)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.primarySoft,
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    context.l10n.safeRoute_countSelected(selectedCount),
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                ),
              TextButton(
                onPressed: () => setState(() => _step1Stage = 0),
                child: Text(context.l10n.common_back),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          _sheetSearchField(
            ctrl: _groupSearchCtrl,
            hint: context.l10n.safeRoute_searchGroupOrMemberHint,
            query: _groupQuery,
            onChanged: (v) => setState(() => _groupQuery = v),
            onClear: () {
              _groupSearchCtrl.clear();
              setState(() => _groupQuery = '');
            },
          ),
          SizedBox(height: 10.h),
          if (controller.isLoadingTargets.value)
            const SafeTargetListSkeleton(itemCount: 3)
          else if (controller.targetsError.value != null)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16.h),
              child: Column(
                children: [
                  Text(
                    context.l10n.safeRoute_failedToLoadGroups(
                        controller.targetsError.value ?? ''),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: SafetyA4Colors.danger,
                    ),
                  ),
                  TextButton(
                    onPressed: controller.loadMonitorTargets,
                    child: Text(context.l10n.common_retry),
                  ),
                ],
              ),
            )
          else if (groups.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Column(
                children: [
                  Text(context.l10n.safeRoute_noMatchingGroups),
                  TextButton(
                    onPressed: controller.loadMonitorTargets,
                    child: Text(context.l10n.safeRoute_refresh),
                  ),
                ],
              ),
            )
          else
            Column(
              children: groups.asMap().entries.map((entry) {
                final g = entry.value;
                final isLast = entry.key == groups.length - 1;
                return Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 8.h),
                  child: Obx(() {
                    final selected = controller.selectedGroupId.value == g.id;
                    final groupMembers = controller.availableMembers
                        .where((m) =>
                            m.groupId == g.id || m.groupIds.contains(g.id))
                        .toList();
                    final filteredMembers = q.isEmpty
                        ? groupMembers
                        : groupMembers
                            .where((m) =>
                                m.name.toLowerCase().contains(q) ||
                                m.mobileNo.toLowerCase().contains(q) ||
                                g.groupName.toLowerCase().contains(q))
                            .toList();
                    final selectedInThisGroup = groupMembers
                        .where((m) =>
                            controller.selectedGroupMemberIds.contains(m.userId))
                        .length;
                    final allSelected = groupMembers.isNotEmpty &&
                        selectedInThisGroup == groupMembers.length;
                    final displayName = g.groupName.trim().isNotEmpty
                        ? g.groupName
                        : context.l10n.safeRoute_groupNumber(g.id);

                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        color: selected
                            ? SafetyA4Colors.primarySoft.withValues(alpha: 0.45)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: selected
                              ? SafetyA4Colors.primary
                              : SafetyA4Colors.border,
                          width: selected ? 1.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => controller.selectGroup(g),
                            borderRadius: BorderRadius.circular(14.r),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 10.h,
                              ),
                              child: Row(
                                children: [
                                  _avatarBadge(displayName, g.groupProfile),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 13.5.sp,
                                            fontWeight: FontWeight.w700,
                                            color: SafetyA4Colors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          selected
                                              ? context.l10n
                                                  .safeRoute_membersSelectedSummary(
                                                      groupMembers.length,
                                                      selectedInThisGroup)
                                              : context.l10n
                                                  .safeRoute_membersTapToView(
                                                      groupMembers.length),
                                          style: TextStyle(
                                            fontFamily: FontFamily.interRegular,
                                            fontSize: 11.5.sp,
                                            color: SafetyA4Colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  _radioDot(selected),
                                ],
                              ),
                            ),
                          ),
                          // Inline expandable members when this group is selected
                          if (selected) ...[
                            const Divider(
                                height: 1, color: SafetyA4Colors.divider),
                            if (filteredMembers.isEmpty)
                              Padding(
                                padding: EdgeInsets.all(12.w),
                                child: Text(
                                  context.l10n.safeRoute_noMembersInGroup,
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: SafetyA4Colors.textSecondary,
                                  ),
                                ),
                              )
                            else ...[
                              CheckboxListTile(
                                dense: true,
                                contentPadding:
                                    EdgeInsets.symmetric(horizontal: 8.w),
                                value: allSelected,
                                activeColor: SafetyA4Colors.primary,
                                controlAffinity:
                                    ListTileControlAffinity.leading,
                                title: Text(
                                  context.l10n.safeRoute_selectAllCount(
                                      groupMembers.length),
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 12.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onChanged: (val) {
                                  if (val == true) {
                                    final cap = controller.maxGroupSeats.value;
                                    for (final m in groupMembers) {
                                      if (!controller.selectedGroupMemberIds
                                          .contains(m.userId)) {
                                        if (cap != null &&
                                            cap > 0 &&
                                            controller.selectedGroupMemberIds
                                                    .length >=
                                                cap) {
                                          break;
                                        }
                                        controller.selectedGroupMemberIds
                                            .add(m.userId);
                                      }
                                    }
                                  } else {
                                    for (final m in groupMembers) {
                                      controller.selectedGroupMemberIds
                                          .remove(m.userId);
                                    }
                                  }
                                },
                              ),
                              ...filteredMembers.map((m) {
                                final checked = controller
                                    .selectedGroupMemberIds
                                    .contains(m.userId);
                                return CheckboxListTile(
                                  dense: true,
                                  contentPadding:
                                      EdgeInsets.symmetric(horizontal: 8.w),
                                  value: checked,
                                  activeColor: SafetyA4Colors.primary,
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  secondary:
                                      _avatarBadge(m.name, m.profileImage),
                                  title: Text(
                                    m.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: FontFamily.interSemiBold,
                                      fontSize: 12.5.sp,
                                      fontWeight: FontWeight.w600,
                                      color: SafetyA4Colors.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    m.locationSharing
                                        ? m.mobileNo
                                        : context.l10n.safeRoute_privateMode,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: SafetyA4Colors.textSecondary,
                                    ),
                                  ),
                                  onChanged: (_) =>
                                      controller.toggleGroupMember(m.userId),
                                );
                              }),
                            ],
                          ],
                        ],
                      ),
                    );
                  }),
                );
              }).toList(),
            ),
          SizedBox(height: 12.h),
          _primarySheetBtn(
            label: selectedCount == 0
                ? context.l10n.safeRoute_selectMembers
                : context.l10n.safeRoute_continueMembersCount(selectedCount),
            enabled:
                controller.selectedGroupId.value != null && selectedCount > 0,
            onTap: () {
              setState(() => _currentStep = 1);
              controller.fitRouteBounds(isGroup: _isGroup);
            },
          ),
        ],
      );
    });
  }

  Widget _buildChoosePersonSheet() {
    return Obx(() {
      final q = _memberQuery.trim().toLowerCase();
      final members = controller.availableMembers.where((m) {
        if (q.isEmpty) return true;
        return m.name.toLowerCase().contains(q) ||
            m.mobileNo.toLowerCase().contains(q);
      }).toList();
      final selectedId = controller.selectedTargetUserId.value;
      final selectedName = controller.selectedMember.value;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.l10n.safeRoute_choosePerson,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _step1Stage = 0),
                child: Text(context.l10n.common_back),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          _sheetSearchField(
            ctrl: _memberSearchCtrl,
            hint: context.l10n.safeRoute_searchPersonHint,
            query: _memberQuery,
            onChanged: (v) => setState(() => _memberQuery = v),
            onClear: () {
              _memberSearchCtrl.clear();
              setState(() => _memberQuery = '');
            },
          ),
          SizedBox(height: 10.h),
          if (controller.isLoadingTargets.value)
            const SafeTargetListSkeleton(itemCount: 3)
          else if (members.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 20.h),
              child: Center(
                  child: Text(context.l10n.safeRoute_noMatchingMembers)),
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: 220.h),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: members.length,
                separatorBuilder: (_, __) => SizedBox(height: 8.h),
                itemBuilder: (_, i) {
                  final m = members[i];
                  final selected = selectedId == m.userId;
                  return InkWell(
                    onTap: () => controller.selectMember(m),
                    borderRadius: BorderRadius.circular(14.r),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? SafetyA4Colors.primarySoft
                            : Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: selected
                              ? SafetyA4Colors.primary
                              : SafetyA4Colors.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          _avatarBadge(m.name, m.profileImage),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  m.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: SafetyA4Colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  m.locationSharing
                                      ? m.mobileNo
                                      : '${m.mobileNo} · ${context.l10n.safeRoute_privateMode}',
                                  style: TextStyle(
                                    fontFamily: FontFamily.interRegular,
                                    fontSize: 11.5.sp,
                                    color: SafetyA4Colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _radioDot(selected),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          SizedBox(height: 12.h),
          _primarySheetBtn(
            label: selectedId == null
                ? context.l10n.safeRoute_selectPerson
                : context.l10n.safeRoute_continueWithName(selectedName),
            enabled: selectedId != null,
            onTap: () {
              setState(() => _currentStep = 1);
              controller.fitRouteBounds(isGroup: _isGroup);
            },
          ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // STEP 2/4: Rapido-Style Pickup/Drop ("Set the route") + Route Options
  // ---------------------------------------------------------------------------
  Widget _buildStep2Sheet() {
    if (_step2Stage == 0) {
      return _buildSetTheRouteSheet();
    }
    return _buildPickARouteSheet();
  }

  Widget _buildSetTheRouteSheet() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.safeRoute_setTheRoute,
          style: TextStyle(
            fontFamily: FontFamily.interBold,
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: SafetyA4Colors.textPrimary,
          ),
        ),
        SizedBox(height: 10.h),
        // Start location row (tappable)
        InkWell(
          onTap: () => _openRapidoSearchSheet(isStart: true),
          borderRadius: BorderRadius.circular(12.r),
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 4.w),
            child: Row(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration: const BoxDecoration(
                    color: SafetyA4Colors.success,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Obx(() {
                    final hasStart = controller.hasStart.value &&
                        controller.startLocation.value.isNotEmpty;
                    return Text(
                      hasStart
                          ? controller.startLocation.value
                          : context.l10n.safeRoute_selectStartLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: hasStart
                            ? FontFamily.interBold
                            : FontFamily.interMedium,
                        fontSize: 13.5.sp,
                        fontWeight:
                            hasStart ? FontWeight.w700 : FontWeight.w500,
                        color: hasStart
                            ? SafetyA4Colors.textPrimary
                            : SafetyA4Colors.textSecondary,
                      ),
                    );
                  }),
                ),
                Text(
                  context.l10n.safeRoute_start,
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 11.5.sp,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 4.h),
        // End location blank pill (tappable -> opens search)
        InkWell(
          onTap: () => _openRapidoSearchSheet(isStart: false),
          borderRadius: BorderRadius.circular(14.r),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
            decoration: BoxDecoration(
              color: SafetyA4Colors.background,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: SafetyA4Colors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 10.w,
                  height: 10.w,
                  decoration: const BoxDecoration(
                    color: SafetyA4Colors.danger,
                    shape: BoxShape.circle,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Obx(() {
                    final hasDest = controller.hasDestination.value &&
                        controller.destinationLocation.value.isNotEmpty;
                    return Text(
                      hasDest
                          ? controller.destinationLocation.value
                          : context.l10n.safeRoute_whereShouldItEnd,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: hasDest
                            ? FontFamily.interBold
                            : FontFamily.interMedium,
                        fontSize: 13.5.sp,
                        fontWeight: hasDest ? FontWeight.w700 : FontWeight.w500,
                        color: hasDest
                            ? SafetyA4Colors.textPrimary
                            : SafetyA4Colors.textSecondary,
                      ),
                    );
                  }),
                ),
                Icon(
                  Icons.search_rounded,
                  size: 18.sp,
                  color: SafetyA4Colors.primary,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          _hasPannedOnMap && _cameraCenter != null
              ? (_resolvingCameraAddress
                  ? context.l10n.safeRoute_resolvingPinnedLocation
                  : context.l10n.safeRoute_pinnedAddress(
                      _cameraPreviewAddress.isNotEmpty
                          ? _cameraPreviewAddress
                          : context.l10n.safeRoute_selectedPoint))
              : context.l10n.safeRoute_moveMapOrTapEndPin,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: _hasPannedOnMap
                ? FontFamily.interSemiBold
                : FontFamily.interRegular,
            fontSize: 11.5.sp,
            color: _hasPannedOnMap
                ? SafetyA4Colors.primary
                : SafetyA4Colors.textSecondary,
          ),
        ),
        SizedBox(height: 12.h),
        Obx(() {
          final isPicking = controller.isPickingOnMap.value;
          final pickingStart = isPicking
              ? !controller.pickingEndOnMap.value
              : !controller.hasStart.value;
          final hasStart = controller.hasStart.value;
          final hasDest = controller.hasDestination.value;
          final String label;
          if ((isPicking || _hasPannedOnMap) && _cameraCenter != null) {
            label = pickingStart
                ? context.l10n.safeRoute_confirmStartLocation
                : context.l10n.safeRoute_confirmEndLocation;
          } else if (!hasStart) {
            label = context.l10n.safeRoute_selectStartLocation;
          } else if (!hasDest) {
            label = context.l10n.safeRoute_addEndLocation;
          } else {
            label = context.l10n.common_continue;
          }
          return _primarySheetBtn(
            label: label,
            onTap: () {
              if ((isPicking || _hasPannedOnMap) && _cameraCenter != null) {
                _confirmMapLocationSelection(
                  _cameraCenter!,
                  isStart: pickingStart,
                );
              } else if (!hasStart) {
                _openRapidoSearchSheet(isStart: true);
              } else if (!hasDest) {
                _openRapidoSearchSheet(isStart: false);
              } else {
                setState(() => _step2Stage = 1);
                controller.fitRouteBounds(isGroup: _isGroup);
              }
            },
          );
        }),
      ],
    );
  }

  Widget _buildPickARouteSheet() {
    return Obx(
      () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
        Row(
          children: [
            Text(
              context.l10n.safeRoute_pickARoute,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 16.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: InkWell(
                onTap: () => _openRapidoSearchSheet(isStart: false),
                child: Text(
                  '${controller.startLocation.value} → ${controller.destinationLocation.value}',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 11.5.sp,
                    color: SafetyA4Colors.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 10.h),
        // Transport mode bar (Drive, Bike, Walk, Cycle, Custom)
        Container(
          padding: EdgeInsets.all(3.5.w),
          decoration: BoxDecoration(
            color: SafetyA4Colors.background,
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Row(
            children: [
              _modeChip(context.l10n.safeRoute_modeDriveShort, 'driving',
                  Icons.directions_car_rounded),
              _modeChip(context.l10n.safeRoute_modeBike, 'bike',
                  Icons.two_wheeler_rounded),
              _modeChip(context.l10n.safeRoute_modeWalkShort, 'walking',
                  Icons.directions_walk_rounded),
              _modeChip(context.l10n.safeRoute_modeCycleShort, 'cycling',
                  Icons.directions_bike_rounded),
              _modeChip(context.l10n.safeRoute_modeCustom, 'custom',
                  Icons.polyline_rounded),
            ],
          ),
        ),
        if (controller.routeMode.value == 'custom') ...[
          SizedBox(height: 6.h),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.safeRoute_tapMapWaypoints(
                      controller.customWaypoints.length),
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ),
              if (controller.customWaypoints.isNotEmpty) ...[
                TextButton(
                  style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact),
                  onPressed: controller.removeLastCustomWaypoint,
                  child: Text(context.l10n.safeRoute_undo),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact),
                  onPressed: controller.clearCustomWaypoints,
                  child: Text(context.l10n.safeRoute_clear,
                      style: const TextStyle(color: SafetyA4Colors.danger)),
                ),
              ],
            ],
          ),
        ],
        SizedBox(height: 10.h),
        if (controller.isFetchingRoutes.value)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Center(
              child: CircularProgressIndicator(color: SafetyA4Colors.primary),
            ),
          )
        else
          SizedBox(
            height: 70.h.clamp(64.0, 78.0),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: controller.routes.length,
              separatorBuilder: (_, __) => SizedBox(width: 8.w),
              itemBuilder: (_, idx) {
                final r = controller.routes[idx];
                return Obx(() {
                  final selected = controller.selectedRouteId.value == r.id;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14.r),
                    onTap: () {
                      controller.selectRoute(r.id);
                      controller.fitRouteBounds(isGroup: _isGroup);
                    },
                    child: Container(
                      width: controller.routes.length == 1 ? 300.w : 178.w,
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 8.h,
                      ),
                      decoration: BoxDecoration(
                        color:
                            selected ? SafetyA4Colors.primarySoft : Colors.white,
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: selected
                              ? SafetyA4Colors.primary
                              : SafetyA4Colors.border,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  r.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 12.5.sp,
                                    fontWeight: FontWeight.w700,
                                    color: SafetyA4Colors.textPrimary,
                                  ),
                                ),
                              ),
                              if (r.recommended) ...[
                                SizedBox(width: 4.w),
                                Text(
                                  '· ${context.l10n.safeRoute_best}',
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 11.sp,
                                    fontWeight: FontWeight.w700,
                                    color: SafetyA4Colors.primary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: 3.h),
                          Text(
                            context.l10n.safeRoute_distanceEta(
                                r.distanceKm.toString(), r.etaMin),
                            style: TextStyle(
                              fontFamily: FontFamily.interMedium,
                              fontSize: 11.sp,
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                });
              },
            ),
          ),
        SizedBox(height: 12.h),
        _primarySheetBtn(
          label: context.l10n.common_continue,
          enabled: !controller.isFetchingRoutes.value &&
              controller.routes.isNotEmpty,
          onTap: () {
            setState(() => _currentStep = 2);
            controller.fitRouteBounds(isGroup: _isGroup);
          },
        ),
      ],
      ),
    );
  }

  Widget _modeChip(String label, String mode, IconData icon) {
    final selected = controller.routeMode.value == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.setRouteMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.symmetric(vertical: 7.h),
          decoration: BoxDecoration(
            color: selected ? SafetyA4Colors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 13.sp,
                color: selected ? Colors.white : SafetyA4Colors.textSecondary,
              ),
              SizedBox(width: 3.w),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? Colors.white : SafetyA4Colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // STEP 3/4: Allowed Deviation (Corridor)
  // ---------------------------------------------------------------------------
  Widget _buildStep3CorridorSheet() {
    return Obx(() {
      final idx = _isGroup
          ? controller.groupDeviationIndex.value
          : controller.individualDeviationIndex.value;
      final val = controller.deviationOptions[idx];
      final formatted = controller.formatDeviation(val);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.l10n.safeRoute_allowedDeviation,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 15.5.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              const Spacer(),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.primarySoft,
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Text(
                  formatted,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.primary,
                  ),
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4.5,
              activeTrackColor: SafetyA4Colors.primary,
              inactiveTrackColor: SafetyA4Colors.primarySoft,
              thumbColor: SafetyA4Colors.primaryDark,
            ),
            child: Slider(
              value: idx.toDouble(),
              min: 0,
              max: (controller.deviationOptions.length - 1).toDouble(),
              divisions: controller.deviationOptions.length - 1,
              onChanged: (v) =>
                  controller.onDeviationSlider(v, isGroup: _isGroup),
            ),
          ),
          Text(
            context.l10n.safeRoute_alertIfOffRoute(formatted),
            style: TextStyle(
              fontFamily: FontFamily.interRegular,
              fontSize: 12.sp,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 14.h),
          _primarySheetBtn(
            label: context.l10n.common_continue,
            onTap: () => setState(() => _currentStep = 3),
          ),
        ],
      );
    });
  }

  // ---------------------------------------------------------------------------
  // STEP 4/4: Review & Alerts -> Creating -> Route is Live
  // ---------------------------------------------------------------------------
  Widget _buildStep4ReviewSheet() {
    return Obx(() {
      final targetLabel = _isGroup
          ? '${controller.selectedGroup.value} · ${controller.selectedGroupMemberIds.length}'
          : controller.selectedMember.value;
      final r = controller.selectedRoute;
      final dev = controller.formatDeviation(
        controller.deviationFor(isGroup: _isGroup),
      );
      final modeLabel = controller.routeMode.value.capitalizeFirst ??
          context.l10n.safeRoute_modeDriveShort;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.safeRoute_reviewAndAlerts,
            style: TextStyle(
              fontFamily: FontFamily.interBold,
              fontSize: 16.sp,
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.textPrimary,
            ),
          ),
          SizedBox(height: 10.h),
          _reviewRow(context.l10n.safeRoute_summaryTarget, targetLabel),
          _reviewRow(
            context.l10n.safeRoute_summaryRoute,
            '${controller.startLocation.value} → ${controller.destinationLocation.value}',
          ),
          _reviewRow(
              context.l10n.safeRoute_summaryMode,
              context.l10n.safeRoute_summaryModeValue(
                  modeLabel, r.distanceKm.toString(), r.etaMin)),
          _reviewRow(context.l10n.safeRoute_deviation, dev),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: _timePickerTile(
                  label: context.l10n.safeRoute_start,
                  value: controller.startTime.value,
                  onTap: () => _pickTime(isStart: true),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _timePickerTile(
                  label: context.l10n.safeRoute_end,
                  value: controller.endTime.value,
                  onTap: () => _pickTime(isStart: false),
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Row(
            children: [
              Text(
                context.l10n.safeRoute_alertEvery,
                style: TextStyle(
                  fontFamily: FontFamily.interSemiBold,
                  fontSize: 12.5.sp,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              const Spacer(),
              DropdownButton<int>(
                value: controller.notificationTimerMinutes.value,
                underline: const SizedBox.shrink(),
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 12.5.sp,
                  color: SafetyA4Colors.primary,
                ),
                items: controller.notificationTimerOptions
                    .map(
                      (m) => DropdownMenuItem<int>(
                        value: m,
                        child: Text(context.l10n.safeRoute_minutesShort(m)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    controller.notificationTimerMinutes.value = v;
                  }
                },
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _primarySheetBtn(
            label: controller.isSaving.value
                ? context.l10n.safeRoute_creating
                : (widget.editingRoute != null
                    ? context.l10n.safeRoute_saveChanges
                    : context.l10n.safeRoute_createTitle),
            isLoading: controller.isSaving.value,
            onTap: _activate,
          ),
        ],
      );
    });
  }

  Widget _buildSuccessSheet() {
    final targetSummary = _isGroup
        ? context.l10n
            .common_membersCount(controller.selectedGroupMemberIds.length)
        : controller.selectedMember.value;
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 44.w,
              height: 44.w,
              decoration: const BoxDecoration(
                color: SafetyA4Colors.success,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 24),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.editingRoute != null
                        ? context.l10n.safeRoute_routeUpdated
                        : context.l10n.safeRoute_routeIsLive,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    context.l10n.safeRoute_routeLiveSummary(
                      targetSummary,
                      controller.startTime.value,
                      controller.endTime.value,
                      controller.notificationTimerMinutes.value,
                    ),
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 11.5.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 16.h),
        _primarySheetBtn(
          label: context.l10n.common_done,
          onTap: () => Get.back(result: true),
        ),
        if (widget.editingRoute == null) ...[
          SizedBox(height: 8.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: OutlinedButton(
              onPressed: () {
                controller.resetForNewRoute();
                setState(() {
                  _routeSuccess = false;
                  _currentStep = 0;
                  _step1Stage = 0;
                  _step2Stage = 0;
                });
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: SafetyA4Colors.primary,
                side: const BorderSide(color: SafetyA4Colors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: Text(
                context.l10n.safeRoute_createAnother,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Rapido-Style Search Sheet (Both Start & End fields + Building/Landmark search)
  // ---------------------------------------------------------------------------
  void _openRapidoSearchSheet({required bool isStart}) {
    final RxBool activeIsStart = isStart.obs;
    final TextEditingController startCtrl =
        TextEditingController(text: controller.startLocation.value);
    final TextEditingController endCtrl =
        TextEditingController(text: controller.destinationLocation.value);
    final FocusNode startFocus = FocusNode();
    final FocusNode endFocus = FocusNode();
    final RxList<Map<String, dynamic>> results = <Map<String, dynamic>>[].obs;
    final RxBool searching = false.obs;
    Timer? debounceTimer;

    void triggerSearch(String val) {
      debounceTimer?.cancel();
      if (val.trim().length < 2) {
        results.clear();
        return;
      }
      debounceTimer = Timer(const Duration(milliseconds: 280), () async {
        searching.value = true;
        final list = await controller.searchPlaces(val);
        results.assignAll(list);
        searching.value = false;
      });
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(sheetCtx).viewInsets.bottom,
        ),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.86,
          ),
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 16.h),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.dragHandle,
                    borderRadius: BorderRadius.circular(4.r),
                  ),
                ),
                SizedBox(height: 12.h),
                // Unified Rapido-style Pickup & Drop card
                Container(
                  padding: EdgeInsets.all(10.w),
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.background,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: SafetyA4Colors.border),
                  ),
                  child: Row(
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: const BoxDecoration(
                              color: SafetyA4Colors.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Container(
                            width: 2,
                            height: 26.h,
                            margin: EdgeInsets.symmetric(vertical: 2.h),
                            color: SafetyA4Colors.border,
                          ),
                          Container(
                            width: 10.w,
                            height: 10.w,
                            decoration: const BoxDecoration(
                              color: SafetyA4Colors.danger,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          children: [
                            TextField(
                              controller: startCtrl,
                              focusNode: startFocus,
                              autofocus: isStart,
                              onTap: () {
                                activeIsStart.value = true;
                                results.clear();
                              },
                              onChanged: (v) {
                                activeIsStart.value = true;
                                triggerSearch(v);
                              },
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 13.sp,
                                color: SafetyA4Colors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: context.l10n.safeRoute_pickupStartHint,
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 6.h),
                                suffixIcon: IconButton(
                                  icon:
                                      const Icon(Icons.close_rounded, size: 16),
                                  onPressed: () {
                                    startCtrl.clear();
                                    activeIsStart.value = true;
                                    results.clear();
                                    startFocus.requestFocus();
                                  },
                                ),
                              ),
                            ),
                            const Divider(
                                height: 6, color: SafetyA4Colors.divider),
                            TextField(
                              controller: endCtrl,
                              focusNode: endFocus,
                              autofocus: !isStart,
                              onTap: () {
                                activeIsStart.value = false;
                                results.clear();
                              },
                              onChanged: (v) {
                                activeIsStart.value = false;
                                triggerSearch(v);
                              },
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 13.sp,
                                color: SafetyA4Colors.textPrimary,
                              ),
                              decoration: InputDecoration(
                                hintText: context.l10n.safeRoute_dropEndHint,
                                isDense: true,
                                border: InputBorder.none,
                                contentPadding:
                                    EdgeInsets.symmetric(vertical: 6.h),
                                suffixIcon: IconButton(
                                  icon:
                                      const Icon(Icons.close_rounded, size: 16),
                                  onPressed: () {
                                    endCtrl.clear();
                                    activeIsStart.value = false;
                                    results.clear();
                                    endFocus.requestFocus();
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.l10n.safeRoute_swapStartEnd,
                        onPressed: () {
                          final tmp = startCtrl.text;
                          startCtrl.text = endCtrl.text;
                          endCtrl.text = tmp;
                          controller.swapLocations();
                        },
                        icon: const Icon(
                          Icons.swap_vert_rounded,
                          color: SafetyA4Colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 8.h),
                Obx(() {
                  final editingStart = activeIsStart.value;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (editingStart)
                        ListTile(
                          dense: true,
                          leading: Container(
                            width: 34.w,
                            height: 34.w,
                            decoration: BoxDecoration(
                              color: SafetyA4Colors.primarySoft,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: const Icon(
                              Icons.my_location_rounded,
                              size: 18,
                              color: SafetyA4Colors.primary,
                            ),
                          ),
                          title: Text(
                            context.l10n.safeRoute_useCurrentLocation,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(context.l10n.safeRoute_liveGps),
                          onTap: () async {
                            debounceTimer?.cancel();
                            searching.value = true;
                            final candidate = await controller
                                .resolveCurrentLocationCandidate();
                            searching.value = false;
                            if (candidate == null || !mounted) return;
                            final confirmed =
                                await _showLocationConfirmationSheet(
                              isStart: true,
                              locationName: candidate['name'].toString(),
                              fullAddress: candidate['address'].toString(),
                            );
                            if (!confirmed || !mounted) return;
                            await controller.setStartPlace(
                              candidate['address'].toString(),
                              (candidate['lat'] as num).toDouble(),
                              (candidate['lng'] as num).toDouble(),
                            );
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            controller.fitRouteBounds(isGroup: _isGroup);
                          },
                        ),
                      ListTile(
                        dense: true,
                        leading: Container(
                          width: 34.w,
                          height: 34.w,
                          decoration: BoxDecoration(
                            color: SafetyA4Colors.primarySoft,
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          child: const Icon(
                            Icons.add_location_alt_outlined,
                            size: 18,
                            color: SafetyA4Colors.primary,
                          ),
                        ),
                        title: Text(
                          context.l10n.safeRoute_selectOnMap,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          editingStart
                              ? context.l10n.safeRoute_moveMapDropStartPin
                              : context.l10n.safeRoute_moveMapDropEndPin,
                        ),
                        onTap: () {
                          debounceTimer?.cancel();
                          if (sheetCtx.mounted) {
                            Navigator.of(sheetCtx).pop();
                          }
                          controller.pickingEndOnMap.value = !editingStart;
                          controller.isPickingOnMap.value = true;
                        },
                      ),
                    ],
                  );
                }),
                const Divider(height: 1, color: SafetyA4Colors.divider),
                Obx(() {
                  if (searching.value) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        color: SafetyA4Colors.primary,
                      ),
                    );
                  }
                  if (results.isEmpty) {
                    return Padding(
                      padding: EdgeInsets.all(16.w),
                      child: Text(
                        context.l10n.safeRoute_searchBuildingHint,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: SafetyA4Colors.textSecondary,
                        ),
                      ),
                    );
                  }
                  return Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: results.length,
                      separatorBuilder: (_, __) => const Divider(
                          height: 1, color: SafetyA4Colors.divider),
                      itemBuilder: (_, idx) {
                        final item = results[idx];
                        return ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.location_on_outlined,
                            color: SafetyA4Colors.primary,
                          ),
                          title: Text(
                            (item['title'] ?? item['name'] ?? '').toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            (item['subtitle'] ?? '').toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                          onTap: () async {
                            debounceTimer?.cancel();
                            final editingStart = activeIsStart.value;
                            searching.value = true;
                            final candidate =
                                await controller.resolvePlaceCandidate(item);
                            searching.value = false;
                            if (candidate == null || !mounted) return;
                            final confirmed =
                                await _showLocationConfirmationSheet(
                              isStart: editingStart,
                              locationName: candidate['name'].toString(),
                              fullAddress: candidate['address'].toString(),
                            );
                            if (!confirmed || !mounted) return;
                            if (editingStart) {
                              await controller.setStartPlace(
                                candidate['address'].toString(),
                                (candidate['lat'] as num).toDouble(),
                                (candidate['lng'] as num).toDouble(),
                              );
                            } else {
                              await controller.setDestinationPlace(
                                candidate['address'].toString(),
                                (candidate['lat'] as num).toDouble(),
                                (candidate['lng'] as num).toDouble(),
                              );
                            }
                            if (sheetCtx.mounted) {
                              Navigator.of(sheetCtx).pop();
                            }
                            controller.fitRouteBounds(isGroup: _isGroup);
                          },
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    ).whenComplete(() {
      debounceTimer?.cancel();
    });
  }

  // ---------------------------------------------------------------------------
  // Shared Small UI Helpers
  // ---------------------------------------------------------------------------
  Widget _sheetSearchField({
    required TextEditingController ctrl,
    required String hint,
    required String query,
    required ValueChanged<String> onChanged,
    required VoidCallback onClear,
  }) {
    return TextField(
      controller: ctrl,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 19),
        suffixIcon: query.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              )
            : null,
        filled: true,
        fillColor: SafetyA4Colors.background,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: SafetyA4Colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: SafetyA4Colors.border),
        ),
      ),
    );
  }

  Widget _primarySheetBtn({
    required String label,
    required VoidCallback onTap,
    bool enabled = true,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 46.h.clamp(44.0, 50.0),
      child: ElevatedButton(
        onPressed: (enabled && !isLoading) ? onTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: SafetyA4Colors.primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: const Color(0xFFE2E0EC),
          disabledForegroundColor: const Color(0xFF7B778F),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: isLoading
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : Text(
                label,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 13.5.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  Widget _radioDot(bool selected) {
    return Container(
      width: 20.w,
      height: 20.w,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          width: selected ? 6 : 1.5,
        ),
      ),
    );
  }

  Widget _avatarBadge(String name, String? imageUrl) {
    final trimmed = imageUrl?.trim() ?? '';
    final validUrl = trimmed.isNotEmpty && trimmed.toLowerCase() != 'null'
        ? (trimmed.startsWith('http')
            ? trimmed
            : '${ConstRes.production}${trimmed.startsWith('/') ? trimmed.substring(1) : trimmed}')
        : null;
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    if (validUrl != null) {
      return ClipOval(
        child: Image.network(
          validUrl,
          width: 34.w,
          height: 34.w,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => CircleAvatar(
            radius: 17.w,
            backgroundColor: SafetyA4Colors.primarySoft,
            child: Text(
              letter,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.primary,
              ),
            ),
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: 17.w,
      backgroundColor: SafetyA4Colors.primarySoft,
      child: Text(
        letter,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: SafetyA4Colors.primary,
        ),
      ),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 82.w,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interMedium,
                fontSize: 12.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 12.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timePickerTile({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: SafetyA4Colors.background,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(color: SafetyA4Colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interRegular,
                fontSize: 10.5.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
