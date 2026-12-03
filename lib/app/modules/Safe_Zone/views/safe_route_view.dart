import 'dart:async';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safe_route_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SafeRouteView extends StatefulWidget {
  const SafeRouteView({Key? key}) : super(key: key);

  @override
  State<SafeRouteView> createState() => _SafeRouteViewState();
}

class _SafeRouteViewState extends State<SafeRouteView> {
  final SafeRouteController controller = Get.put(SafeRouteController());
  int _currentStep = 0;
  bool _isGroup = false;

  static const _stepTitles = ['Target', 'Route', 'Corridor', 'Activate'];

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
    final ok = await controller.saveAndActivateSafeRoute(isGroup: _isGroup);
    if (ok && mounted) {
      Get.back();
      Get.snackbar(
        'Safe Route Activated',
        'Safe Route created and live monitoring has started.',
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
        title: 'Create Safe Route',
        subtitle: '4-step guided route setup',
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
          _isGroup ? 'Select Group for Route' : 'Select Member for Route',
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
              return _emptyTargetCard('No members found.');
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

  Widget _buildStep2RouteSelection() {
    return Column(
      key: const ValueKey('route_step_1'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SafeCard(
          title: 'Start & Destination',
          innerCard: true,
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => _showRoutePlaceSearchSheet(controller, isStart: true),
                  child: Obx(() => SafeLocationInput(
                        label: 'Start',
                        value: controller.startLocation.value,
                        dotColor: Colors.green,
                      )),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.swap_horiz, color: SafeColors.primary),
                onPressed: controller.swapLocations,
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => _showRoutePlaceSearchSheet(controller, isStart: false),
                  child: Obx(() => SafeLocationInput(
                        label: 'Destination',
                        value: controller.destinationLocation.value,
                        dotColor: Colors.red,
                      )),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        Obx(() => Row(
              children: [
                ChoiceChip(
                  avatar: const Icon(Icons.directions_car, size: 16),
                  label: const Text('Driving'),
                  selected: controller.routeMode.value == 'driving',
                  onSelected: (_) => controller.setRouteMode('driving'),
                ),
                SizedBox(width: 8.w),
                ChoiceChip(
                  avatar: const Icon(Icons.directions_walk, size: 16),
                  label: const Text('Walking'),
                  selected: controller.routeMode.value == 'walking',
                  onSelected: (_) => controller.setRouteMode('walking'),
                ),
                SizedBox(width: 8.w),
                ChoiceChip(
                  avatar: const Icon(Icons.directions_bike, size: 16),
                  label: const Text('Cycling'),
                  selected: controller.routeMode.value == 'cycling',
                  onSelected: (_) => controller.setRouteMode('cycling'),
                ),
              ],
            )),
        SizedBox(height: 10.h),
        Obx(() => SizedBox(
              height: 220.h,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14.r),
                child: GoogleMap(
                  key: ValueKey('route_map_${controller.routeRevision.value}_${controller.selectedRouteId.value}'),
                  initialCameraPosition: CameraPosition(target: controller.startLatLng, zoom: 12.2),
                  onMapCreated: (m) => controller.onMapCreated(m, isGroup: _isGroup),
                  markers: controller.routeMarkers,
                  polylines: controller.currentPolylines,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                ),
              ),
            )),
        SizedBox(height: 14.h),
        Obx(() {
          if (controller.isFetchingRoutes.value) {
            return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Route Option', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 8.h),
              ...controller.routes.map((r) {
                final selected = controller.selectedRouteId.value == r.id;
                return GestureDetector(
                  onTap: () {
                    controller.selectRoute(r.id);
                    controller.fitRouteBounds(isGroup: _isGroup);
                  },
                  child: Container(
                    margin: EdgeInsets.only(bottom: 8.h),
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: selected ? const Color(0xFFEDE9FE) : Colors.white,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: selected ? SafeColors.primary : SafeColors.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.route, color: selected ? SafeColors.primary : Colors.grey),
                            SizedBox(width: 10.w),
                            Text(r.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp)),
                            if (r.recommended) ...[
                              SizedBox(width: 6.w),
                              Container(
                                padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 2.h),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(6.r),
                                ),
                                child: Text('Recommended', style: TextStyle(fontSize: 10.sp, color: Colors.green.shade700)),
                              ),
                            ],
                          ],
                        ),
                        Text('${r.distanceKm} km • ${r.etaMin} min', style: TextStyle(fontSize: 12.sp)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildStep3Corridor() {
    return Obx(() {
      final idx = _isGroup
          ? controller.groupDeviationIndex.value
          : controller.individualDeviationIndex.value;
      final val = controller.deviationOptions[idx];
      return SafeCard(
        key: const ValueKey('route_step_2'),
        title: 'Allowed Deviation Limit (${controller.formatDeviation(val)})',
        innerCard: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'If a member moves more than ${controller.formatDeviation(val)} off the selected route for 3 consecutive pings, an alert is sent to you.',
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
            ),
            SizedBox(height: 12.h),
            Slider(
              value: idx.toDouble(),
              min: 0,
              max: 6,
              divisions: 6,
              activeColor: SafeColors.primary,
              onChanged: (v) => controller.onDeviationSlider(v, isGroup: _isGroup),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: controller.deviationOptions
                  .map((d) => Text(controller.formatDeviation(d), style: TextStyle(fontSize: 10.sp)))
                  .toList(),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildStep4Review() {
    return Obx(() {
      final targetLabel = _isGroup ? controller.selectedGroup.value : controller.selectedMember.value;
      final r = controller.selectedRoute;
      final dev = controller.formatDeviation(controller.deviationFor(isGroup: _isGroup));

      return SafeCard(
        key: const ValueKey('route_step_3'),
        title: 'Live Preview Summary',
        innerCard: true,
        child: Column(
          children: [
            _summaryRow('Target', '${_isGroup ? 'Group' : 'Single'}: $targetLabel'),
            _summaryRow('Origin', controller.startLocation.value),
            _summaryRow('Destination', controller.destinationLocation.value),
            _summaryRow('Selected Route', '${r.name} (${r.distanceKm} km, ${r.etaMin} min)'),
            _summaryRow('Corridor Limit', dev),
            _summaryRow('Alert Trigger', 'Notifies Admin on route deviation or arrival'),
          ],
        ),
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
                          : 'Save & Activate Route',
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
          SizedBox(height: 8.h),
          ListTile(
            dense: true,
            leading: const Icon(Icons.my_location, color: SafeColors.primary),
            title: const Text('Use Current Location', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              debounceTimer?.cancel();
              Get.back();
              await controller.useCurrentLocation(isStart: isStart);
            },
          ),
          const Divider(height: 1),
          SizedBox(height: 6.h),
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
            width: 100.w,
            child: Text(label, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
          ),
          Expanded(
            child: Text(value, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

void _showRoutePlaceSearchSheet(SafeRouteController controller, {required bool isStart}) {
  final TextEditingController qCtrl = TextEditingController();
  final RxList<Map<String, dynamic>> results = <Map<String, dynamic>>[].obs;
  final RxBool searching = false.obs;
  Timer? debounceTimer;

  Get.bottomSheet(
    Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            isStart ? 'Select Start Location' : 'Select Destination',
            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8.h),
          ListTile(
            dense: true,
            leading: const Icon(Icons.my_location, color: SafeColors.primary),
            title: const Text('Use Current Location', style: TextStyle(fontWeight: FontWeight.w600)),
            onTap: () async {
              debounceTimer?.cancel();
              Get.back();
              await controller.useCurrentLocation(isStart: isStart);
            },
          ),
          const Divider(height: 1),
          SizedBox(height: 6.h),
          TextField(
            controller: qCtrl,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search area, city, state, country or pincode...',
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
              debounceTimer = Timer(const Duration(milliseconds: 350), () async {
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
            title: const Text('Use Current Location', style: TextStyle(fontWeight: FontWeight.w600)),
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
              return const Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator());
            }
            if (results.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Search by area, city, state, country, or pincode'),
              );
            }
            return Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: results.length,
                itemBuilder: (_, idx) {
                  final item = results[idx];
                  return ListTile(
                    leading: Icon(isStart ? Icons.trip_origin : Icons.location_on, color: SafeColors.primary),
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
                        await controller.setStartPlace(item['name'], item['lat'], item['lng']);
                      } else {
                        await controller.setDestinationPlace(item['name'], item['lat'], item['lng']);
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
    isScrollControlled: true,
  );
}
