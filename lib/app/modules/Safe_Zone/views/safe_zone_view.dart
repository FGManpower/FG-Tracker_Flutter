import 'dart:math';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_zone_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeZoneView extends StatefulWidget {
  const SafeZoneView({Key? key}) : super(key: key);

  @override
  State<SafeZoneView> createState() => _SafeZoneViewState();
}

class _SafeZoneViewState extends State<SafeZoneView> {
  final SafeZoneController controller = Get.put(SafeZoneController());
  final TextEditingController _zoneNameController = TextEditingController();
  int _currentStep = 0;
  bool _isGroup = false;

  static const _stepTitles = ['Target', 'Boundary', 'Rules', 'Activate'];

  @override
  void dispose() {
    _zoneNameController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep == 0) {
      if (_isGroup && controller.selectedGroupId.value == null) {
        Get.snackbar('Select Group', 'Please select a group you admin.');
        return;
      }
      if (!_isGroup && controller.selectedTargetUserId.value == null) {
        Get.snackbar('Select Member', 'Please select a member to monitor.');
        return;
      }
    } else if (_currentStep == 1) {
      if (controller.isPolygonMode.value && controller.polygonPoints.length < 3) {
        Get.snackbar('Polygon Boundary', 'Tap at least 3 corners on the map.');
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
    );
    if (ok && mounted) {
      Get.back();
      Get.snackbar(
        'Safe Zone Activated',
        'Safe Zone created and live monitoring has started.',
        backgroundColor: Colors.green.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 3),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: const SafeAppBar(
        title: 'Create Safe Zone',
        subtitle: '4-step guided geofence setup',
      ),
      body: Column(
        children: [
          _buildStepIndicator(),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(16.w),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _buildCurrentStep(),
              ),
            ),
          ),
          _buildBottomNavBar(),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      child: Row(
        children: List.generate(_stepTitles.length, (index) {
          final isActive = index == _currentStep;
          final isDone = index < _currentStep;
          return Expanded(
            child: GestureDetector(
              onTap: index < _currentStep ? () => setState(() => _currentStep = index) : null,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 3.h,
                          color: index == 0
                              ? Colors.transparent
                              : (isDone || isActive ? SafeColors.primary : Colors.grey.shade300),
                        ),
                      ),
                      CircleAvatar(
                        radius: 13.r,
                        backgroundColor: isDone || isActive ? SafeColors.primary : Colors.grey.shade200,
                        child: isDone
                            ? Icon(Icons.check, size: 14.sp, color: Colors.white)
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  fontSize: 12.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isActive ? Colors.white : Colors.grey.shade600,
                                ),
                              ),
                      ),
                      Expanded(
                        child: Container(
                          height: 3.h,
                          color: index == _stepTitles.length - 1
                              ? Colors.transparent
                              : (isDone ? SafeColors.primary : Colors.grey.shade300),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    _stepTitles[index],
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                      color: isActive ? SafeColors.primary : Colors.grey.shade600,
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
        Container(
          padding: EdgeInsets.all(4.w),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: SafeColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _modeTab(
                  label: 'Single User',
                  icon: Icons.person_outline,
                  selected: !_isGroup,
                  onTap: () => setState(() => _isGroup = false),
                ),
              ),
              Expanded(
                child: _modeTab(
                  label: 'Group',
                  icon: Icons.groups_outlined,
                  selected: _isGroup,
                  onTap: () => setState(() => _isGroup = true),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        Text(
          _isGroup ? 'Select Group to Monitor' : 'Select Member to Monitor',
          style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 10.h),
        Obx(() {
          if (controller.isLoadingTargets.value) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (controller.targetsError.value != null) {
            return _emptyTargetCard('Failed to load: ${controller.targetsError.value}');
          }
          if (!_isGroup) {
            if (controller.availableMembers.isEmpty) {
              return _emptyTargetCard('No members found. Pull to refresh or check your groups.');
            }
            return Column(
              children: controller.availableMembers.map((m) {
                final selected = controller.selectedTargetUserId.value == m.userId;
                return _targetTile(
                  title: m.name,
                  subtitle: m.locationSharing
                      ? m.mobileNo
                      : 'Location Disabled (Private Mode)',
                  icon: m.locationSharing ? Icons.person : Icons.location_off,
                  selected: selected,
                  disabled: !m.locationSharing,
                  onTap: m.locationSharing ? () => controller.selectMember(m) : null,
                );
              }).toList(),
            );
          } else {
            if (controller.availableGroups.isEmpty) {
              return _emptyTargetCard('No admin groups found. Create a group first.');
            }
            final groupMembers = controller.membersForSelectedGroup;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ...controller.availableGroups.map((g) {
                  final selected = controller.selectedGroupId.value == g.id;
                  return _targetTile(
                    title: g.groupName,
                    subtitle: 'Tap to select & choose members below',
                    icon: Icons.group,
                    selected: selected,
                    onTap: () => controller.selectGroup(g),
                  );
                }),
                if (controller.selectedGroupId.value != null && groupMembers.isNotEmpty) ...[
                  SizedBox(height: 12.h),
                  Text(
                    'Select Members in Group (${controller.selectedGroupMemberIds.length} selected)',
                    style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8.h),
                  ...groupMembers.map((m) {
                    final checked = controller.selectedGroupMemberIds.contains(m.userId);
                    return Opacity(
                      opacity: m.locationSharing ? 1.0 : 0.55,
                      child: CheckboxListTile(
                        value: m.locationSharing && checked,
                        onChanged: m.locationSharing
                            ? (_) => controller.toggleGroupMember(m.userId)
                            : null,
                        title: Text(m.name, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          m.locationSharing ? m.mobileNo : 'Location Disabled (Private Mode)',
                          style: TextStyle(
                            fontSize: 11.sp,
                            color: m.locationSharing ? Colors.grey.shade600 : Colors.red.shade700,
                          ),
                        ),
                        activeColor: SafeColors.primary,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8.w),
                      ),
                    );
                  }),
                ],
              ],
            );
          }
        }),
      ],
    );
  }

