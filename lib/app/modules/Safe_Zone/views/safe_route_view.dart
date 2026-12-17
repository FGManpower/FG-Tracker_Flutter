import 'dart:async';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeRouteView extends StatefulWidget {
  final SafeRouteModel? editingRoute;

  const SafeRouteView({Key? key, this.editingRoute}) : super(key: key);

  @override
  State<SafeRouteView> createState() => _SafeRouteViewState();
}

class _SafeRouteViewState extends State<SafeRouteView> {
  final SafeRouteController controller = Get.put(SafeRouteController());
  int _currentStep = 0;
  bool _isGroup = false;
  bool _isRoutePanelExpanded = true;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingRoute;
    if (editing != null) {
      _isGroup = editing.targetType == 'group';
      _currentStep = 1;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.prefillForEdit(editing);
      });
    }
  }

  List<String> _stepTitlesFor(BuildContext context) => [
        context.l10n.safeRoute_stepTarget,
        context.l10n.safeRoute_stepRoute,
        context.l10n.safeRoute_stepCorridor,
        context.l10n.safeRoute_stepAction,
      ];

  bool _canProceed() {
    switch (_currentStep) {
      case 0:
        if (_isGroup) {
          return controller.selectedGroupId.value != null &&
              controller.selectedGroupMemberIds.isNotEmpty;
        }
        return controller.selectedTargetUserId.value != null;
      case 1:
        return !controller.isFetchingRoutes.value &&
            controller.routes.isNotEmpty &&
            controller.selectedRouteId.value.isNotEmpty;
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
    final ok = await controller.saveAndActivateSafeRoute(
      isGroup: _isGroup,
      editingRouteId: widget.editingRoute?.id,
    );
    if (ok && mounted) {
      final targetLabel = _isGroup
          ? controller.selectedGroup.value
          : controller.selectedMember.value;
      final r = controller.selectedRoute;
      final dev = controller.formatDeviation(
        controller.deviationFor(isGroup: _isGroup),
      );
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
                  widget.editingRoute != null
                      ? sheetCtx.l10n.safety_routeUpdatedTitle
                      : sheetCtx.l10n.safeRoute_activatedTitle,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.sp.clamp(16.0, 19.0),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  sheetCtx.l10n.safeRoute_activatedSummary(
                    targetLabel,
                    r.name,
                    dev,
                  ),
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
                      sheetCtx.l10n.common_done,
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
        body: _buildStep2RouteSelection(),
      );
    }

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      appBar: SafeAppBar(
        title: widget.editingRoute != null
            ? 'Edit Safe Route'
            : context.l10n.safeRoute_createTitle,
        subtitle: context.l10n.safeRoute_createSubtitle,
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
                    : _currentStep == 2
                        ? _buildStep3Corridor()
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
    final stepTitles = _stepTitlesFor(context);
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
        return _buildStep2RouteSelection();
      case 2:
        return _buildStep3Corridor();
      case 3:
      default:
        return _buildStep4Review();
    }
  }

  Widget _buildStep1Target() {
    return Column(
      key: const ValueKey('route_step_0'),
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
                    ? context.l10n.safeRoute_selectGroupCaps
                    : context.l10n.safeRoute_selectMemberCaps,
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
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                );
              }
              if (controller.targetsError.value != null) {
                return _emptyTargetCard(context.l10n
                    .safeRoute_failedToLoad(controller.targetsError.value!));
              }
              if (!_isGroup) {
                if (controller.availableMembers.isEmpty) {
                  return _emptyTargetCard(
                      context.l10n.safeRoute_noMembersFound);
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
                                : '${m.mobileNo} • ${context.l10n.home_privateMode}',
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
                                                    : '${m.mobileNo} • ${context.l10n.home_privateMode}',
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

  Widget _buildStep2RouteSelection() {
    return Stack(
      key: const ValueKey('route_step_1'),
      children: [
        // True edge-to-edge full-screen interactive route map
        Positioned.fill(
          child: Obx(() {
            final isCustom = controller.routeMode.value == 'custom';
            final hasRoutes = controller.isFetchingRoutes.value ||
                controller.routes.isNotEmpty;
            final topPad = _isRoutePanelExpanded
                ? (isCustom ? 275.h : 230.h)
                : (isCustom ? 110.h : 75.h);
            return GoogleMap(
              key: ValueKey('route_map_$_isGroup'),
              initialCameraPosition:
                  CameraPosition(target: controller.startLatLng, zoom: 12.2),
              padding: EdgeInsets.only(
                top: topPad,
                bottom: hasRoutes ? 165.h : 78.h,
                left: 12.w,
                right: 12.w,
              ),
              onMapCreated: (m) =>
                  controller.onMapCreated(m, isGroup: _isGroup),
              onTap: (latLng) {
                if (isCustom) {
                  controller.addCustomWaypoint(latLng);
                }
              },
              markers: controller.routeMarkers,
              polylines: controller.currentPolylines,
              zoomControlsEnabled: false,
              myLocationButtonEnabled: false,
              mapToolbarEnabled: false,
              compassEnabled: false,
            );
          }),
        ),

        // Floating Top Header + Collapsible Trip Planner + Mode Bar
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
                  // Compact Floating Top Bar (Back + Step 2/4 + Expand/Collapse)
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
                            final start = controller.startLocation.value.isEmpty
                                ? context.l10n.safeRoute_start
                                : controller.startLocation.value;
                            final dest =
                                controller.destinationLocation.value.isEmpty
                                    ? context.l10n.safeRoute_destination
                                    : controller.destinationLocation.value;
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
                                      context.l10n.safeRoute_selectRoute,
                                      style: TextStyle(
                                        fontFamily: FontFamily.interBold,
                                        fontSize: 13.sp.clamp(12.0, 14.5),
                                        fontWeight: FontWeight.w700,
                                        color: SafetyA4Colors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                if (!_isRoutePanelExpanded) ...[
                                  SizedBox(height: 2.h),
                                  Text(
                                    '$start → $dest',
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
                                _isRoutePanelExpanded = !_isRoutePanelExpanded),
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
                                    _isRoutePanelExpanded
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.tune_rounded,
                                    size: 16,
                                    color: SafetyA4Colors.primary,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    _isRoutePanelExpanded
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
                  if (_isRoutePanelExpanded) ...[
                    SizedBox(height: 8.h),
                    // Connected Start -> Destination Trip Planner Card
                    Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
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
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Vertical origin -> destination connector
                          Column(
                            children: [
                              Container(
                                width: 9.w,
                                height: 9.w,
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.success,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 1.5),
                                ),
                              ),
                              Container(
                                width: 2,
                                height: 20.h,
                                margin: EdgeInsets.symmetric(vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.border,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              Container(
                                width: 9.w,
                                height: 9.w,
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.danger,
                                  borderRadius: BorderRadius.circular(2.5.r),
                                  border: Border.all(
                                      color: Colors.white, width: 1.5),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              children: [
                                InkWell(
                                  onTap: () => _showRoutePlaceSearchSheet(
                                      controller,
                                      isStart: true),
                                  borderRadius: BorderRadius.circular(8.r),
                                  child: Padding(
                                    padding:
                                        EdgeInsets.symmetric(vertical: 2.h),
                                    child: Obx(() => Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                controller.startLocation.value
                                                        .isEmpty
                                                    ? context.l10n
                                                        .safeRoute_tapToSelectStart
                                                    : controller
                                                        .startLocation.value,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily:
                                                      FontFamily.interBold,
                                                  fontSize:
                                                      12.5.sp.clamp(11.5, 14.0),
                                                  fontWeight: FontWeight.w700,
                                                  color: SafetyA4Colors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 17.sp,
                                              color:
                                                  SafetyA4Colors.chevronMuted,
                                            ),
                                          ],
                                        )),
                                  ),
                                ),
                                const Divider(
                                    height: 8, color: SafetyA4Colors.divider),
                                InkWell(
                                  onTap: () => _showRoutePlaceSearchSheet(
                                      controller,
                                      isStart: false),
                                  borderRadius: BorderRadius.circular(8.r),
                                  child: Padding(
                                    padding:
                                        EdgeInsets.symmetric(vertical: 2.h),
                                    child: Obx(() => Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                controller.destinationLocation
                                                        .value.isEmpty
                                                    ? context.l10n
                                                        .safeRoute_tapToSelectDestination
                                                    : controller
                                                        .destinationLocation
                                                        .value,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontFamily:
                                                      FontFamily.interBold,
                                                  fontSize:
                                                      12.5.sp.clamp(11.5, 14.0),
                                                  fontWeight: FontWeight.w700,
                                                  color: SafetyA4Colors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 17.sp,
                                              color:
                                                  SafetyA4Colors.chevronMuted,
                                            ),
                                          ],
                                        )),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Material(
                            color: SafetyA4Colors.primarySoft,
                            borderRadius: BorderRadius.circular(10.r),
                            child: InkWell(
                              onTap: controller.swapLocations,
                              borderRadius: BorderRadius.circular(10.r),
                              child: const SizedBox(
                                width: 34,
                                height: 34,
                                child: Icon(
                                  Icons.swap_vert_rounded,
                                  color: SafetyA4Colors.primary,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 6.h),
                    // Floating transport mode bar
                    Obx(() => Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(3.5.w),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(13.r),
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
                              Expanded(
                                child: _routeModeChip(
                                  icon: Icons.directions_car_rounded,
                                  tooltip: context.l10n.safeRoute_modeDriving,
                                  selected:
                                      controller.routeMode.value == 'driving',
                                  onTap: () =>
                                      controller.setRouteMode('driving'),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: _routeModeChip(
                                  icon: Icons.two_wheeler_rounded,
                                  tooltip: context.l10n.safeRoute_modeBike,
                                  selected:
                                      controller.routeMode.value == 'bike',
                                  onTap: () => controller.setRouteMode('bike'),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: _routeModeChip(
                                  icon: Icons.directions_walk_rounded,
                                  tooltip: context.l10n.safeRoute_modeWalking,
                                  selected:
                                      controller.routeMode.value == 'walking',
                                  onTap: () =>
                                      controller.setRouteMode('walking'),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Expanded(
                                child: _routeModeChip(
                                  icon: Icons.directions_bike_rounded,
                                  tooltip: context.l10n.safeRoute_modeCycling,
                                  selected:
                                      controller.routeMode.value == 'cycling',
                                  onTap: () =>
                                      controller.setRouteMode('cycling'),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              _routeModeChip(
                                icon: Icons.polyline_rounded,
                                label: context.l10n.safeRoute_modeCustom,
                                tooltip: context.l10n.safeRoute_modeCustom,
                                selected:
                                    controller.routeMode.value == 'custom',
                                onTap: () => controller.setRouteMode('custom'),
                              ),
                            ],
                          ),
                        )),
                  ],
                  // Custom waypoint helper pill
                  Obx(() {
                    if (controller.routeMode.value != 'custom') {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      margin: EdgeInsets.only(top: 6.h),
                      padding:
                          EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: SafetyA4Colors.border),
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
                              context.l10n.safeRoute_tapMapWaypoints(
                                  controller.customWaypoints.length),
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 11.sp.clamp(10.5, 12.0),
                                color: SafetyA4Colors.textBody,
                              ),
                            ),
                          ),
                          if (controller.customWaypoints.isNotEmpty) ...[
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                              ),
                              onPressed: controller.removeLastCustomWaypoint,
                              child: Text(context.l10n.safeRoute_undo),
                            ),
                            TextButton(
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding: EdgeInsets.symmetric(horizontal: 8.w),
                              ),
                              onPressed: controller.clearCustomWaypoints,
                              child: Text(
                                context.l10n.safeRoute_clear,
                                style: const TextStyle(
                                    color: SafetyA4Colors.danger),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),

        // Floating Right Map Controls (Zoom In / Zoom Out / Fit Bounds)
        Obx(() {
          final hasBottomTray =
              controller.isFetchingRoutes.value || controller.routes.isNotEmpty;
          final bottomInset = MediaQuery.of(context).padding.bottom;
          return Positioned(
            right: 12.w,
            bottom: bottomInset + (hasBottomTray ? 162.h : 76.h),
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
                  _mapControlButton(
                    icon: Icons.add_rounded,
                    tooltip: context.l10n.safeRoute_zoomIn,
                    onTap: () => controller.zoomIn(isGroup: _isGroup),
                  ),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  _mapControlButton(
                    icon: Icons.remove_rounded,
                    tooltip: context.l10n.safeRoute_zoomOut,
                    onTap: () => controller.zoomOut(isGroup: _isGroup),
                  ),
                  const Divider(height: 1, color: SafetyA4Colors.divider),
                  _mapControlButton(
                    icon: Icons.fit_screen_rounded,
                    tooltip: context.l10n.safeRoute_fitRoute,
                    iconColor: SafetyA4Colors.primary,
                    onTap: () => controller.fitRouteBounds(isGroup: _isGroup),
                  ),
                ],
              ),
            ),
          );
        }),

        // Floating Bottom Route Options Carousel + Action Buttons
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
                  if (controller.isFetchingRoutes.value) {
                    return Padding(
                      padding: EdgeInsets.only(bottom: 8.h),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.w,
                          vertical: 10.h,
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: SafetyA4Colors.primary,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              context.l10n.safeRoute_findingBestRoutes,
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 12.sp.clamp(11.0, 13.0),
                                fontWeight: FontWeight.w600,
                                color: SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (controller.routes.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final activeRouteId = controller.selectedRouteId.value;
                  return Padding(
                    padding: EdgeInsets.only(bottom: 8.h),
                    child: SizedBox(
                      height: 78.h.clamp(70.0, 88.0),
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(
                            horizontal: 12.w, vertical: 3.h),
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: controller.routes.length,
                        separatorBuilder: (_, __) => SizedBox(width: 10.w),
                        itemBuilder: (_, idx) {
                          final r = controller.routes[idx];
                          final selected = activeRouteId == r.id;
                          return Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16.r),
                              onTap: () {
                                controller.selectRoute(r.id);
                                controller.fitRouteBounds(isGroup: _isGroup);
                              },
                              child: Container(
                                width: controller.routes.length == 1
                                    ? 320.w
                                    : 226.w,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 8.h,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? SafetyA4Colors.primarySoft
                                          .withValues(alpha: 0.98)
                                      : Colors.white.withValues(alpha: 0.96),
                                  borderRadius: BorderRadius.circular(16.r),
                                  border: Border.all(
                                    color: selected
                                        ? SafetyA4Colors.primary
                                        : SafetyA4Colors.border,
                                    width: selected ? 1.6 : 1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color.fromRGBO(23, 20, 43, 0.10),
                                      blurRadius: 12,
                                      offset: Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34.w,
                                      height: 34.w,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? SafetyA4Colors.primary
                                            : SafetyA4Colors.primarySoft,
                                        borderRadius:
                                            BorderRadius.circular(10.r),
                                      ),
                                      child: Icon(
                                        Icons.alt_route_rounded,
                                        size: 17.sp,
                                        color: selected
                                            ? Colors.white
                                            : SafetyA4Colors.primary,
                                      ),
                                    ),
                                    SizedBox(width: 10.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  r.name,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontFamily:
                                                        FontFamily.interBold,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12.5
                                                        .sp
                                                        .clamp(11.5, 14.0),
                                                    color: SafetyA4Colors
                                                        .textPrimary,
                                                  ),
                                                ),
                                              ),
                                              if (r.recommended) ...[
                                                SizedBox(width: 5.w),
                                                Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: 5.w,
                                                    vertical: 1.5.h,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: SafetyA4Colors
                                                        .success
                                                        .withValues(
                                                            alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6.r),
                                                  ),
                                                  child: Text(
                                                    context.l10n.safeRoute_best,
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize:
                                                          9.sp.clamp(8.5, 10.0),
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: SafetyA4Colors
                                                          .success,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          SizedBox(height: 2.h),
                                          Text(
                                            context.l10n.safeRoute_distanceEta(
                                                r.distanceKm.toString(),
                                                r.etaMin),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                                  FontFamily.interMedium,
                                              fontSize: 11.sp.clamp(10.0, 12.0),
                                              color:
                                                  SafetyA4Colors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 6.w),
                                    Container(
                                      width: 20.w,
                                      height: 20.w,
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? SafetyA4Colors.primaryDark
                                            : Colors.transparent,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selected
                                              ? SafetyA4Colors.primaryDark
                                              : SafetyA4Colors.border,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: selected
                                          ? const Icon(Icons.check_rounded,
                                              color: Colors.white, size: 13)
                                          : null,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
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

  Widget _mapControlButton({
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

  Widget _routeModeChip({
    required IconData icon,
    String? label,
    required String tooltip,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final hasLabel = label != null && label.isNotEmpty;
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            horizontal: hasLabel ? 12.w : 8.w,
            vertical: 7.h,
          ),
          decoration: BoxDecoration(
            color: selected ? SafetyA4Colors.primaryDark : Colors.transparent,
            borderRadius: BorderRadius.circular(10.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: hasLabel ? 15.sp : 18.sp,
                color: selected ? Colors.white : SafetyA4Colors.textSecondary,
              ),
              if (hasLabel) ...[
                SizedBox(width: 5.w),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 11.5.sp.clamp(11.0, 13.0),
                    fontWeight: FontWeight.w700,
                    color:
                        selected ? Colors.white : SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep3Corridor() {
    return Padding(
      key: const ValueKey('route_step_2'),
      padding: EdgeInsets.all(14.w.clamp(12.0, 20.0)),
      child: Obx(() {
        final idx = _isGroup
            ? controller.groupDeviationIndex.value
            : controller.individualDeviationIndex.value;
        final val = controller.deviationOptions[idx];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18.r),
                      border: Border.all(color: SafetyA4Colors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: GoogleMap(
                      key: ValueKey('corridor_map_$_isGroup'),
                      initialCameraPosition: CameraPosition(
                          target: controller.startLatLng, zoom: 12.2),
                      onMapCreated: (m) =>
                          controller.onMapCreated(m, isGroup: _isGroup),
                      markers: controller.routeMarkers,
                      polylines: controller.currentPolylines,
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                      mapToolbarEnabled: false,
                    ),
                  ),
                  Positioned(
                    top: 10.h,
                    left: 10.w,
                    child: Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(10.r),
                        border: Border.all(color: SafetyA4Colors.border),
                      ),
                      child: Text(
                        context.l10n.safeRoute_allowedCorridor,
                        style: TextStyle(
                          fontFamily: FontFamily.interSemiBold,
                          fontSize: 10.5.sp.clamp(10.0, 11.5),
                          fontWeight: FontWeight.w600,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10.h,
                    right: 10.w,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(10.r),
                      child: InkWell(
                        onTap: () =>
                            controller.fitRouteBounds(isGroup: _isGroup),
                        borderRadius: BorderRadius.circular(10.r),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10.r),
                            border: Border.all(color: SafetyA4Colors.border),
                          ),
                          child: const Icon(
                            Icons.fit_screen_rounded,
                            size: 18,
                            color: SafetyA4Colors.primary,
                          ),
                        ),
                      ),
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
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        context.l10n.safeRoute_allowedDeviation,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 13.5.sp.clamp(12.5, 14.5),
                          fontWeight: FontWeight.w700,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: SafetyA4Colors.primarySoft,
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          controller.formatDeviation(val),
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 12.sp.clamp(11.0, 13.5),
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4.5,
                      activeTrackColor: SafetyA4Colors.primary,
                      inactiveTrackColor: SafetyA4Colors.primarySoft,
                      thumbColor: SafetyA4Colors.primaryDark,
                      overlayColor:
                          SafetyA4Colors.primary.withValues(alpha: 0.14),
                      tickMarkShape: const RoundSliderTickMarkShape(
                        tickMarkRadius: 2.5,
                      ),
                      activeTickMarkColor: Colors.white,
                      inactiveTickMarkColor:
                          SafetyA4Colors.primary.withValues(alpha: 0.35),
                    ),
                    child: Slider(
                      value: idx.toDouble(),
                      min: 0,
                      max: (controller.deviationOptions.length - 1).toDouble(),
                      divisions: controller.deviationOptions.length - 1,
                      onChanged: (v) => controller.onDeviationSlider(
                        v,
                        isGroup: _isGroup,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children:
                        List.generate(controller.deviationOptions.length, (i) {
                      final d = controller.deviationOptions[i];
                      final isSelected = idx == i;
                      return Text(
                        controller.formatDeviation(d),
                        style: TextStyle(
                          fontFamily: isSelected
                              ? FontFamily.interBold
                              : FontFamily.interMedium,
                          fontSize: 9.5.sp.clamp(9.0, 11.0),
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? SafetyA4Colors.primaryDark
                              : SafetyA4Colors.textSecondary,
                        ),
                      );
                    }),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    context.l10n.safeRoute_corridorAlertDesc(
                        controller.formatDeviation(val)),
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 11.5.sp.clamp(11.0, 12.5),
                      color: SafetyA4Colors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildStep4Review() {
    return Obx(() {
      final targetLabel = _isGroup
          ? controller.selectedGroup.value
          : controller.selectedMember.value;
      final r = controller.selectedRoute;
      final dev = controller.formatDeviation(
        controller.deviationFor(isGroup: _isGroup),
      );
      final String modeLabel;
      switch (controller.routeMode.value) {
        case 'bike':
          modeLabel = context.l10n.safeRoute_modeBike;
          break;
        case 'walking':
          modeLabel = context.l10n.safeRoute_modeWalking;
          break;
        case 'cycling':
          modeLabel = context.l10n.safeRoute_modeCycling;
          break;
        case 'custom':
          modeLabel = context.l10n.safeRoute_modeCustom;
          break;
        default:
          modeLabel = context.l10n.safeRoute_modeDriving;
      }

      final timerText =
          formatNotificationTimer(controller.notificationTimerMinutes.value);

      return Column(
        key: const ValueKey('route_step_3'),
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
                          targetLabel,
                        ),
                      ),
                      _summaryRow(
                        context.l10n.safeRoute_summaryRoute,
                        '${controller.startLocation.value} → ${controller.destinationLocation.value} (${r.name})',
                      ),
                      _summaryRow(
                        context.l10n.safeRoute_summaryMode,
                        context.l10n.safeRoute_summaryModeValue(
                          modeLabel,
                          r.distanceKm.toString(),
                          r.etaMin,
                        ),
                      ),
                      _summaryRow(context.l10n.safeRoute_allowedDeviation, dev),
                      _summaryRow('Notification Timer', timerText),
                      _summaryRow(
                        context.l10n.safeRoute_summaryAlertTrigger,
                        context.l10n.safeRoute_summaryAlertTriggerDesc,
                      ),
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
                        Icons.schedule_rounded,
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
                            'Route Start & Active Time',
                            style: TextStyle(
                              fontFamily: FontFamily.interBold,
                              fontSize: 13.5.sp.clamp(12.5, 15.0),
                              fontWeight: FontWeight.w700,
                              color: SafetyA4Colors.textPrimary,
                            ),
                          ),
                          Text(
                            'Creator gets notified when route starts at this time',
                            style: TextStyle(
                              fontFamily: FontFamily.interRegular,
                              fontSize: 11.5.sp.clamp(11.0, 12.5),
                              color: SafetyA4Colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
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
                              Text('Start Time', style: TextStyle(fontSize: 10.5.sp, color: SafetyA4Colors.textSecondary)),
                              SizedBox(height: 2.h),
                              Text(controller.startTime.value, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: InkWell(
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
                              Text('End Time', style: TextStyle(fontSize: 10.5.sp, color: SafetyA4Colors.textSecondary)),
                              SizedBox(height: 2.h),
                              Text(controller.endTime.value, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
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
                                : (widget.editingRoute != null
                                    ? 'Update Safe Route'
                                    : context.l10n.safeRoute_createTitle),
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
            width: 96.w,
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
}

void _showRoutePlaceSearchSheet(SafeRouteController controller,
    {required bool isStart}) {
  final l10n = Get.context?.l10n ?? appL10n;
  final TextEditingController qCtrl = TextEditingController();
  final RxList<Map<String, dynamic>> results = <Map<String, dynamic>>[].obs;
  final RxBool searching = false.obs;
  Timer? debounceTimer;

  Get.bottomSheet(
    Material(
      color: Colors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isStart
                ? l10n.safeRoute_selectStartLocation
                : l10n.safeRoute_selectDestination,
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 10.h),
          TextField(
            controller: qCtrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: l10n.safeRoute_searchPlaceHint,
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: SafeColors.searchBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) {
              debounceTimer?.cancel();
              if (val.trim().length < 2) {
                results.clear();
                return;
              }
              debounceTimer =
                  Timer(const Duration(milliseconds: 350), () async {
                searching.value = true;
                final list = await controller.searchPlaces(val);
                results.assignAll(list);
                searching.value = false;
              });
            },
          ),
          SizedBox(height: 8.h),
          ListTile(
            dense: true,
            leading: const Icon(Icons.my_location, color: SafeColors.primary),
            title: Text(l10n.safeRoute_useCurrentLocation,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              debounceTimer?.cancel();
              Get.back();
              await controller.useCurrentLocation(isStart: isStart);
            },
          ),
          const Divider(height: 1),
          SizedBox(height: 6.h),
          Obx(() {
            if (searching.value) {
              return const Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator());
            }
            if (results.isEmpty) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.safeRoute_searchPlaceEmpty),
              );
            }
            return Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: results.length,
                itemBuilder: (_, idx) {
                  final item = results[idx];
                  return ListTile(
                    leading: Icon(
                        isStart ? Icons.trip_origin : Icons.location_on,
                        color: SafeColors.primary),
                    title: Text(
                      (item['title'] ?? item['name'] ?? '').toString(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      (item['subtitle'] ?? '').toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.sp),
                    ),
                    onTap: () async {
                      debounceTimer?.cancel();
                      Get.back();
                      if (isStart) {
                        await controller.setStartPlace(
                            item['name'], item['lat'], item['lng']);
                      } else {
                        await controller.setDestinationPlace(
                            item['name'], item['lat'], item['lng']);
                      }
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
    isScrollControlled: true,
  );
}
