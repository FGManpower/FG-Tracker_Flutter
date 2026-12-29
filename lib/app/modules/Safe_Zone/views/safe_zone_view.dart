import 'dart:math';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeZoneView extends StatefulWidget {
  final SafeZoneModel? editingZone;

  const SafeZoneView({super.key, this.editingZone});

  @override
  State<SafeZoneView> createState() => _SafeZoneViewState();
}

class _SafeZoneViewState extends State<SafeZoneView> {
  final SafeZoneController controller = Get.put(SafeZoneController());
  final TextEditingController _zoneNameController = TextEditingController();
  final TextEditingController _groupSearchCtrl = TextEditingController();
  final TextEditingController _memberSearchCtrl = TextEditingController();

  /// 0 = Target, 1 = Location/Boundary, 2 = Schedule, 3 = Review, 4 = Zone is live
  int _currentStep = 0;

  /// Inside Step 0: 0 = Single/Group cards, 1 = Group (+ inline members) or Person picker
  int _targetSubStep = 0;

  bool _isGroup = false;
  bool _locationPicked = false;
  bool _isCameraMoving = false;
  bool _suppressNextCameraIdle = false;
  bool _isLocating = false;

  Future<void> _useCurrentLocationWithLoader() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      _suppressNextCameraIdle = true;
      await controller.useCurrentLocation(isGroup: _isGroup);
      if (mounted) setState(() => _locationPicked = true);
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final editing = widget.editingZone;
    if (editing != null) {
      _isGroup = editing.targetType == 'group';
      _zoneNameController.text = editing.name;
      _currentStep = 1;
      _locationPicked = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.prefillForEdit(editing);
      });
    }
  }

  @override
  void dispose() {
    _zoneNameController.dispose();
    _groupSearchCtrl.dispose();
    _memberSearchCtrl.dispose();
    super.dispose();
  }

  void _handleBack() {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_currentStep == 4) {
      Navigator.of(context).pop(true);
      return;
    }
    if (_currentStep == 3) {
      setState(() => _currentStep = 2);
      return;
    }
    if (_currentStep == 2) {
      setState(() => _currentStep = 1);
      return;
    }
    if (_currentStep == 1) {
      if (widget.editingZone != null) {
        Navigator.of(context).pop();
        return;
      }
      setState(() {
        _currentStep = 0;
        _targetSubStep = 1;
      });
      return;
    }
    // _currentStep == 0
    if (_targetSubStep > 0) {
      setState(() => _targetSubStep = 0);
      return;
    }
    Navigator.of(context).pop();
  }

  Future<void> _saveZone() async {
    final targetLabel = _isGroup
        ? controller.selectedGroup.value
        : controller.selectedIndividualMember.value;
    final defaultName =
        '${controller.locationName.value.split(',').first.trim()} - $targetLabel';
    final customName = _zoneNameController.text.trim().isNotEmpty
        ? _zoneNameController.text.trim()
        : defaultName;

    final ok = await controller.saveAndActivateSafeZone(
      isGroup: _isGroup,
      customName: customName,
      editingZoneId: widget.editingZone?.id,
    );
    if (ok && mounted) {
      if (widget.editingZone != null) {
        Get.back(result: true);
      } else {
        setState(() => _currentStep = 4);
      }
    }
  }

  String get _stepPillText {
    final stepNum = (_currentStep + 1).clamp(1, 4);
    final action = widget.editingZone != null
        ? context.l10n.safeZone_edit
        : context.l10n.safeZone_createTitle;
    return '$action · Step $stepNum/4';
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
            // Full-screen persistent Map (always visible behind every step)
            Positioned.fill(child: _buildFullScreenMap()),

            // Rapido-style fixed center pin when picking/panning Circle location on Step 2
            if (_currentStep == 1 && !controller.isPolygonMode.value)
              _buildRapidoCenterPin(),

            // Floating Map Controls (Zoom In, Zoom Out, My Location) on Step 2
            if (_currentStep == 1)
              Positioned(
                right: 14.w,
                bottom: _locationPicked ? 292.h : 232.h,
                child: _buildMapZoomControls(),
              ),

            // Top floating pill header (<  Create Safe Zone · Step X/4)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10.h,
              left: 16.w,
              right: 16.w,
              child: _buildTopPillHeader(),
            ),

            // Bottom Sheet for the active step
            Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildCurrentBottomSheet(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopPillHeader() {
    return Row(
      children: [
        Material(
          color: SafetyA4Colors.surface,
          shape: const CircleBorder(),
          elevation: 3,
          shadowColor: Colors.black.withValues(alpha: 0.14),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: _handleBack,
            child: SizedBox(
              width: 40.w,
              height: 40.w,
              child: Icon(
                Icons.chevron_left_rounded,
                size: 24.sp,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: SafetyA4Colors.surface,
              borderRadius: BorderRadius.circular(24.r),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Text(
              _stepPillText,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 13.sp.clamp(12.0, 14.5),
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ),
        ),
        SizedBox(width: 40.w),
      ],
    );
  }

  Widget _buildFullScreenMap() {
    return Obx(() {
      final isPoly = controller.isPolygonMode.value;
      final pos = controller.selectedLocation.value;
      final radius = controller.radiusFor(isGroup: _isGroup);
      final showZoneOverlay = _currentStep >= 1;

      final points = isPoly
          ? controller.polygonPoints.toList()
          : _calculateCirclePoints(pos, radius);

      final Set<Polygon> polygons = showZoneOverlay && points.length >= 3
          ? {
              Polygon(
                polygonId: PolygonId('zone_${isPoly}_$radius'),
                points: points,
                fillColor: SafetyA4Colors.primary.withValues(alpha: 0.18),
                strokeColor:
                    isPoly ? SafetyA4Colors.primary : Colors.transparent,
                strokeWidth: isPoly ? 2 : 0,
              ),
            }
          : {};

      final Set<Polyline> polylines =
          showZoneOverlay && !isPoly && points.isNotEmpty
              ? {
                  Polyline(
                    polylineId: PolylineId('dash_$radius'),
                    points: List<LatLng>.from(points)..add(points.first),
                    color: SafetyA4Colors.primary,
                    width: 2,
                    patterns: [PatternItem.dash(12), PatternItem.gap(8)],
                  ),
                }
              : {};

      final Set<Marker> markers = !showZoneOverlay
          ? {}
          : isPoly
              ? {
                  for (int i = 0; i < points.length; i++)
                    Marker(
                      markerId: MarkerId('pt_$i'),
                      position: points[i],
                      draggable: true,
                      infoWindow: InfoWindow(
                        title: context.l10n.safeZone_cornerDragTitle(i + 1),
                      ),
                      onDragEnd: (newPos) {
                        if (i < controller.polygonPoints.length) {
                          controller.polygonPoints[i] = newPos;
                        }
                      },
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                        BitmapDescriptor.hueViolet,
                      ),
                    ),
                }
              : {};

      return GoogleMap(
        key: ValueKey('map_first_zone_$_isGroup'),
        initialCameraPosition: CameraPosition(
          target: pos,
          zoom: controller.getZoomLevel(radius),
        ),
        padding: EdgeInsets.only(
          top: 68.h,
          bottom: _currentStep == 1 ? 260.h : 300.h,
        ),
        myLocationEnabled: controller.hasLocationPermission.value,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: false,
        compassEnabled: false,
        polygons: polygons,
        polylines: polylines,
        markers: markers,
        onMapCreated: (mapCtrl) {
          _suppressNextCameraIdle = true;
          controller.onMapCreated(mapCtrl, isGroup: _isGroup);
        },
        onCameraMoveStarted: () {
          if (_currentStep == 1 && !controller.isPolygonMode.value) {
            setState(() => _isCameraMoving = true);
          }
        },
        onCameraMove: (camPos) {
          if (_currentStep == 1 && !controller.isPolygonMode.value) {
            controller.selectedLocation.value = camPos.target;
          }
        },
        onCameraIdle: () {
          if (_isCameraMoving) {
            setState(() => _isCameraMoving = false);
          }
          if (_suppressNextCameraIdle) {
            _suppressNextCameraIdle = false;
            return;
          }
          if (_currentStep == 1 &&
              !controller.isPolygonMode.value &&
              _locationPicked) {
            controller
                .updateCenterFromCamera(controller.selectedLocation.value);
          }
        },
        onTap: (pt) {
          if (_currentStep != 1) return;
          if (controller.isPolygonMode.value) {
            controller.polygonPoints.add(pt);
          } else {
            _locationPicked = true;
            controller.selectMapTapLocation(pt, isGroup: _isGroup);
            setState(() {});
          }
        },
      );
    });
  }

  /// Rapido-style fixed center pin that lifts while panning and settles on idle.
  Widget _buildRapidoCenterPin() {
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.only(bottom: 192.h),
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
                    color: SafetyA4Colors.primary,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: SafetyA4Colors.primary.withValues(alpha: 0.35),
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
                    color: SafetyA4Colors.primaryDark,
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

  /// Floating map controls (Zoom In, Zoom Out, My Location) on the right side of the map.
  Widget _buildMapZoomControls() {
    return Container(
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _mapControlIconButton(
            icon: Icons.add_rounded,
            tooltip: 'Zoom in',
            onTap: () {
              _suppressNextCameraIdle = true;
              controller.zoomIn(isGroup: _isGroup);
            },
          ),
          Container(width: 28.w, height: 1, color: SafetyA4Colors.divider),
          _mapControlIconButton(
            icon: Icons.remove_rounded,
            tooltip: 'Zoom out',
            onTap: () {
              _suppressNextCameraIdle = true;
              controller.zoomOut(isGroup: _isGroup);
            },
          ),
          Container(width: 28.w, height: 1, color: SafetyA4Colors.divider),
          _mapControlIconButton(
            icon: Icons.my_location_rounded,
            tooltip: 'Current location',
            color: SafetyA4Colors.primary,
            isLoading: _isLocating,
            onTap: _useCurrentLocationWithLoader,
          ),
        ],
      ),
    );
  }

  Widget _mapControlIconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color color = SafetyA4Colors.textPrimary,
    bool isLoading = false,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(12.r),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 40.w,
            height: 40.w,
            child: isLoading
                ? Center(
                    child: SizedBox(
                      width: 16.w,
                      height: 16.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: SafetyA4Colors.primary,
                      ),
                    ),
                  )
                : Icon(icon, size: 20.sp, color: color),
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentBottomSheet() {
    switch (_currentStep) {
      case 0:
        return _buildStep1BottomSheet();
      case 1:
        return _buildStep2BottomSheet();
      case 2:
        return _buildStep3ScheduleSheet();
      case 3:
        return _buildStep4ReviewSheet();
      case 4:
        return _buildStep5LiveSheet();
      default:
        return const SizedBox.shrink();
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STEP 1/4: Target (Single vs Group -> Group Search -> Members / Person)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildStep1BottomSheet() {
    if (_targetSubStep == 0) {
      return _sheetContainer(
        key: const ValueKey('step1_who'),
        child: Obx(() {
          final cap = controller.maxGroupSeats.value;
          final used = controller.selectedGroupMemberIds.length;
          final seatLabel = cap != null && cap > 0
              ? 'Whole group or members · $used/$cap seats'
              : 'Whole group or select members';
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Who is this zone for?',
                style: _sheetTitleStyle(),
              ),
              SizedBox(height: 14.h),
              _radioChoiceCard(
                icon: Icons.person_outline_rounded,
                title: context.l10n.safeRoute_singleUser,
                subtitle: 'One person',
                selected: !_isGroup,
                onTap: () => setState(() => _isGroup = false),
              ),
              SizedBox(height: 10.h),
              _radioChoiceCard(
                icon: Icons.groups_outlined,
                title: context.l10n.safeRoute_group,
                subtitle: seatLabel,
                selected: _isGroup,
                onTap: () => setState(() => _isGroup = true),
              ),
              if (widget.editingZone == null &&
                  Get.isRegistered<SafetyDashboardController>()) ...[
                SizedBox(height: 10.h),
                Builder(
                  builder: (_) {
                    final quota = Get.find<SafetyDashboardController>()
                        .checkPlanQuota(
                      featureType: 'safe_zone',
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
              SizedBox(height: 16.h),
              _primaryButton(
                label: 'Continue',
                onPressed: () async {
                  if (widget.editingZone == null &&
                      Get.isRegistered<SafetyDashboardController>()) {
                    final quota = Get.find<SafetyDashboardController>()
                        .checkPlanQuota(
                      featureType: 'safe_zone',
                      planType: _isGroup ? 'group' : 'single',
                    );
                    if (quota.isBlocked) {
                      await SafeFeedbackDialog.showError(
                        'Plan Limit Reached',
                        quota.blockingReason ?? quota.summaryText,
                      );
                      if (!quota.hasEntitlement) {
                        Get.to(() => const SafePlansScreen(
                            initialFeatureType: 'safe_zone'));
                      }
                      return;
                    }
                  }
                  controller.clearTargetSearch();
                  _groupSearchCtrl.clear();
                  _memberSearchCtrl.clear();
                  setState(() => _targetSubStep = 1);
                },
              ),
            ],
          );
        }),
      );
    }

    if (_isGroup && _targetSubStep == 1) {
      return _buildGroupPickerSheet();
    }

    return _buildSingleUserPickerSheet();
  }

  /// Unified Group + Inline Members sheet (no separate screen for group members).
  Widget _buildGroupPickerSheet() {
    return _sheetContainer(
      key: const ValueKey('step1_group_picker'),
      maxHeightFactor: 0.78,
      child: Obx(() {
        final groups = controller.filteredGroups;
        final selectedGroupId = controller.selectedGroupId.value;
        final selectedGroupName = controller.selectedGroup.value;
        final members = controller.filteredGroupMembers;
        final totalCount = controller.membersForSelectedGroup.length;
        final selectedCount = controller.selectedGroupMemberIds.length;
        final allSelected = controller.isAllGroupMembersSelected;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Choose a group', style: _sheetTitleStyle()),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetRefreshButton(
                      isLoading: controller.isLoadingTargets.value,
                      onTap: controller.loadMonitorTargets,
                    ),
                    SizedBox(width: 10.w),
                    _textAction('Back', () => setState(() => _targetSubStep = 0)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 10.h),
            _sheetSearchInput(
              controller: _groupSearchCtrl,
              hint: 'Search groups...',
              onChanged: (v) => controller.groupSearchQuery.value = v,
              onClear: () {
                _groupSearchCtrl.clear();
                controller.groupSearchQuery.value = '';
              },
            ),
            SizedBox(height: 10.h),
            Flexible(
              child: controller.isLoadingTargets.value
                  ? const Center(child: CircularProgressIndicator())
                  : controller.targetsError.value != null
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _emptyInline(
                              'Failed to load groups: ${controller.targetsError.value}',
                            ),
                            TextButton.icon(
                              onPressed: controller.loadMonitorTargets,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Retry'),
                            ),
                          ],
                        )
                      : groups.isEmpty
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _emptyInline('No matching groups found'),
                                TextButton.icon(
                                  onPressed: controller.loadMonitorTargets,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('Refresh'),
                                ),
                              ],
                            )
                          : RefreshIndicator(
                              color: SafetyA4Colors.primary,
                              onRefresh: controller.loadMonitorTargets,
                              child: ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                shrinkWrap: true,
                                itemCount: groups.length,
                              separatorBuilder: (_, __) =>
                                  SizedBox(height: 8.h),
                              itemBuilder: (_, i) {
                                final g = groups[i];
                                final selected = selectedGroupId == g.id;
                                final count = controller.groupMemberCount(g.id);
                                final displayName = g.groupName
                                        .trim()
                                        .isNotEmpty
                                    ? g.groupName.trim()
                                    : (selectedGroupName.trim().isNotEmpty &&
                                            selected
                                        ? selectedGroupName.trim()
                                        : 'Group #${g.id}');

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _targetOptionTile(
                                      title: displayName,
                                      subtitle:
                                          '$count ${count == 1 ? 'member' : 'members'}${selected ? ' · $selectedCount selected' : ''}',
                                      imageUrl: g.groupProfile,
                                      selected: selected,
                                      isCheckbox: false,
                                      onTap: () {
                                        controller.selectGroup(g);
                                        _memberSearchCtrl.clear();
                                        controller.memberSearchQuery.value = '';
                                      },
                                    ),
                                    if (selected) ...[
                                      Container(
                                        margin: EdgeInsets.only(top: 6.h),
                                        padding: EdgeInsets.all(12.w),
                                        decoration: BoxDecoration(
                                          color: SafetyA4Colors.infoTileBg,
                                          borderRadius:
                                              BorderRadius.circular(14.r),
                                          border: Border.all(
                                            color: SafetyA4Colors.plansBorder,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    '$displayName · Members',
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize: 13.sp.clamp(
                                                            12.0,
                                                            14.5,
                                                          ),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: SafetyA4Colors
                                                          .textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                SizedBox(width: 8.w),
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 9.w,
                                                    vertical: 3.h,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: SafetyA4Colors
                                                        .primarySoft,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      12.r,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    '$selectedCount selected',
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize: 11.sp.clamp(
                                                            10.0,
                                                            12.0,
                                                          ),
                                                      color: SafetyA4Colors
                                                          .primaryDark,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: 8.h),
                                            _sheetSearchInput(
                                              controller: _memberSearchCtrl,
                                              hint:
                                                  'Search members by name or phone...',
                                              onChanged: (v) => controller
                                                  .memberSearchQuery.value = v,
                                              onClear: () {
                                                _memberSearchCtrl.clear();
                                                controller.memberSearchQuery
                                                    .value = '';
                                              },
                                            ),
                                            SizedBox(height: 6.h),
                                            InkWell(
                                              onTap: controller
                                                  .toggleSelectAllGroupMembers,
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                              child: Padding(
                                                padding: EdgeInsets.symmetric(
                                                  vertical: 6.h,
                                                  horizontal: 4.w,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      allSelected
                                                          ? Icons
                                                              .check_box_rounded
                                                          : Icons
                                                              .check_box_outline_blank_rounded,
                                                      color: allSelected
                                                          ? SafetyA4Colors
                                                              .primary
                                                          : SafetyA4Colors
                                                              .chevronMuted,
                                                      size: 20.sp,
                                                    ),
                                                    SizedBox(width: 8.w),
                                                    Text(
                                                      'Select all ($totalCount)',
                                                      style: TextStyle(
                                                        fontFamily: FontFamily
                                                            .interMedium,
                                                        fontSize: 13.sp.clamp(
                                                              12.0,
                                                              14.0,
                                                            ),
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: SafetyA4Colors
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            SizedBox(height: 6.h),
                                            if (members.isEmpty)
                                              _emptyInline(
                                                'No members in this group',
                                              )
                                            else
                                              ListView.separated(
                                                shrinkWrap: true,
                                                physics:
                                                    const NeverScrollableScrollPhysics(),
                                                itemCount: members.length,
                                                separatorBuilder: (_, __) =>
                                                    SizedBox(height: 8.h),
                                                itemBuilder: (_, idx) {
                                                  final m = members[idx];
                                                  final checked = controller
                                                      .selectedGroupMemberIds
                                                      .contains(m.userId);
                                                  return Obx(() {
                                                    ContactNameResolver
                                                        .instance.version.value;
                                                    return _targetOptionTile(
                                                      title: ContactNameResolver
                                                          .instance
                                                          .resolve(
                                                        phone: m.mobileNo,
                                                        dbName: m.name,
                                                      ),
                                                      subtitle: m.locationSharing
                                                          ? m.mobileNo
                                                          : 'Private mode · location off',
                                                      subtitleWarning:
                                                          !m.locationSharing,
                                                    imageUrl: m.profileImage,
                                                    selected: checked,
                                                    isCheckbox: true,
                                                    onTap: () => controller
                                                        .toggleGroupMember(
                                                      m.userId,
                                                    ),
                                                  );
                                                });
                                                },
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              },
                            ),
                          ),
            ),
            SizedBox(height: 14.h),
            _primaryButton(
              label: selectedGroupId == null
                  ? 'Select a group'
                  : (selectedCount > 0
                      ? 'Continue · $selectedCount ${selectedCount == 1 ? 'member' : 'members'}'
                      : 'Select at least 1 member'),
              onPressed: (selectedGroupId != null && selectedCount > 0)
                  ? () => setState(() => _currentStep = 1)
                  : null,
            ),
          ],
        );
      }),
    );
  }

  Widget _buildSingleUserPickerSheet() {
    return _sheetContainer(
      key: const ValueKey('step1_single_picker'),
      maxHeightFactor: 0.65,
      child: Obx(() {
        final members = controller.filteredIndividualMembers;
        final selectedName = controller.selectedIndividualMember.value;
        final hasSelection = controller.selectedTargetUserId.value != null;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Choose a person', style: _sheetTitleStyle()),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _sheetRefreshButton(
                      isLoading: controller.isLoadingTargets.value,
                      onTap: controller.loadMonitorTargets,
                    ),
                    SizedBox(width: 10.w),
                    _textAction('Back', () => setState(() => _targetSubStep = 0)),
                  ],
                ),
              ],
            ),
            SizedBox(height: 12.h),
            _sheetSearchInput(
              controller: _memberSearchCtrl,
              hint: 'Search contacts by name or phone...',
              onChanged: (v) => controller.memberSearchQuery.value = v,
              onClear: () {
                _memberSearchCtrl.clear();
                controller.memberSearchQuery.value = '';
              },
            ),
            SizedBox(height: 10.h),
            Flexible(
              child: controller.isLoadingTargets.value
                  ? const Center(child: CircularProgressIndicator())
                  : members.isEmpty
                      ? _emptyInline('No matching contacts found')
                      : RefreshIndicator(
                          color: SafetyA4Colors.primary,
                          onRefresh: controller.loadMonitorTargets,
                          child: ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            shrinkWrap: true,
                            itemCount: members.length,
                            separatorBuilder: (_, __) => SizedBox(height: 8.h),
                            itemBuilder: (_, i) {
                              final m = members[i];
                              final selected =
                                  controller.selectedTargetUserId.value ==
                                      m.userId;
                              return Obx(() {
                                ContactNameResolver.instance.version.value;
                                return _targetOptionTile(
                                  title: ContactNameResolver.instance.resolve(
                                    phone: m.mobileNo,
                                    dbName: m.name,
                                  ),
                                  subtitle: m.locationSharing
                                      ? m.mobileNo
                                      : 'Private mode · location off',
                                  subtitleWarning: !m.locationSharing,
                                  imageUrl: m.profileImage,
                                  selected: selected,
                                  isCheckbox: false,
                                  onTap: () => controller.selectMember(m),
                                );
                              });
                            },
                          ),
                        ),
            ),
            SizedBox(height: 14.h),
            _primaryButton(
              label:
                  hasSelection ? 'Continue · $selectedName' : 'Select a person',
              onPressed:
                  hasSelection ? () => setState(() => _currentStep = 1) : null,
            ),
          ],
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STEP 2/4: Location & Boundary (Blank -> Rapido Search -> Circle / Polygon)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildStep2BottomSheet() {
    if (!_locationPicked) {
      return _sheetContainer(
        key: const ValueKey('step2_blank'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Where is the zone?', style: _sheetTitleStyle()),
            SizedBox(height: 12.h),
            InkWell(
              onTap: _openRapidoPlaceSearchSheet,
              borderRadius: BorderRadius.circular(14.r),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 13.h),
                decoration: BoxDecoration(
                  color: SafetyA4Colors.listTileBg,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(color: SafetyA4Colors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      size: 20.sp,
                      color: SafetyA4Colors.textSecondary,
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      'Search building, landmark, area...',
                      style: TextStyle(
                        fontFamily: FontFamily.interRegular,
                        fontSize: 13.sp.clamp(12.0, 14.0),
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: _quickChipButton(
                    icon: Icons.my_location_rounded,
                    label: _isLocating ? 'Locating...' : 'Current',
                    onTap: _useCurrentLocationWithLoader,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: _quickChipButton(
                    icon: Icons.add_location_alt_outlined,
                    label: '+ Tap on map',
                    onTap: () {
                      setState(() => _locationPicked = true);
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            _primaryButton(
              label: 'Set location',
              onPressed: () => setState(() => _locationPicked = true),
            ),
          ],
        ),
      );
    }

    return _sheetContainer(
      key: const ValueKey('step2_configure'),
      child: Obx(() {
        final isPoly = controller.isPolygonMode.value;
        final radiusIdx = _isGroup
            ? controller.groupRadiusIndex.value
            : controller.individualRadiusIndex.value;
        final currentRadius = controller.radiusFor(isGroup: _isGroup);
        final placeTitle = controller.isResolvingPinAddress.value
            ? 'Updating address...'
            : controller.locationName.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!isPoly && controller.isResolvingPinAddress.value) ...[
                  SizedBox(
                    width: 14.w,
                    height: 14.w,
                    child: const CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                  SizedBox(width: 8.w),
                ],
                Expanded(
                  child: Text(
                    isPoly ? 'Draw the zone' : placeTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _sheetTitleStyle(),
                  ),
                ),
                SizedBox(width: 8.w),
                if (isPoly)
                  Row(
                    children: [
                      _textAction('Undo', () {
                        if (controller.polygonPoints.isNotEmpty) {
                          controller.polygonPoints.removeLast();
                        }
                      }),
                      Text(
                        ' · ',
                        style: TextStyle(color: SafetyA4Colors.textSecondary),
                      ),
                      _textAction(
                        'Clear',
                        () => controller.polygonPoints.clear(),
                      ),
                    ],
                  )
                else
                  _textAction('Change', _openRapidoPlaceSearchSheet),
              ],
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                _modePill(
                  icon: Icons.radio_button_checked_rounded,
                  label: 'Circle',
                  active: !isPoly,
                  onTap: () => controller.isPolygonMode.value = false,
                ),
                SizedBox(width: 8.w),
                _modePill(
                  icon: Icons.pentagon_outlined,
                  label: 'Polygon',
                  active: isPoly,
                  onTap: () => controller.isPolygonMode.value = true,
                ),
                SizedBox(width: 8.w),
                _modePill(
                  icon: Icons.my_location_rounded,
                  label: _isLocating ? 'Locating...' : 'Current',
                  active: false,
                  onTap: _useCurrentLocationWithLoader,
                ),
              ],
            ),
            SizedBox(height: 14.h),
            if (!isPoly) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Zone radius · drag map to move pin',
                    style: TextStyle(
                      fontFamily: FontFamily.interMedium,
                      fontSize: 12.sp.clamp(11.0, 13.0),
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                  Text(
                    controller.formatRadius(currentRadius),
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 12.sp.clamp(11.0, 13.5),
                      color: SafetyA4Colors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: SafetyA4Colors.primary,
                  inactiveTrackColor: SafetyA4Colors.primarySoft,
                  thumbColor: SafetyA4Colors.primary,
                  overlayColor: SafetyA4Colors.primary.withValues(alpha: 0.14),
                ),
                child: Slider(
                  value: radiusIdx.toDouble(),
                  min: 0,
                  max: (controller.radiusOptions.length - 1).toDouble(),
                  divisions: controller.radiusOptions.length - 1,
                  onChanged: (val) =>
                      controller.onSliderChanged(val, isGroup: _isGroup),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('50 m',
                      style: TextStyle(
                          fontSize: 10, color: SafetyA4Colors.textSecondary)),
                  Text('250 m',
                      style: TextStyle(
                          fontSize: 10, color: SafetyA4Colors.textSecondary)),
                  Text('500 m',
                      style: TextStyle(
                          fontSize: 10, color: SafetyA4Colors.textSecondary)),
                  Text('1 km',
                      style: TextStyle(
                          fontSize: 10, color: SafetyA4Colors.textSecondary)),
                  Text('5 km',
                      style: TextStyle(
                          fontSize: 10, color: SafetyA4Colors.textSecondary)),
                ],
              ),
            ] else ...[
              Text(
                '${controller.polygonPoints.length} points · tap map to add, drag corners to adjust',
                style: TextStyle(
                  fontFamily: FontFamily.interMedium,
                  fontSize: 12.sp.clamp(11.0, 13.0),
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
            ],
            SizedBox(height: 16.h),
            _primaryButton(
              label: 'Continue',
              onPressed: () {
                if (isPoly && controller.polygonPoints.length < 3) {
                  SafeFeedbackDialog.showError(
                    context.l10n.safeZone_polygonIncompleteTitle,
                    context.l10n.safeZone_polygonIncompleteMessage,
                  );
                  return;
                }
                setState(() => _currentStep = 2);
              },
            ),
          ],
        );
      }),
    );
  }

  /// Rapido-style full-height search bottom sheet supporting buildings, landmarks, areas & pincodes.
  void _openRapidoPlaceSearchSheet() {
    controller.searchController.clear();
    controller.suggestions.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.55,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, scrollCtrl) {
            return Material(
              color: SafetyA4Colors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38.w,
                        height: 4.h,
                        decoration: BoxDecoration(
                          color: SafetyA4Colors.dragHandle,
                          borderRadius: BorderRadius.circular(2.r),
                        ),
                      ),
                    ),
                    SizedBox(height: 12.h),
                    TextField(
                      controller: controller.searchController,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (val) =>
                          controller.fetchAutocompleteSuggestions(
                        val,
                        force: true,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search building, society, landmark, area...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: SafetyA4Colors.primary,
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          onPressed: () {
                            if (controller.searchController.text.isEmpty) {
                              Navigator.of(ctx).pop();
                            } else {
                              controller.clearSearch();
                            }
                          },
                        ),
                        filled: true,
                        fillColor: SafetyA4Colors.listTileBg,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14.r),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    ListTile(
                      contentPadding: EdgeInsets.symmetric(horizontal: 6.w),
                      leading: Container(
                        width: 36.w,
                        height: 36.w,
                        decoration: const BoxDecoration(
                          color: SafetyA4Colors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.my_location_rounded,
                          size: 18.sp,
                          color: SafetyA4Colors.primary,
                        ),
                      ),
                      title: Text(
                        'Use current location',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 13.5.sp.clamp(12.5, 15.0),
                          fontWeight: FontWeight.w700,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Live GPS',
                        style: TextStyle(
                          fontFamily: FontFamily.interRegular,
                          fontSize: 11.5.sp.clamp(10.5, 12.5),
                          color: SafetyA4Colors.textSecondary,
                        ),
                      ),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        await controller.useCurrentLocation(isGroup: _isGroup);
                        if (mounted) setState(() => _locationPicked = true);
                      },
                    ),
                    const Divider(height: 1, color: SafetyA4Colors.divider),
                    Expanded(
                      child: Obx(() {
                        if (controller.isSearching.value) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        final list = controller.suggestions;
                        final recents = controller.recentPlaces;

                        if (controller.searchQuery.value.trim().length < 2) {
                          if (recents.isEmpty) {
                            return _emptyInline(
                              'Type a building, society, landmark, or area',
                            );
                          }
                          return ListView.separated(
                            controller: scrollCtrl,
                            itemCount: recents.length + 1,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              color: SafetyA4Colors.divider,
                            ),
                            itemBuilder: (_, idx) {
                              if (idx == 0) {
                                return Padding(
                                  padding:
                                      EdgeInsets.only(top: 10.h, bottom: 4.h),
                                  child: Text(
                                    'RECENT',
                                    style: TextStyle(
                                      fontFamily: FontFamily.interBold,
                                      fontSize: 11.sp,
                                      color: SafetyA4Colors.textSecondary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                );
                              }
                              final item = recents[idx - 1];
                              return _placeResultTile(
                                item: item,
                                isRecent: true,
                                onTap: () async {
                                  Navigator.of(ctx).pop();
                                  _suppressNextCameraIdle = true;
                                  await controller.selectSuggestion(
                                    item,
                                    isGroup: _isGroup,
                                  );
                                  if (mounted) {
                                    setState(() => _locationPicked = true);
                                  }
                                },
                              );
                            },
                          );
                        }

                        if (list.isEmpty) {
                          return _emptyInline(
                            'No places found. Try a nearby landmark or area.',
                          );
                        }

                        return ListView.separated(
                          controller: scrollCtrl,
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const Divider(
                            height: 1,
                            color: SafetyA4Colors.divider,
                          ),
                          itemBuilder: (_, idx) {
                            final item = list[idx];
                            return _placeResultTile(
                              item: item,
                              isRecent: false,
                              onTap: () async {
                                Navigator.of(ctx).pop();
                                _suppressNextCameraIdle = true;
                                await controller.selectSuggestion(
                                  item,
                                  isGroup: _isGroup,
                                );
                                if (mounted) {
                                  setState(() => _locationPicked = true);
                                }
                              },
                            );
                          },
                        );
                      }),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _placeResultTile({
    required PlaceSuggestion item,
    required bool isRecent,
    required VoidCallback onTap,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
      leading: Container(
        width: 34.w,
        height: 34.w,
        decoration: BoxDecoration(
          color: SafetyA4Colors.listTileBg,
          shape: BoxShape.circle,
        ),
        child: Icon(
          isRecent ? Icons.history_rounded : Icons.location_on_outlined,
          size: 18.sp,
          color: SafetyA4Colors.textSecondary,
        ),
      ),
      title: Text(
        item.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: FontFamily.interBold,
          fontSize: 13.5.sp.clamp(12.5, 14.5),
          fontWeight: FontWeight.w600,
          color: SafetyA4Colors.textPrimary,
        ),
      ),
      subtitle: item.subtitle.isNotEmpty
          ? Text(
              item.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: FontFamily.interRegular,
                fontSize: 11.5.sp.clamp(10.5, 12.5),
                color: SafetyA4Colors.textSecondary,
              ),
            )
          : null,
      onTap: onTap,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STEP 3/4: Schedule
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildStep3ScheduleSheet() {
    const dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return _sheetContainer(
      key: const ValueKey('step3_schedule'),
      child: Obx(() {
        final enabled = controller.scheduleEnabled.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('When is it active?', style: _sheetTitleStyle()),
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: SafetyA4Colors.infoTileBg,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active hours only',
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 13.5.sp.clamp(12.5, 14.5),
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        Text(
                          'Zone active 24/7',
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 11.5.sp.clamp(10.5, 12.5),
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Switch(
                  //   value: enabled,
                  //   activeThumbColor: SafetyA4Colors.primary,
                  //   onChanged: (v) => controller.scheduleEnabled.value = v,
                  // ),
                ],
              ),
            ),
            if (enabled) ...[
              SizedBox(height: 12.h),
              Row(
                children: [
                  Expanded(
                    child: _timePickerBox(
                      label: 'Start',
                      value: controller.startTime.value,
                      onTap: () => _pickTime(isStart: true),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: _timePickerBox(
                      label: 'End',
                      value: controller.endTime.value,
                      onTap: () => _pickTime(isStart: false),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(7, (idx) {
                  final dayNum = idx + 1; // 1=Mon .. 7=Sun
                  final selected = controller.activeDays.contains(dayNum);
                  return GestureDetector(
                    onTap: () {
                      if (selected) {
                        if (controller.activeDays.length > 1) {
                          controller.activeDays.remove(dayNum);
                        }
                      } else {
                        controller.activeDays.add(dayNum);
                        controller.activeDays.sort();
                      }
                    },
                    child: Container(
                      width: 36.w,
                      height: 36.w,
                      decoration: BoxDecoration(
                        color: selected
                            ? SafetyA4Colors.primary
                            : SafetyA4Colors.listTileBg,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        dayLetters[idx],
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 12.sp,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? Colors.white
                              : SafetyA4Colors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              SizedBox(height: 10.h),
              Text(
                '${_formatDaysSummary(controller.activeDays)} · ${controller.startTime.value}–${controller.endTime.value}',
                style: TextStyle(
                  fontFamily: FontFamily.interMedium,
                  fontSize: 12.sp,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
            ],
            SizedBox(height: 16.h),
            _primaryButton(
              label: 'Continue',
              onPressed: () => setState(() => _currentStep = 3),
            ),
          ],
        );
      }),
    );
  }

  Future<void> _pickTime({required bool isStart}) async {
    final currentStr =
        isStart ? controller.startTime.value : controller.endTime.value;
    final parts = currentStr.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts.first) ?? 9,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      final formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      if (isStart) {
        controller.startTime.value = formatted;
      } else {
        controller.endTime.value = formatted;
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STEP 4/4: Review & Create
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildStep4ReviewSheet() {
    return _sheetContainer(
      key: const ValueKey('step4_review'),
      child: Obx(() {
        final targetText = _isGroup
            ? '${controller.selectedGroup.value} · ${controller.selectedGroupMemberIds.length}'
            : controller.selectedIndividualMember.value;
        final boundaryText = controller.isPolygonMode.value
            ? 'Polygon · ${controller.polygonPoints.length} pts'
            : 'Circle · ${controller.formatRadius(controller.radiusFor(isGroup: _isGroup))}';
        final scheduleText = controller.scheduleEnabled.value
            ? '${_formatDaysSummary(controller.activeDays)} · ${controller.startTime.value}–${controller.endTime.value}'
            : 'Active 24/7';
        final alertInterval = controller.notificationTimerMinutes.value;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Review', style: _sheetTitleStyle()),
            SizedBox(height: 10.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: SafetyA4Colors.infoTileBg,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.border),
              ),
              child: Column(
                children: [
                  _reviewRow('Target', targetText),
                  _reviewRow('Location', controller.locationName.value),
                  _reviewRow('Boundary', boundaryText),
                  _reviewRow('Schedule', scheduleText),
                  _reviewRow(
                    'Alert',
                    'Every $alertInterval min when member exits',
                    isLast: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.h),
            Text(
              'Zone name (optional)',
              style: TextStyle(
                fontFamily: FontFamily.interMedium,
                fontSize: 12.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(height: 6.h),
            TextField(
              controller: _zoneNameController,
              decoration: InputDecoration(
                hintText: controller.locationName.value.split(',').first.trim(),
                filled: true,
                fillColor: SafetyA4Colors.listTileBg,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 14.w,
                  vertical: 11.h,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Alert every',
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 13.sp,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                DropdownButton<int>(
                  value: alertInterval,
                  underline: const SizedBox.shrink(),
                  items: controller.notificationTimerOptions
                      .map(
                        (m) => DropdownMenuItem(
                          value: m,
                          child: Text(
                            '$m min',
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 13.sp,
                              color: SafetyA4Colors.primary,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null)
                      controller.notificationTimerMinutes.value = v;
                  },
                ),
              ],
            ),
            SizedBox(height: 12.h),
            _primaryButton(
              label: controller.isSaving.value
                  ? 'Saving...'
                  : (widget.editingZone != null
                      ? 'Save Changes'
                      : 'Create Safe Zone'),
              isLoading: controller.isSaving.value,
              onPressed: controller.isSaving.value ? null : _saveZone,
            ),
          ],
        );
      }),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // STEP 5: Zone is live confirmation
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildStep5LiveSheet() {
    final targetSummary = _isGroup
        ? '${controller.selectedGroupMemberIds.length} members'
        : controller.selectedIndividualMember.value;
    final schedSummary = controller.scheduleEnabled.value
        ? '${_formatDaysSummary(controller.activeDays)} ${controller.startTime.value}–${controller.endTime.value}'
        : 'Active 24/7';

    return _sheetContainer(
      key: const ValueKey('step5_live'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 40.w,
                height: 40.w,
                decoration: const BoxDecoration(
                  color: SafetyA4Colors.success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check_rounded, color: Colors.white),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Zone is live', style: _sheetTitleStyle()),
                    SizedBox(height: 2.h),
                    Text(
                      '$targetSummary · $schedSummary',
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
          SizedBox(height: 16.h),
          _primaryButton(
            label: 'Done',
            onPressed: () => Get.back(result: true),
          ),
          SizedBox(height: 10.h),
          SizedBox(
            width: double.infinity,
            height: 44.h,
            child: OutlinedButton(
              onPressed: () {
                _zoneNameController.clear();
                _groupSearchCtrl.clear();
                _memberSearchCtrl.clear();
                controller.resetForNewZone();
                setState(() {
                  _currentStep = 0;
                  _targetSubStep = 0;
                  _locationPicked = false;
                });
              },
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: SafetyA4Colors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: Text(
                'Create another',
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Shared Bottom Sheet & Tile Primitives
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _sheetContainer({
    required Key key,
    required Widget child,
    double? maxHeightFactor,
  }) {
    final maxH = maxHeightFactor != null
        ? MediaQuery.of(context).size.height * maxHeightFactor
        : null;
    return Container(
      key: key,
      width: double.infinity,
      constraints: maxH != null ? BoxConstraints(maxHeight: maxH) : null,
      padding: EdgeInsets.fromLTRB(
        18.w,
        16.h,
        18.w,
        MediaQuery.of(context).padding.bottom + 16.h,
      ),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: child,
    );
  }

  TextStyle _sheetTitleStyle() => TextStyle(
        fontFamily: FontFamily.interBold,
        fontSize: 16.sp.clamp(15.0, 18.0),
        fontWeight: FontWeight.w700,
        color: SafetyA4Colors.textPrimary,
      );

  Widget _textAction(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        label,
        style: TextStyle(
          fontFamily: FontFamily.interBold,
          fontSize: 13.sp.clamp(12.0, 14.0),
          fontWeight: FontWeight.w700,
          color: SafetyA4Colors.primary,
        ),
      ),
    );
  }

  Widget _sheetRefreshButton({
    required bool isLoading,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(10.r),
      child: Padding(
        padding: EdgeInsets.all(4.w),
        child: isLoading
            ? SizedBox(
                width: 16.w,
                height: 16.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SafetyA4Colors.primary,
                ),
              )
            : Icon(
                Icons.refresh_rounded,
                size: 19.sp,
                color: SafetyA4Colors.primary,
              ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 46.h,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: SafetyA4Colors.primary,
          disabledBackgroundColor: SafetyA4Colors.primarySoft,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isLoading) ...[
              SizedBox(
                width: 16.w,
                height: 16.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 8.w),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 14.sp.clamp(13.0, 15.0),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _radioChoiceCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: selected
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.listTileBg,
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : SafetyA4Colors.textSecondary,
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
                      fontSize: 14.sp.clamp(13.0, 15.0),
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 12.sp.clamp(11.0, 13.0),
                      color: SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected
                  ? SafetyA4Colors.primary
                  : SafetyA4Colors.chevronMuted,
              size: 22.sp,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sheetSearchInput({
    required TextEditingController controller,
    required String hint,
    required ValueChanged<String> onChanged,
    required VoidCallback onClear,
  }) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 20,
          color: SafetyA4Colors.textSecondary,
        ),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: onClear,
              )
            : null,
        filled: true,
        fillColor: SafetyA4Colors.listTileBg,
        contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _targetOptionTile({
    required String title,
    required String subtitle,
    String? imageUrl,
    bool subtitleWarning = false,
    required bool selected,
    required bool isCheckbox,
    required VoidCallback onTap,
  }) {
    final initials = title.trim().isNotEmpty
        ? title.trim().substring(0, min(2, title.trim().length)).toUpperCase()
        : '?';
    final hasValidImage = imageUrl != null &&
        imageUrl.trim().isNotEmpty &&
        imageUrl.trim().toLowerCase() != 'null';
    final fullUrl = hasValidImage
        ? (imageUrl.startsWith('http')
            ? imageUrl
            : '${ConstRes.aImageBaseUrl}$imageUrl')
        : null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Row(
          children: [
            if (isCheckbox) ...[
              Icon(
                selected
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: selected
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.chevronMuted,
                size: 21.sp,
              ),
              SizedBox(width: 10.w),
            ],
            CircleAvatar(
              radius: 17.r,
              backgroundColor: SafetyA4Colors.listTileBg,
              backgroundImage: fullUrl != null ? NetworkImage(fullUrl) : null,
              child: fullUrl == null
                  ? Text(
                      initials,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 11.sp,
                        color: SafetyA4Colors.primaryDark,
                      ),
                    )
                  : null,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp.clamp(12.5, 14.5),
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 11.5.sp.clamp(10.5, 12.5),
                      color: subtitleWarning
                          ? SafetyA4Colors.danger
                          : SafetyA4Colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (!isCheckbox)
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.chevronMuted,
                size: 20.sp,
              ),
          ],
        ),
      ),
    );
  }

  Widget _quickChipButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: SafetyA4Colors.listTileBg,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 17.sp, color: SafetyA4Colors.primary),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w600,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modePill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          decoration: BoxDecoration(
            color:
                active ? SafetyA4Colors.primarySoft : SafetyA4Colors.listTileBg,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: active ? SafetyA4Colors.primary : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15.sp,
                color: active
                    ? SafetyA4Colors.primary
                    : SafetyA4Colors.textSecondary,
              ),
              SizedBox(width: 5.w),
              Text(
                label,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: active
                      ? SafetyA4Colors.primaryDark
                      : SafetyA4Colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _reviewRow(String label, String value, {bool isLast = false}) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 78.w,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interRegular,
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
                fontSize: 12.5.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _timePickerBox({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: SafetyA4Colors.listTileBg,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interRegular,
                fontSize: 11.sp,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 15.sp,
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyInline(String message) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 24.h),
      child: Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: FontFamily.interRegular,
            fontSize: 13.sp,
            color: SafetyA4Colors.textSecondary,
          ),
        ),
      ),
    );
  }

  String _formatDaysSummary(List<int> days) {
    if (days.length == 7) return 'Every day';
    if (days.length == 5 &&
        days.contains(1) &&
        days.contains(2) &&
        days.contains(3) &&
        days.contains(4) &&
        days.contains(5)) {
      return 'Mon–Fri';
    }
    const names = {
      1: 'Mon',
      2: 'Tue',
      3: 'Wed',
      4: 'Thu',
      5: 'Fri',
      6: 'Sat',
      7: 'Sun',
    };
    return days
        .map((d) => names[d] ?? '')
        .where((s) => s.isNotEmpty)
        .join(', ');
  }

  List<LatLng> _calculateCirclePoints(LatLng center, double radiusMeters) {
    const int steps = 48;
    const double earthRadius = 6371000.0;
    final double latRad = center.latitude * pi / 180.0;
    final double dLat = radiusMeters / earthRadius;
    final double dLng = radiusMeters / (earthRadius * cos(latRad));

    return List.generate(steps, (i) {
      final double theta = (2 * pi * i) / steps;
      final double lat = center.latitude + (dLat * sin(theta)) * 180.0 / pi;
      final double lng = center.longitude + (dLng * cos(theta)) * 180.0 / pi;
      return LatLng(lat, lng);
    });
  }
}