  Widget _buildStep2Boundary() {
    return Column(
      key: const ValueKey('step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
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
                    fillColor: SafeColors.primary.withOpacity(0.18),
                    strokeColor: isPoly ? SafeColors.primary : Colors.transparent,
                    strokeWidth: isPoly ? 2 : 0,
                  ),
                }
              : {};

          final Set<Polyline> polylines = !isPoly && points.isNotEmpty
              ? {
                  Polyline(
                    polylineId: PolylineId('dash_$radius'),
                    points: List<LatLng>.from(points)..add(points.first),
                    color: SafeColors.primary,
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
                      infoWindow: InfoWindow(title: 'Corner ${i + 1} (Drag to move)'),
                      onDragEnd: (newPos) {
                        if (i < controller.polygonPoints.length) {
                          controller.polygonPoints[i] = newPos;
                        }
                      },
                      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                    ),
                }
              : {
                  Marker(
                    markerId: const MarkerId('center'),
                    position: pos,
                    draggable: true,
                    infoWindow: const InfoWindow(title: 'Zone Center (Drag to move)'),
                    onDragEnd: (newPos) {
                      controller.selectedLocation.value = newPos;
                    },
                    icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueViolet),
                  ),
                };

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Circle'),
                    selected: !isPoly,
                    onSelected: (_) => controller.isPolygonMode.value = false,
                  ),
                  SizedBox(width: 8.w),
                  ChoiceChip(
                    label: Text('Polygon (${controller.polygonPoints.length} pts)'),
                    selected: isPoly,
                    onSelected: (_) => controller.isPolygonMode.value = true,
                  ),
                  const Spacer(),
                  ActionChip(
                    avatar: const Icon(Icons.my_location, size: 16, color: SafeColors.primary),
                    label: Text('Current', style: TextStyle(fontSize: 11.sp)),
                    onPressed: () => controller.useCurrentLocation(isGroup: _isGroup),
                  ),
                  if (isPoly && controller.polygonPoints.isNotEmpty) ...[
                    TextButton(
                      onPressed: () => controller.polygonPoints.removeLast(),
                      child: const Text('Undo'),
                    ),
                    TextButton(
                      onPressed: () => controller.polygonPoints.clear(),
                      child: const Text('Clear', style: TextStyle(color: Colors.red)),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 8.h),
              if (controller.isSearching.value)
                const Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (controller.suggestions.isNotEmpty)
                Container(
                  margin: EdgeInsets.only(bottom: 8.h),
                  constraints: BoxConstraints(maxHeight: 190.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: SafeColors.border),
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: controller.suggestions.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade200),
                    itemBuilder: (_, idx) {
                      final s = controller.suggestions[idx];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.location_on, size: 18, color: SafeColors.primary),
                        title: Text(
                          s.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          s.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11.sp),
                        ),
                        onTap: () => controller.selectSuggestion(s),
                      );
                    },
                  ),
                ),
              SafeMapCard(
                showContainer: false,
                mapKey: ValueKey('wizard_zone_${_isGroup}_${isPoly}_$radius'),
                searchController: controller.searchController,
                onSearchSubmit: (val) => controller.searchLocation(val),
                onClearSearch: controller.clearSearch,
                onMapCreated: (m) => controller.onMapCreated(m, isGroup: _isGroup),
                onMapTap: isPoly ? (pt) => controller.polygonPoints.add(pt) : null,
                onRecenter: () => controller.reCenterMap(isGroup: _isGroup),
                onZoomIn: () => controller.zoomIn(isGroup: _isGroup),
                onZoomOut: () => controller.zoomOut(isGroup: _isGroup),
                initialCamera: CameraPosition(
                  target: pos,
                  zoom: controller.getZoomLevel(radius),
                ),
                mapHeight: 270,
                markers: markers,
                polygons: polygons,
                polylines: polylines,
              ),
              if (!isPoly) ...[
                SizedBox(height: 10.h),
                Text(
                  'Zone Radius (${controller.formatRadius(radius)})',
                  style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 6.h,
                  children: List.generate(controller.radiusOptions.length, (idx) {
                    final rVal = controller.radiusOptions[idx];
                    final isSelected = (_isGroup
                            ? controller.groupRadiusIndex.value
                            : controller.individualRadiusIndex.value) ==
                        idx;
                    return ChoiceChip(
                      label: Text(controller.formatRadius(rVal), style: TextStyle(fontSize: 11.sp)),
                      selected: isSelected,
                      selectedColor: SafeColors.primary.withOpacity(0.18),
                      onSelected: (_) => controller.onSliderChanged(idx.toDouble(), isGroup: _isGroup),
                    );
                  }),
                ),
              ],
              if (isPoly) ...[
                Padding(
                  padding: EdgeInsets.only(top: 8.h),
                  child: Text(
                    'Tap map to add corners • Drag markers to move • Tap × below to remove',
                    style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade700),
                  ),
                ),
                if (controller.polygonPoints.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Wrap(
                    spacing: 6.w,
                    runSpacing: 6.h,
                    children: List.generate(controller.polygonPoints.length, (idx) {
                      return InputChip(
                        label: Text('Corner ${idx + 1}', style: TextStyle(fontSize: 11.sp)),
                        onDeleted: () => controller.polygonPoints.removeAt(idx),
                        deleteIconColor: Colors.red,
                      );
                    }),
                  ),
                ],
              ],
            ],
          );
        }),
      ],
    );
  }

  Widget _buildStep3Rules() {
    const dayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Column(
      key: const ValueKey('step_2'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          if (controller.isPolygonMode.value) {
            return Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: SafeColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.polyline, color: SafeColors.primary),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Text(
                      'Custom Polygon (${controller.polygonPoints.length} vertices) — radius not required.',
                      style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            );
          }

          final idx = _isGroup
              ? controller.groupRadiusIndex.value
              : controller.individualRadiusIndex.value;
          final radius = controller.radiusOptions[idx];
          return SafeCard(
            title: 'Zone Radius (${controller.formatRadius(radius)})',
            innerCard: true,
            child: Column(
              children: [
                Slider(
                  value: idx.toDouble(),
                  min: 0,
                  max: 6,
                  divisions: 6,
                  activeColor: SafeColors.primary,
                  onChanged: (v) => controller.onSliderChanged(v, isGroup: _isGroup),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: controller.radiusOptions
                      .map((r) => Text(controller.formatRadius(r), style: TextStyle(fontSize: 10.sp)))
                      .toList(),
                ),
              ],
            ),
          );
        }),
        SizedBox(height: 16.h),
        SafeCard(
          title: 'Active Time Schedule (Optional)',
          innerCard: true,
          child: Obx(() {
            final enabled = controller.scheduleEnabled.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      enabled ? 'Active during selected hours' : 'Active 24/7 (Always)',
                      style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w500),
                    ),
                    Switch(
                      value: enabled,
                      activeColor: SafeColors.primary,
                      onChanged: (v) => controller.scheduleEnabled.value = v,
                    ),
                  ],
                ),
                if (enabled) ...[
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(hour: 9, minute: 0),
                            );
                            if (picked != null) {
                              controller.startTime.value =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                          child: Text('Start: ${controller.startTime.value}'),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: const TimeOfDay(hour: 18, minute: 0),
                            );
                            if (picked != null) {
                              controller.endTime.value =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                            }
                          },
                          child: Text('End: ${controller.endTime.value}'),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 6.w,
                    children: List.generate(7, (dayIdx) {
                      final selected = controller.activeDays.contains(dayIdx);
                      return FilterChip(
                        label: Text(dayLabels[dayIdx], style: TextStyle(fontSize: 11.sp)),
                        selected: selected,
                        onSelected: (val) {
                          if (val) {
                            if (!controller.activeDays.contains(dayIdx)) {
                              controller.activeDays.add(dayIdx);
                            }
                          } else {
                            controller.activeDays.remove(dayIdx);
                          }
                        },
                      );
                    }),
                  ),
                ],
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _buildStep4Review() {
    return Obx(() {
      final targetLabel = _isGroup
          ? controller.selectedGroup.value
          : controller.selectedIndividualMember.value;
      final shapeText = controller.isPolygonMode.value
          ? 'Polygon (${controller.polygonPoints.length} corners)'
          : 'Circle (${controller.formatRadius(controller.radiusFor(isGroup: _isGroup))})';
      final schedText = controller.scheduleEnabled.value
          ? '${controller.startTime.value} - ${controller.endTime.value}'
          : '24/7 Always Active';

      return Column(
        key: const ValueKey('step_3'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SafeCard(
            title: 'Zone Name',
            innerCard: true,
            child: TextField(
              controller: _zoneNameController,
              decoration: InputDecoration(
                hintText: controller.locationName.value.isNotEmpty
                    ? controller.locationName.value
                    : 'e.g. Mumbai Office, Home',
                filled: true,
                fillColor: SafeColors.searchBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.r),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(height: 16.h),
          SafeCard(
            title: 'Live Preview Summary',
            innerCard: true,
            child: Column(
              children: [
                _summaryRow('Target', '${_isGroup ? 'Group' : 'Single'}: $targetLabel'),
                _summaryRow('Location', controller.locationName.value),
                _summaryRow('Boundary', shapeText),
                _summaryRow('Schedule', schedText),
                _summaryRow('Alert Trigger', 'Notifies Admin when member exits zone'),
              ],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildBottomNavBar() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          if (_currentStep > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _prevStep,
                style: OutlinedButton.styleFrom(
                  padding: EdgeInsets.symmetric(vertical: 13.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                child: const Text('Back'),
              ),
            ),
          if (_currentStep > 0) SizedBox(width: 12.w),
          Expanded(
            flex: 2,
            child: Obx(() {
              final saving = controller.isSaving.value;
              return ElevatedButton(
                onPressed: saving ? null : (_currentStep < 3 ? _nextStep : _activate),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafeColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 13.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text(
                  saving
                      ? 'Saving...'
                      : _currentStep < 3
                          ? 'Continue'
                          : 'Save & Activate Zone',
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
                ),
              );
            }),
          ),
        ],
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
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? SafeColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18.sp, color: selected ? Colors.white : Colors.grey.shade700),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _targetTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    bool disabled = false,
    VoidCallback? onTap,
  }) {
    return Opacity(
      opacity: disabled ? 0.55 : 1.0,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: EdgeInsets.only(bottom: 10.h),
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFEDE9FE) : Colors.white,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: selected ? SafeColors.primary : SafeColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: disabled
                    ? Colors.red.shade50
                    : (selected ? SafeColors.primary : SafeColors.searchBg),
                child: Icon(
                  icon,
                  color: disabled ? Colors.red : (selected ? Colors.white : SafeColors.primary),
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: disabled ? Colors.red.shade700 : Colors.grey.shade600,
                        ),
                      ),
                  ],
                ),
              ),
              if (selected && !disabled) const Icon(Icons.check_circle, color: SafeColors.primary),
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        children: [
          Text(msg, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
          SizedBox(height: 10.h),
          TextButton(
            onPressed: controller.loadMonitorTargets,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90.w,
            child: Text(label, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600)),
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
      final double pLat = asin(sin(latRad) * cos(d) + cos(latRad) * sin(d) * cos(bearing));
      final double pLng = lngRad + atan2(sin(bearing) * sin(d) * cos(latRad), cos(d) - sin(latRad) * sin(pLat));
      points.add(LatLng(pLat * 180 / pi, pLng * 180 / pi));
    }
    return points;
  }
}
