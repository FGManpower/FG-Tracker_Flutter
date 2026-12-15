import 'dart:math';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeZoneView extends StatefulWidget {
  final SafeZoneModel? editingZone;

  const SafeZoneView({Key? key, this.editingZone}) : super(key: key);

  @override
  State<SafeZoneView> createState() => _SafeZoneViewState();
}

class _SafeZoneViewState extends State<SafeZoneView> {
  final SafeZoneController controller = Get.put(SafeZoneController());
  final TextEditingController _zoneNameController = TextEditingController();
  int _currentStep = 0;
  bool _isGroup = false;
  bool _isZonePanelExpanded = true;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingZone;
    if (editing != null) {
      _isGroup = editing.targetType == 'group';
      _zoneNameController.text = editing.name;
      _currentStep = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.prefillForEdit(editing);
      });
    }
  }

  @override
  void dispose() {
    _zoneNameController.dispose();
    super.dispose();
  }

  bool _canProceed() {
    switch (_currentStep) {
      case 0:
        if (_isGroup) {
          return controller.selectedGroupId.value != null &&
              controller.selectedGroupMemberIds.isNotEmpty;
        }
        return controller.selectedTargetUserId.value != null;
      case 1:
        if (controller.isPolygonMode.value) {
          return controller.polygonPoints.length >= 3;
        }
        return true;
      default:
        return true;
    }
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_isGroup && controller.selectedGroupId.value == null) {
        SafeFeedbackDialog.showError(context.l10n.safeRoute_selectGroupTitle,
            context.l10n.safeRoute_selectGroupMsg);
        return;
      }
      if (!_isGroup && controller.selectedTargetUserId.value == null) {
        SafeFeedbackDialog.showError(context.l10n.safeRoute_selectMemberTitle,
            context.l10n.safeRoute_selectMemberMsg);
        return;
      }
    } else if (_currentStep == 1) {
      if (controller.isPolygonMode.value &&
          controller.polygonPoints.length < 3) {
        SafeFeedbackDialog.showError(context.l10n.safeZone_polygonBoundaryTitle,
            context.l10n.safeZone_polygonMinCornersMsg);
        return;
      }
    }
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    }
  }

  Future<void> _activate() async {
    final ok = await controller.saveAndActivateSafeZone(
      isGroup: _isGroup,
      customName: _zoneNameController.text.trim(),
      editingZoneId: widget.editingZone?.id,
    );
    if (ok && mounted) {
      final targetLabel = _isGroup
          ? controller.selectedGroup.value
          : controller.selectedIndividualMember.value;
      final shapeText = controller.isPolygonMode.value
          ? context.l10n.safeZone_polygonPts(controller.polygonPoints.length)
          : context.l10n.safeZone_circleRadius(
              controller.formatRadius(controller.radiusFor(isGroup: _isGroup)));
      final loc = controller.locationName.value;
      await showModalBottomSheet<void>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        barrierColor: SafetyA4Colors.scrim,
        builder: (sheetCtx) => Container(
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 24.h),
          decoration: const BoxDecoration(
            color: SafetyA4Colors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: const BoxDecoration(
                    color: SafetyA4Colors.success,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                SizedBox(height: 14.h),
                Text(
                  widget.editingZone != null
                      ? context.l10n.safeZone_updatedTitle
                      : context.l10n.safeZone_activatedTitle,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.sp.clamp(16.0, 19.0),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  '$targetLabel • $shapeText${loc.isNotEmpty ? ' • $loc' : ''}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 12.sp.clamp(11.0, 13.0),
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
                SizedBox(height: 18.h),
                SizedBox(
                  width: double.infinity,
                  height: 48.h.clamp(44.0, 52.0),
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primaryDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.common_done,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 14.sp.clamp(13.0, 15.0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (mounted) Get.back(result: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_currentStep == 1) {
      return Scaffold(
        backgroundColor: SafetyA4Colors.background,
        body: _buildStep2Boundary(),
      );
    }

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      appBar: SafeAppBar(
        title: widget.editingZone != null
            ? 'Edit Safe Zone'
            : context.l10n.safeZone_createTitle,
        subtitle: context.l10n.safeZone_subtitle,
        backgroundColor: SafetyA4Colors.background,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              _buildStepIndicator(),
              Expanded(
                child: _currentStep == 0
                    ? _buildStep1Target()
                    : SingleChildScrollView(
                        padding: EdgeInsets.all(14.w.clamp(12.0, 20.0)),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: _buildCurrentStep(),
                        ),
                      ),
              ),
              _buildBottomNavBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    final stepTitles = [
      context.l10n.safeRoute_stepTarget,
      context.l10n.safeZone_stepZone,
      context.l10n.safeZone_stepSchedule,
      context.l10n.safeZone_stepReview,
    ];
    return Container(
      decoration: const BoxDecoration(
        color: SafetyA4Colors.surface,
        border: Border(bottom: BorderSide(color: SafetyA4Colors.border)),
      ),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      child: Row(
        children: List.generate(stepTitles.length, (index) {
          final isActive = index == _currentStep;
          final isDone = index < _currentStep;
          final badgeColor = isDone
              ? SafetyA4Colors.success
              : (isActive ? SafetyA4Colors.primary : SafetyA4Colors.background);
          return Expanded(
            child: GestureDetector(
              onTap: index < _currentStep
                  ? () => setState(() => _currentStep = index)
                  : null,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 2.5.h,
                          color: index == 0
                              ? Colors.transparent
                              : (isDone || isActive
                                  ? SafetyA4Colors.primary
                                  : SafetyA4Colors.border),
                        ),
                      ),
                      Container(
                        width: 24.w,
                        height: 24.w,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                          border: isDone || isActive
                              ? null
                              : Border.all(color: SafetyA4Colors.border),
                        ),
                        child: isDone
                            ? Icon(Icons.check_rounded,
                                size: 13.sp, color: Colors.white)
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontSize: 11.sp.clamp(10.0, 12.0),
                                  fontWeight: FontWeight.w700,
                                  color: isActive
                                      ? Colors.white
                                      : SafetyA4Colors.textSecondary,
                                ),
                              ),
                      ),
                      Expanded(
                        child: Container(
                          height: 2.5.h,
                          color: index == stepTitles.length - 1
                              ? Colors.transparent
                              : (isDone
                                  ? SafetyA4Colors.primary
                                  : SafetyA4Colors.border),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    stepTitles[index],
                    style: TextStyle(
                      fontFamily: isActive
                          ? FontFamily.interBold
                          : FontFamily.interMedium,
                      fontSize: 10.5.sp.clamp(10.0, 12.0),
                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                      color: isActive
                          ? SafetyA4Colors.primary
                          : (isDone
                              ? SafetyA4Colors.textPrimary
                              : SafetyA4Colors.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildStep1Target();
      case 1:
        return _buildStep2Boundary();
      case 2:
        return _buildStep3Rules();
      case 3:
      default:
        return _buildStep4Review();
    }
  }

  Widget _buildStep1Target() {
    return Column(
      key: const ValueKey('step_0'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            14.w.clamp(12.0, 20.0),
            12.h,
            14.w.clamp(12.0, 20.0),
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE8F3),
                  borderRadius: BorderRadius.circular(14.r),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _modeTab(
                        label: context.l10n.safeRoute_singleUser,
                        icon: Icons.person_outline_rounded,
                        selected: !_isGroup,
                        onTap: () => setState(() => _isGroup = false),
                      ),
                    ),
                    Expanded(
                      child: _modeTab(
                        label: context.l10n.safeRoute_group,
                        icon: Icons.groups_outlined,
                        selected: _isGroup,
                        onTap: () => setState(() => _isGroup = true),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 14.h),
              Text(
                _isGroup
                    ? context.l10n.safeZone_selectGroupCaps
                    : context.l10n.safeZone_selectMemberCaps,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 11.sp.clamp(10.5, 12.0),
                  letterSpacing: 0.48,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              14.w.clamp(12.0, 20.0),
              0,
              14.w.clamp(12.0, 20.0),
              14.h,
            ),
            child: Obx(() {
              if (controller.isLoadingTargets.value) {
                return const SafeTargetListSkeleton();
              }
              if (controller.targetsError.value != null) {
                return _emptyTargetCard(context.l10n
                    .safeRoute_failedToLoad(controller.targetsError.value!));
              }
              if (!_isGroup) {
                if (controller.availableMembers.isEmpty) {
                  return _emptyTargetCard(
                      context.l10n.safeZone_noMembersRefresh);
                }
                return Container(
                  decoration: BoxDecoration(
                    color: SafetyA4Colors.surface,
                    borderRadius: BorderRadius.circular(18.r),
                    border: Border.all(color: SafetyA4Colors.border),
                  ),
                  child: Column(
                    children:
                        List.generate(controller.availableMembers.length, (i) {
                      final m = controller.availableMembers[i];
                      final selected =
                          controller.selectedTargetUserId.value == m.userId;
                      return Column(
                        children: [
                          _targetTile(
                            title: m.name,
                            subtitle: m.locationSharing
                                ? m.mobileNo
                                : context.l10n
                                    .safety_privateModeMobile(m.mobileNo),
                            imageUrl: m.profileImage,
                            selected: selected,
                            disabled: false,
                            onTap: () => controller.selectMember(m),
                          ),
                          if (i < controller.availableMembers.length - 1)
                            Divider(
                              height: 1,
                              indent: 64.w,
                              color: SafetyA4Colors.divider,
                            ),
                        ],
                      );
                    }),
                  ),
                );
              } else {
                if (controller.availableGroups.isEmpty) {
                  return _emptyTargetCard(context.l10n.safeRoute_noAdminGroups);
                }
                final groupMembers = controller.membersForSelectedGroup;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: SafetyA4Colors.surface,
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: SafetyA4Colors.border),
                      ),
                      child: Column(
                        children: List.generate(
                            controller.availableGroups.length, (i) {
                          final g = controller.availableGroups[i];
                          final selected =
                              controller.selectedGroupId.value == g.id;
                          return Column(
                            children: [
                              _targetTile(
                                title: g.groupName,
                                subtitle: context
                                    .l10n.safeRoute_tapToSelectGroupMembers,
                                imageUrl: g.groupProfile,
                                selected: selected,
                                onTap: () => controller.selectGroup(g),
                              ),
                              if (i < controller.availableGroups.length - 1)
                                Divider(
                                  height: 1,
                                  indent: 64.w,
                                  color: SafetyA4Colors.divider,
                                ),
                            ],
                          );
                        }),
                      ),
                    ),
                    if (controller.selectedGroupId.value != null &&
                        groupMembers.isNotEmpty) ...[
                      SizedBox(height: 14.h),
                      Text(
                        context.l10n.safeRoute_selectMembersInGroupCaps(
                            controller.selectedGroupMemberIds.length),
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 11.sp.clamp(10.5, 12.0),
                          letterSpacing: 0.48,
                          fontWeight: FontWeight.w700,
                          color: SafetyA4Colors.textSecondary,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        decoration: BoxDecoration(
                          color: SafetyA4Colors.surface,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: SafetyA4Colors.border),
                        ),
                        child: Column(
                          children: List.generate(groupMembers.length, (i) {
                            final m = groupMembers[i];
                            final checked = controller.selectedGroupMemberIds
                                .contains(m.userId);
                            return Column(
                              children: [
                                InkWell(
                                  onTap: () =>
                                      controller.toggleGroupMember(m.userId),
                                  child: Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 8.h,
                                    ),
                                    child: Row(
                                      children: [
                                        _buildAvatar(
                                          title: m.name,
                                          imageUrl: m.profileImage,
                                          disabled: false,
                                        ),
                                        SizedBox(width: 10.w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                m.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily:
                                                      FontFamily.interBold,
                                                  fontSize:
                                                      13.sp.clamp(12.0, 14.5),
                                                  fontWeight: FontWeight.w700,
                                                  color: SafetyA4Colors
                                                      .textPrimary,
                                                ),
                                              ),
                                              SizedBox(height: 1.5.h),
                                              Text(
                                                m.locationSharing
                                                    ? m.mobileNo
                                                    : context.l10n
                                                        .safety_privateModeMobile(
                                                            m.mobileNo),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily:
                                                      FontFamily.interRegular,
                                                  fontSize:
                                                      11.sp.clamp(10.0, 12.0),
                                                  color: SafetyA4Colors
                                                      .textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: 8.w),
                                        Container(
                                          width: 20.w,
                                          height: 20.w,
                                          decoration: BoxDecoration(
                                            color: checked
                                                ? SafetyA4Colors.primary
                                                : Colors.transparent,
                                            borderRadius:
                                                BorderRadius.circular(6.r),
                                            border: Border.all(
                                              color: checked
                                                  ? SafetyA4Colors.primary
                                                  : SafetyA4Colors.border,
                                              width: 1.5,
                                            ),
                                          ),
                                          child: checked
                                              ? const Icon(
                                                  Icons.check_rounded,
                                                  color: Colors.white,
                                                  size: 14,
                                                )
                                              : null,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (i < groupMembers.length - 1)
                                  Divider(
                                    height: 1,
                                    indent: 56.w,
                                    color: SafetyA4Colors.divider,
                                  ),
                              ],
                            );
                          }),
                        ),
                      ),
                    ],
                  ],
                );
              }
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Boundary() {
    return Stack(
      key: const ValueKey('step_1'),
      children: [
        // True edge-to-edge full-screen interactive zone map
        Positioned.fill(
          child: Obx(() {
            final isPoly = controller.isPolygonMode.value;
            final pos = controller.selectedLocation.value;
            final radius = controller.radiusFor(isGroup: _isGroup);
            final points = isPoly
                ? controller.polygonPoints.toList()
                : _calculateCirclePoints(pos, radius);

            final Set<Polygon> polygons = points.length >= 3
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

            final Set<Polyline> polylines = !isPoly && points.isNotEmpty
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

            final Set<Marker> markers = isPoly
                ? {
                    for (int i = 0; i < points.length; i++)
                      Marker(
                        markerId: MarkerId('pt_$i'),
                        position: points[i],
                        draggable: true,
                        infoWindow: InfoWindow(
                            title:
                                context.l10n.safeZone_cornerDragTitle(i + 1)),
                        onDragEnd: (newPos) {
                          if (i < controller.polygonPoints.length) {
                            controller.polygonPoints[i] = newPos;
                          }
                        },
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueViolet),
                      ),
                  }
                : {
                    Marker(
                      markerId: const MarkerId('center'),
                      position: pos,
                      draggable: true,
                      infoWindow: InfoWindow(
                          title: context.l10n.safeZone_centerDragTitle),
                      onDragEnd: (newPos) {
                        controller.selectMapTapLocation(
                          newPos,
                          isGroup: _isGroup,
                        );
                      },
                      icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueViolet),
                    ),
                  };

            final topPad = _isZonePanelExpanded ? 215.h : 72.h;
            final bottomPad = !isPoly
                ? 195.h
                : (controller.polygonPoints.isNotEmpty ? 120.h : 78.h);

            return GoogleMap(
              key: ValueKey('wizard_zone_$_isGroup'),
              initialCameraPosition: CameraPosition(
                target: pos,
                zoom: controller.getZoomLevel(radius),
              ),
              padding: EdgeInsets.only(
                top: topPad,
                bottom: bottomPad,
                left: 12.w,
                right: 12.w,
              ),
              onMapCreated: (m) =>
                  controller.onMapCreated(m, isGroup: _isGroup),
              onTap: isPoly
                  ? (pt) => controller.polygonPoints.add(pt)
                  : (pt) => controller.selectMapTapLocation(
                        pt,
                        isGroup: _isGroup,
                      ),
              markers: markers,
              polygons: polygons,
              polylines: polylines,
              zoomControlsEnabled: false,
              myLocationEnabled: controller.hasLocationPermission.value,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
            );
          }),
        ),

        // Floating Top Header + Collapsible Mode & Search Controls
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(12.w, 8.h, 12.w, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Compact Floating Top Bar (Back + Step 2/4 + Hide/Edit)
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: SafetyA4Colors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color.fromRGBO(23, 20, 43, 0.10),
                          blurRadius: 16,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Material(
                          color: SafetyA4Colors.background,
                          borderRadius: BorderRadius.circular(10.r),
                          child: InkWell(
                            onTap: _prevStep,
                            borderRadius: BorderRadius.circular(10.r),
                            child: const SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: Obx(() {
                            final isPoly = controller.isPolygonMode.value;
                            final radius =
                                controller.radiusFor(isGroup: _isGroup);
                            final summary = isPoly
                                ? context.l10n.safeZone_polygonCornersSummary(
                                    controller.polygonPoints.length)
                                : context.l10n.safeZone_circleSummary(
                                    controller.formatRadius(radius));
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 7.w,
                                        vertical: 2.h,
                                      ),
                                      decoration: BoxDecoration(
                                        color: SafetyA4Colors.primarySoft,
                                        borderRadius:
                                            BorderRadius.circular(6.r),
                                      ),
                                      child: Text(
                                        context.l10n.safeRoute_step2Of4,
                                        style: TextStyle(
                                          fontFamily: FontFamily.interBold,
                                          fontSize: 9.sp.clamp(8.5, 10.0),
                                          letterSpacing: 0.4,
                                          fontWeight: FontWeight.w700,
                                          color: SafetyA4Colors.primary,
                                        ),
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      context.l10n.safeZone_setZone,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interBold,
                                        fontSize: 13.sp.clamp(12.0, 14.5),
                                        fontWeight: FontWeight.w700,
                                        color: SafetyA4Colors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (!_isZonePanelExpanded) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    summary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontFamily: FontFamily.interMedium,
                                      fontSize: 11.sp.clamp(10.0, 12.0),
                                      color: SafetyA4Colors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            );
                          }),
                        ),
                        SizedBox(width: 6.w),
                        Material(
                          color: SafetyA4Colors.primarySoft,
                          borderRadius: BorderRadius.circular(10.r),
                          child: InkWell(
                            onTap: () => setState(() =>
                                _isZonePanelExpanded = !_isZonePanelExpanded),
                            borderRadius: BorderRadius.circular(10.r),
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                                vertical: 6.h,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _isZonePanelExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.tune_rounded,
                                    size: 16,
                                    color: SafetyA4Colors.primary,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    _isZonePanelExpanded
                                        ? context.l10n.safeRoute_hide
                                        : context.l10n.common_edit,
                                    style: TextStyle(
                                      fontFamily: FontFamily.interBold,
                                      fontSize: 11.sp.clamp(10.0, 12.0),
                                      fontWeight: FontWeight.w700,
                                      color: SafetyA4Colors.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isZonePanelExpanded) ...[
                    SizedBox(height: 8.h),
                    Obx(() {
                      final isPoly = controller.isPolygonMode.value;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Circle / Polygon Mode + Current Location Row
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: EdgeInsets.all(3.5.w),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.96),
                                    borderRadius: BorderRadius.circular(13.r),
                                    border: Border.all(
                                        color: SafetyA4Colors.border),
                                    boxShadow: const [
                                      BoxShadow(
                                        color: Color.fromRGBO(23, 20, 43, 0.08),
                                        blurRadius: 12,
                                        offset: Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => controller
                                              .isPolygonMode.value = false,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 160),
                                            padding: EdgeInsets.symmetric(
                                                vertical: 7.h),
                                            decoration: BoxDecoration(
                                              color: !isPoly
                                                  ? SafetyA4Colors.primaryDark
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(9.r),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons
                                                      .radio_button_unchecked_rounded,
                                                  size: 14.sp,
                                                  color: !isPoly
                                                      ? Colors.white
                                                      : SafetyA4Colors
                                                          .textSecondary,
                                                ),
                                                SizedBox(width: 5.w),
                                                Text(
                                                  context.l10n.safeZone_circle,
                                                  style: TextStyle(
                                                    fontFamily:
                                                        FontFamily.interBold,
                                                    fontSize: 11.5
                                                        .sp
                                                        .clamp(11.0, 13.0),
                                                    fontWeight: FontWeight.w700,
                                                    color: !isPoly
                                                        ? Colors.white
                                                        : SafetyA4Colors
                                                            .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: GestureDetector(
                                          onTap: () => controller
                                              .isPolygonMode.value = true,
                                          child: AnimatedContainer(
                                            duration: const Duration(
                                                milliseconds: 160),
                                            padding: EdgeInsets.symmetric(
                                                vertical: 7.h),
                                            decoration: BoxDecoration(
                                              color: isPoly
                                                  ? SafetyA4Colors.primaryDark
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(9.r),
                                            ),
                                            child: Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons.polyline_rounded,
                                                  size: 14.sp,
                                                  color: isPoly
                                                      ? Colors.white
                                                      : SafetyA4Colors
                                                          .textSecondary,
                                                ),
                                                SizedBox(width: 5.w),
                                                Flexible(
                                                  child: Text(
                                                    context.l10n
                                                        .safeZone_polygonCount(
                                                            controller
                                                                .polygonPoints
                                                                .length),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize: 11.5
                                                          .sp
                                                          .clamp(11.0, 13.0),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: isPoly
                                                          ? Colors.white
                                                          : SafetyA4Colors
                                                              .textSecondary,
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
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Material(
                                color: Colors.white.withValues(alpha: 0.96),
                                borderRadius: BorderRadius.circular(13.r),
                                child: InkWell(
                                  onTap: () => controller.useCurrentLocation(
                                      isGroup: _isGroup),
                                  borderRadius: BorderRadius.circular(13.r),
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 11.w,
                                      vertical: 9.h,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(13.r),
                                      border: Border.all(
                                          color: SafetyA4Colors.border),
                                      boxShadow: const [
                                        BoxShadow(
                                          color:
                                              Color.fromRGBO(23, 20, 43, 0.08),
                                          blurRadius: 12,
                                          offset: Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.my_location_rounded,
                                          size: 15.sp,
                                          color: SafetyA4Colors.primary,
                                        ),
                                        SizedBox(width: 4.w),
                                        Text(
                                          context.l10n.safeZone_current,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 11.5.sp.clamp(11.0, 12.5),
                                            fontWeight: FontWeight.w700,
                                            color: SafetyA4Colors.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 8.h),
                          // Floating Search Location Input
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.96),
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(color: SafetyA4Colors.border),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromRGBO(23, 20, 43, 0.08),
                                  blurRadius: 12,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                SizedBox(width: 12.w),
                                Icon(
                                  Icons.search_rounded,
                                  color: SafetyA4Colors.primary,
                                  size: 18.sp,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: TextField(
                                    controller: controller.searchController,
                                    textInputAction: TextInputAction.search,
                                    onSubmitted: (val) => controller
                                        .searchLocation(val, isGroup: _isGroup),
                                    style: TextStyle(
                                      fontFamily: FontFamily.interMedium,
                                      fontSize: 12.5.sp.clamp(11.5, 14.0),
                                      color: SafetyA4Colors.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: context
                                          .l10n.safeZone_searchAddressHint,
                                      hintStyle: TextStyle(
                                        fontFamily: FontFamily.interRegular,
                                        fontSize: 12.sp.clamp(11.0, 13.5),
                                        color: SafetyA4Colors.chevronMuted,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          EdgeInsets.symmetric(vertical: 10.h),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    Icons.clear_rounded,
                                    color: SafetyA4Colors.chevronMuted,
                                    size: 17.sp,
                                  ),
                                  onPressed: controller.clearSearch,
                                ),
                              ],
                            ),
                          ),
                          if (controller.isSearching.value)
                            const Padding(
                              padding: EdgeInsets.only(top: 6),
                              child: LinearProgressIndicator(
                                minHeight: 2.5,
                                color: SafetyA4Colors.primary,
                                backgroundColor: SafetyA4Colors.primarySoft,
                              ),
                            ),
                          if (controller.suggestions.isNotEmpty)
                            Container(
                              margin: EdgeInsets.only(top: 6.h),
                              constraints: BoxConstraints(maxHeight: 180.h),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.98),
                                borderRadius: BorderRadius.circular(14.r),
                                border:
                                    Border.all(color: SafetyA4Colors.border),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color.fromRGBO(23, 20, 43, 0.12),
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: ListView.separated(
                                shrinkWrap: true,
                                padding: EdgeInsets.zero,
                                itemCount: controller.suggestions.length,
                                separatorBuilder: (_, __) => const Divider(
                                    height: 1, color: SafetyA4Colors.divider),
                                itemBuilder: (_, idx) {
                                  final s = controller.suggestions[idx];
                                  return ListTile(
                                    dense: true,
                                    leading: const Icon(
                                      Icons.location_on_rounded,
                                      size: 18,
                                      color: SafetyA4Colors.primary,
                                    ),
                                    title: Text(
                                      s.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interSemiBold,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.5.sp.clamp(11.5, 14.0),
                                        color: SafetyA4Colors.textPrimary,
                                      ),
                                    ),
                                    subtitle: Text(
                                      s.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interRegular,
                                        fontSize: 11.sp.clamp(10.0, 12.0),
                                        color: SafetyA4Colors.textSecondary,
                                      ),
                                    ),
                                    onTap: () => controller.selectSuggestion(s,
                                        isGroup: _isGroup),
                                  );
                                },
                              ),
                            ),
                          if (isPoly)
                            Container(
                              margin: EdgeInsets.only(top: 6.h),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 12.w, vertical: 4.h),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.95),
                                borderRadius: BorderRadius.circular(12.r),
                                border:
                                    Border.all(color: SafetyA4Colors.border),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color.fromRGBO(23, 20, 43, 0.06),
                                    blurRadius: 8,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.touch_app_rounded,
                                    size: 15,
                                    color: SafetyA4Colors.primary,
                                  ),
                                  SizedBox(width: 6.w),
                                  Expanded(
                                    child: Text(
                                      context.l10n.safeZone_tapMapAddCorners,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interMedium,
                                        fontSize: 10.5.sp.clamp(10.0, 12.0),
                                        color: SafetyA4Colors.textBody,
                                      ),
                                    ),
                                  ),
                                  if (controller.polygonPoints.isNotEmpty) ...[
                                    InkWell(
                                      onTap: () =>
                                          controller.polygonPoints.removeLast(),
                                      borderRadius: BorderRadius.circular(8.r),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 6.w, vertical: 4.h),
                                        child: Text(
                                          context.l10n.safeRoute_undo,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 11.sp,
                                            color: SafetyA4Colors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () =>
                                          controller.polygonPoints.clear(),
                                      borderRadius: BorderRadius.circular(8.r),
                                      child: Padding(
                                        padding: EdgeInsets.symmetric(
                                            horizontal: 6.w, vertical: 4.h),
                                        child: Text(
                                          context.l10n.safeRoute_clear,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 11.sp,
                                            color: SafetyA4Colors.danger,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),

        // Floating Right Map Controls (Zoom In / Zoom Out / Re-center)
        Obx(() {
          final isPoly = controller.isPolygonMode.value;
          final bottomInset = MediaQuery.of(context).padding.bottom;
          final trayOffset = !isPoly
              ? 188.h
              : (controller.polygonPoints.isNotEmpty ? 116.h : 76.h);
          return Positioned(
            right: 12.w,
            bottom: bottomInset + trayOffset,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafetyA4Colors.border),
                boxShadow: const [
                  BoxShadow(
                    color: Color.fromRGBO(23, 20, 43, 0.10),
                    blurRadius: 12,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _zoneMapControlButton(
                    icon: Icons.add_rounded,
                    tooltip: context.l10n.safeRoute_zoomIn,
                    onTap: () => controller.zoomIn(isGroup: _isGroup),
                  ),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  _zoneMapControlButton(
                    icon: Icons.remove_rounded,
                    tooltip: context.l10n.safeRoute_zoomOut,
                    onTap: () => controller.zoomOut(isGroup: _isGroup),
                  ),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  _zoneMapControlButton(
                    icon: Icons.my_location_rounded,
                    tooltip: context.l10n.safety_recenter,
                    iconColor: SafetyA4Colors.primary,
                    onTap: () => controller.reCenterMap(isGroup: _isGroup),
                  ),
                ],
              ),
            ),
          );
        }),

        // Floating Bottom Radius / Polygon Chips + Action Buttons
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Obx(() {
                  final isPoly = controller.isPolygonMode.value;
                  final radius = controller.radiusFor(isGroup: _isGroup);
                  if (!isPoly) {
                    return Container(
                      margin: EdgeInsets.fromLTRB(12.w, 0, 12.w, 8.h),
                      padding: EdgeInsets.fromLTRB(14.w, 10.h, 14.w, 10.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(18.r),
                        border: Border.all(color: SafetyA4Colors.border),
                        boxShadow: const [
                          BoxShadow(
                            color: Color.fromRGBO(23, 20, 43, 0.10),
                            blurRadius: 14,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                context.l10n.safeZone_zoneRadius,
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontSize: 12.5.sp.clamp(11.5, 14.0),
                                  fontWeight: FontWeight.w700,
                                  color: SafetyA4Colors.textPrimary,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                context.l10n.safeZone_dragPinToMove,
                                style: TextStyle(
                                  fontFamily: FontFamily.interRegular,
                                  fontSize: 10.5.sp.clamp(10.0, 11.5),
                                  color: SafetyA4Colors.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 9.w,
                                  vertical: 3.h,
                                ),
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.primarySoft,
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                                child: Text(
                                  controller.formatRadius(radius),
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 11.5.sp.clamp(10.5, 13.0),
                                    fontWeight: FontWeight.w700,
                                    color: SafetyA4Colors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 4,
                              activeTrackColor: SafetyA4Colors.primary,
                              inactiveTrackColor: SafetyA4Colors.primarySoft,
                              thumbColor: SafetyA4Colors.primaryDark,
                              overlayColor: SafetyA4Colors.primary
                                  .withValues(alpha: 0.14),
                              thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 8,
                              ),
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 16,
                              ),
                              tickMarkShape: const RoundSliderTickMarkShape(
                                tickMarkRadius: 2,
                              ),
                              activeTickMarkColor: Colors.white,
                              inactiveTickMarkColor: SafetyA4Colors.primary
                                  .withValues(alpha: 0.35),
                            ),
                            child: Slider(
                              value: (_isGroup
                                      ? controller.groupRadiusIndex.value
                                      : controller.individualRadiusIndex.value)
                                  .toDouble(),
                              min: 0,
                              max: (controller.radiusOptions.length - 1)
                                  .toDouble(),
                              divisions: controller.radiusOptions.length - 1,
                              onChanged: (v) => controller.onSliderChanged(
                                v,
                                isGroup: _isGroup,
                              ),
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.generate(
                                controller.radiusOptions.length, (idx) {
                              final rVal = controller.radiusOptions[idx];
                              final isSelected = (_isGroup
                                      ? controller.groupRadiusIndex.value
                                      : controller
                                          .individualRadiusIndex.value) ==
                                  idx;
                              return Text(
                                controller.formatRadius(rVal),
                                style: TextStyle(
                                  fontFamily: isSelected
                                      ? FontFamily.interBold
                                      : FontFamily.interMedium,
                                  fontSize: 9.5.sp.clamp(9.0, 10.5),
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? SafetyA4Colors.primaryDark
                                      : SafetyA4Colors.textSecondary,
                                ),
                              );
                            }),
                          ),
                        ],
                      ),
                    );
                  }
                  if (controller.polygonPoints.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    height: 40.h,
                    margin: EdgeInsets.only(bottom: 8.h),
                    child: ListView.separated(
                      padding: EdgeInsets.symmetric(horizontal: 12.w),
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: controller.polygonPoints.length,
                      separatorBuilder: (_, __) => SizedBox(width: 6.w),
                      itemBuilder: (_, idx) {
                        return InputChip(
                          backgroundColor: Colors.white.withValues(alpha: 0.96),
                          side: const BorderSide(color: SafetyA4Colors.border),
                          label: Text(
                            context.l10n.safeZone_cornerLabel(idx + 1),
                            style: TextStyle(
                              fontFamily: FontFamily.interMedium,
                              fontSize: 11.sp.clamp(10.5, 12.0),
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          onDeleted: () =>
                              controller.polygonPoints.removeAt(idx),
                          deleteIconColor: SafetyA4Colors.danger,
                        );
                      },
                    ),
                  );
                }),
                // Floating Back & Continue Action Row
                Padding(
                  padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 10.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 46.h.clamp(44.0, 50.0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14.r),
                            boxShadow: const [
                              BoxShadow(
                                color: Color.fromRGBO(23, 20, 43, 0.10),
                                blurRadius: 10,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                          child: OutlinedButton(
                            onPressed: _prevStep,
                            style: OutlinedButton.styleFrom(
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.96),
                              foregroundColor: SafetyA4Colors.textPrimary,
                              side: const BorderSide(
                                  color: SafetyA4Colors.border),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: Text(
                              context.l10n.common_back,
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 13.5.sp.clamp(12.5, 15.0),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        flex: 2,
                        child: Obx(() {
                          final canProceed = _canProceed();
                          return Container(
                            height: 46.h.clamp(44.0, 50.0),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14.r),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color.fromRGBO(23, 20, 43, 0.14),
                                  blurRadius: 12,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: canProceed ? _nextStep : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SafetyA4Colors.primaryDark,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor:
                                    const Color(0xFFE2E0EC),
                                disabledForegroundColor:
                                    const Color(0xFF7B778F),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14.r),
                                ),
                              ),
                              child: Text(
                                context.l10n.common_continue,
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _zoneMapControlButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color? iconColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: 38,
          height: 36,
          child: Icon(
            icon,
            size: 19,
            color: iconColor ?? SafetyA4Colors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildStep3Rules() {
    const dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];
    return Column(
      key: const ValueKey('step_2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: SafetyA4Colors.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Obx(() {
            final enabled = controller.scheduleEnabled.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34.w,
                      height: 34.w,
                      decoration: BoxDecoration(
                        color: SafetyA4Colors.primarySoft,
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: const Icon(
                        Icons.access_time_rounded,
                        color: SafetyA4Colors.primary,
                        size: 18,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.safeZone_activeTimeSchedule,
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 13.5.sp.clamp(12.5, 15.0),
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          Text(
                            enabled
                                ? context.l10n.safeZone_activeDuringHours
                                : context.l10n.safeZone_activeAlways247,
                            style: TextStyle(
                              fontFamily: FontFamily.interRegular,
                              fontSize: 11.5.sp.clamp(11.0, 12.5),
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: enabled,
                      activeTrackColor: SafetyA4Colors.primary,
                      onChanged: (v) => controller.scheduleEnabled.value = v,
                    ),
                  ],
                ),
                if (enabled) ...[
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      Expanded(
                        child: _timePickerBox(
                          label: context.l10n.safeRoute_start,
                          value: controller.startTime.value,
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (picked != null) {
                              controller.startTime.value =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: _timePickerBox(
                          label: context.l10n.safeRoute_end,
                          value: controller.endTime.value,
                          onTap: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(hour: 18, minute: 0),
                            );
                            if (picked != null) {
                              controller.endTime.value =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (dayIdx) {
                      final selected = controller.activeDays.contains(dayIdx);
                      return GestureDetector(
                        onTap: () {
                          if (selected) {
                            controller.activeDays.remove(dayIdx);
                          } else {
                            controller.activeDays.add(dayIdx);
                          }
                        },
                        child: Container(
                          width: 36.w.clamp(32.0, 40.0),
                          height: 36.w.clamp(32.0, 40.0),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? SafetyA4Colors.primary
                                : SafetyA4Colors.background,
                            shape: BoxShape.circle,
                            border: selected
                                ? null
                                : Border.all(color: SafetyA4Colors.border),
                          ),
                          child: Text(
                            dayLetters[dayIdx],
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 12.sp.clamp(11.0, 13.0),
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
                ],
              ],
            );
          }),
        ),
        SizedBox(height: 10.h),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
          decoration: BoxDecoration(
            color: SafetyA4Colors.primarySoft,
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: SafetyA4Colors.primary,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  context.l10n.safeZone_scheduleOptionalHint,
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 11.5.sp.clamp(11.0, 12.5),
                    color: SafetyA4Colors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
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
                fontFamily: FontFamily.interMedium,
                fontSize: 10.5.sp.clamp(10.0, 11.5),
                color: SafetyA4Colors.textSecondary,
              ),
            ),
            SizedBox(height: 2.h),
            Text(
              value,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 15.sp.clamp(14.0, 17.0),
                fontWeight: FontWeight.w700,
                color: SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep4Review() {
    return Obx(() {
      final targetLabel = _isGroup
          ? controller.selectedGroup.value
          : controller.selectedIndividualMember.value;
      final shapeText = controller.isPolygonMode.value
          ? context.l10n
              .safeZone_polygonCorners(controller.polygonPoints.length)
          : context.l10n.safeZone_circleRadius(
              controller.formatRadius(controller.radiusFor(isGroup: _isGroup)));
      final schedText = controller.scheduleEnabled.value
          ? '${controller.startTime.value} – ${controller.endTime.value}'
          : context.l10n.safeZone_alwaysActive247;

      return Column(
        key: const ValueKey('step_3'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: SafetyA4Colors.primaryDark,
              borderRadius: BorderRadius.circular(22.r),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -36,
                  right: -36,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: const BoxDecoration(
                      color: SafetyA4Colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(16.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.safeRoute_livePreviewSummaryCaps,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 11.sp.clamp(10.5, 12.0),
                          letterSpacing: 0.6,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _summaryRow(
                          context.l10n.safeRoute_summaryTarget,
                          context.l10n.safeRoute_summaryTargetValue(
                              _isGroup
                                  ? context.l10n.safeRoute_group
                                  : context.l10n.safeRoute_single,
                              targetLabel)),
                      _summaryRow(context.l10n.safeZone_summaryLocation,
                          controller.locationName.value),
                      _summaryRow(
                          context.l10n.safeZone_summaryBoundary, shapeText),
                      _summaryRow(
                          context.l10n.safeZone_stepSchedule, schedText),
                      _summaryRow(
                          'Notification Timer',
                          formatNotificationTimer(
                              controller.notificationTimerMinutes.value)),
                      _summaryRow(context.l10n.safeRoute_summaryAlertTrigger,
                          context.l10n.safeZone_summaryAlertTriggerDesc),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: SafetyA4Colors.surface,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(color: SafetyA4Colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.safeZone_zoneNameOptional,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 13.sp.clamp(12.0, 14.5),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 8.h),
                TextField(
                  controller: _zoneNameController,
                  style: TextStyle(
                    fontFamily: FontFamily.interMedium,
                    fontSize: 13.sp,
                    color: SafetyA4Colors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: controller.locationName.value.isNotEmpty
                        ? controller.locationName.value
                        : context.l10n.safeZone_zoneNameHint,
                    hintStyle:
                        const TextStyle(color: SafetyA4Colors.textSecondary),
                    filled: true,
                    fillColor: SafetyA4Colors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide:
                          const BorderSide(color: SafetyA4Colors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide:
                          const BorderSide(color: SafetyA4Colors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide: const BorderSide(
                        color: SafetyA4Colors.primary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 12.h),
          SafeNotificationTimerCard(
            options: controller.notificationTimerOptions,
            selectedMinutes: controller.notificationTimerMinutes.value,
            onSelect: (mins) =>
                controller.notificationTimerMinutes.value = mins,
          ),
        ],
      );
    });
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
      decoration: const BoxDecoration(
        color: SafetyA4Colors.surface,
        border: Border(top: BorderSide(color: SafetyA4Colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: SizedBox(
                  height: 48.h.clamp(44.0, 52.0),
                  child: OutlinedButton(
                    onPressed: _prevStep,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SafetyA4Colors.textPrimary,
                      side: const BorderSide(color: SafetyA4Colors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: Text(
                      context.l10n.common_back,
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 13.5.sp.clamp(12.5, 15.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            if (_currentStep > 0) SizedBox(width: 10.w),
            Expanded(
              flex: 2,
              child: Obx(() {
                final saving = controller.isSaving.value;
                final canProceed = _canProceed();
                return SizedBox(
                  height: 48.h.clamp(44.0, 52.0),
                  child: ElevatedButton(
                    onPressed: (saving || !canProceed)
                        ? null
                        : (_currentStep < 3 ? _nextStep : _activate),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SafetyA4Colors.primaryDark,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: const Color(0xFFE2E0EC),
                      disabledForegroundColor: const Color(0xFF7B778F),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14.r),
                      ),
                    ),
                    child: saving
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(width: 8.w),
                              Text(
                                context.l10n.safeRoute_saving,
                                style: TextStyle(
                                  fontFamily: FontFamily.interBold,
                                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          )
                        : Text(
                            _currentStep < 3
                                ? context.l10n.common_continue
                                : (widget.editingZone != null
                                    ? 'Update Safe Zone'
                                    : context.l10n.safeZone_createTitle),
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 13.5.sp.clamp(12.5, 15.0),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: EdgeInsets.symmetric(vertical: 9.h),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color.fromRGBO(23, 20, 43, 0.08),
                    blurRadius: 6,
                    offset: Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 12.5.sp.clamp(12.0, 14.0),
                fontWeight: FontWeight.w700,
                color: selected
                    ? SafetyA4Colors.textPrimary
                    : SafetyA4Colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  String? _resolveImageUrl(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty || trimmed.toLowerCase() == 'null') return null;
    if (trimmed.startsWith('http')) return trimmed;
    final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
    return '${ConstRes.production}$clean';
  }

  Widget _buildAvatar({
    required String title,
    String? imageUrl,
    bool disabled = false,
  }) {
    final size = 34.w.clamp(32.0, 38.0);
    final initials = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color:
            disabled ? SafetyA4Colors.dangerSoft : SafetyA4Colors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials(title),
        style: TextStyle(
          fontFamily: FontFamily.interBold,
          fontSize: 12.sp.clamp(11.0, 13.5),
          fontWeight: FontWeight.w700,
          color: disabled ? SafetyA4Colors.danger : SafetyA4Colors.primaryDark,
        ),
      ),
    );
    final resolved = _resolveImageUrl(imageUrl);
    if (resolved == null) return initials;
    return ClipOval(
      child: Image.network(
        resolved,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => initials,
      ),
    );
  }

  Widget _targetTile({
    required String title,
    required String subtitle,
    String? imageUrl,
    required bool selected,
    bool disabled = false,
    VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 9.h),
          child: Row(
            children: [
              _buildAvatar(
                title: title,
                imageUrl: imageUrl,
                disabled: disabled,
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
                        fontSize: 13.5.sp.clamp(12.5, 15.0),
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: FontFamily.interRegular,
                          fontSize: 11.5.sp.clamp(10.5, 12.5),
                          color: disabled
                              ? SafetyA4Colors.danger
                              : SafetyA4Colors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              Container(
                width: 22.w,
                height: 22.w,
                decoration: BoxDecoration(
                  color: selected && !disabled
                      ? SafetyA4Colors.primaryDark
                      : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected && !disabled
                        ? SafetyA4Colors.primaryDark
                        : SafetyA4Colors.border,
                    width: 1.5,
                  ),
                ),
                child: selected && !disabled
                    ? const Icon(Icons.check_rounded,
                        color: Colors.white, size: 14)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyTargetCard(String msg) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        children: [
          Text(
            msg,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: FontFamily.interRegular,
              fontSize: 12.5.sp,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 10.h),
          TextButton(
            onPressed: controller.loadMonitorTargets,
            style: TextButton.styleFrom(
              foregroundColor: SafetyA4Colors.primary,
            ),
            child: Text(context.l10n.common_retry),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 5.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88.w,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: FontFamily.interMedium,
                fontSize: 11.5.sp.clamp(11.0, 12.5),
                color: Colors.white.withValues(alpha: 0.72),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 12.sp.clamp(11.5, 13.5),
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<LatLng> _calculateCirclePoints(LatLng center, double radiusInMeters) {
    final List<LatLng> points = [];
    const int numberOfPoints = 90;
    const double earthRadius = 6371000;
    final double latRad = center.latitude * pi / 180;
    final double lngRad = center.longitude * pi / 180;
    final double d = radiusInMeters / earthRadius;
    for (int i = 0; i < numberOfPoints; i++) {
      final double bearing = (i * 360 / numberOfPoints) * pi / 180;
      final double pLat =
          asin(sin(latRad) * cos(d) + cos(latRad) * sin(d) * cos(bearing));
      final double pLng = lngRad +
          atan2(sin(bearing) * sin(d) * cos(latRad),
              cos(d) - sin(latRad) * sin(pLat));
      points.add(LatLng(pLat * 180 / pi, pLng * 180 / pi));
    }
    return points;
  }
}
