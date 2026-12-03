import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class SafeSavedItemsScreen extends StatefulWidget {
  final int initialTabIndex;

  const SafeSavedItemsScreen({super.key, this.initialTabIndex = 0});

  @override
  State<SafeSavedItemsScreen> createState() => _SafeSavedItemsScreenState();
}

class _SafeSavedItemsScreenState extends State<SafeSavedItemsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  String _roleFilter = 'all'; // 'all' | 'created_by_me' | 'assigned_to_me'
  List<SafeZoneModel> _zones = [];
  List<SafeRouteModel> _routes = [];
  List<SafeAlertModel> _alerts = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        SafeModuleRepo.getSafeZones().catchError((_) => <SafeZoneModel>[]),
        SafeModuleRepo.getSafeRoutes().catchError((_) => <SafeRouteModel>[]),
        SafeModuleRepo.getAlerts().catchError((_) => <SafeAlertModel>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _zones = results[0] as List<SafeZoneModel>;
        _routes = results[1] as List<SafeRouteModel>;
        _alerts = results[2] as List<SafeAlertModel>;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleZone(SafeZoneModel z) async {
    try {
      await SafeModuleRepo.updateSafeZone(z.id, {'isActive': !z.isActive});
      await _loadAll();
      Get.snackbar('Safe Zone', '${z.name} ${!z.isActive ? 'activated' : 'paused'}.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> _deleteZone(SafeZoneModel z) async {
    try {
      await SafeModuleRepo.deleteSafeZone(z.id);
      await _loadAll();
      Get.snackbar('Safe Zone', '${z.name} deleted.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> _updateRouteStatus(SafeRouteModel r, String status) async {
    try {
      await SafeModuleRepo.updateSafeRoute(r.id, {'status': status});
      await _loadAll();
      Get.snackbar('Safe Route', '${r.name} marked as $status.');
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> _markAlertRead(SafeAlertModel a) async {
    if (a.isRead) return;
    try {
      await SafeModuleRepo.markAlertRead(a.id);
      await _loadAll();
    } catch (_) {}
  }

  Future<void> _respondToZone(SafeZoneModel z, String action) async {
    try {
      await SafeModuleRepo.respondToSafeZone(z.id, action);
      await _loadAll();
      Get.snackbar(
        action == 'accept' ? 'Accepted' : 'Declined',
        action == 'accept'
            ? 'Live tracking is now enabled for "${z.name}".'
            : 'You declined tracking for "${z.name}".',
      );
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> _respondToRoute(SafeRouteModel r, String action) async {
    try {
      await SafeModuleRepo.respondToSafeRoute(r.id, action);
      await _loadAll();
      Get.snackbar(
        action == 'accept' ? 'Accepted' : 'Declined',
        action == 'accept'
            ? 'Live tracking is now enabled for "${r.name}".'
            : 'You declined tracking for "${r.name}".',
      );
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: const SafeAppBar(
        title: 'Zones, Routes & Alert Logs',
        subtitle: 'Manage created Safe Zones, Safe Routes & Alerts',
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: SafeColors.primary,
              unselectedLabelColor: Colors.grey,
              indicatorColor: SafeColors.primary,
              tabs: const [
                Tab(text: 'Safe Zones'),
                Tab(text: 'Safe Routes'),
                Tab(text: 'Alert Logs'),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadAll,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildZonesList(),
                        _buildRoutesList(),
                        _buildAlertsList(),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  void _pickPlaceInEdit(String title, Future<void> Function(String, double, double) onSelected) {
    final qCtrl = TextEditingController();
    final RxList<Map<String, dynamic>> results = <Map<String, dynamic>>[].obs;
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
            Text(title, style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
            SizedBox(height: 10.h),
            TextField(
              controller: qCtrl,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Search area, locality, city, state, pincode...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (val) async {
                if (val.trim().length < 2) {
                  results.clear();
                  return;
                }
                final list = await SafeModuleRepo.searchPlaces(val).catchError((_) => <Map<String, dynamic>>[]);
                results.assignAll(list);
              },
            ),
            SizedBox(height: 8.h),
            Obx(() => Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: results.length,
                    itemBuilder: (_, idx) {
                      final item = results[idx];
                      return ListTile(
                        dense: true,
                        title: Text((item['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text((item['subtitle'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () async {
                          Get.back();
                          await onSelected(
                            (item['title'] ?? '').toString(),
                            (item['lat'] as num).toDouble(),
                            (item['lng'] as num).toDouble(),
                          );
                        },
                      );
                    },
                  ),
                )),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _openZoneDetailAndEdit(SafeZoneModel z) {
    final nameCtrl = TextEditingController(text: z.name);
    final radiusCtrl = TextEditingController(text: (z.radiusMeters ?? 500).toString());
    final RxDouble editLat = (z.centerLat ?? 19.0522).obs;
    final RxDouble editLng = (z.centerLng ?? 72.8973).obs;
    final RxString editLocLabel = '${z.centerLat?.toStringAsFixed(4) ?? ''}, ${z.centerLng?.toStringAsFixed(4) ?? ''}'.obs;
    final searchCtrl = TextEditingController();
    final RxList<Map<String, dynamic>> placeResults = <Map<String, dynamic>>[].obs;
    final RxBool scheduleEnabled = z.scheduleEnabled.obs;
    final RxString startTime = (z.startTime ?? '09:00').obs;
    final RxString endTime = (z.endTime ?? '18:00').obs;
    final RxBool isActive = z.isActive.obs;
    final RxBool saving = false.obs;
    final RxList<dynamic> memberStates = <dynamic>[].obs;

    SafeModuleRepo.getSafeZoneById(z.id).then((detail) {
      if (detail['memberStates'] is List) {
        memberStates.assignAll(detail['memberStates'] as List);
      }
    }).catchError((_) {});

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Safe Zone Details & Edit', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 6.h),
              Text(
                'Type: ${z.targetType.toUpperCase()} • Shape: ${z.zoneShape.toUpperCase()}',
                style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Zone Name', border: OutlineInputBorder()),
              ),
              if (z.zoneShape == 'circle') ...[
                SizedBox(height: 10.h),
                TextField(
                  controller: searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Change Location (Search area, city, pincode)',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (val) async {
                    if (val.trim().length < 2) {
                      placeResults.clear();
                      return;
                    }
                    final list = await SafeModuleRepo.searchPlaces(val).catchError((_) => <Map<String, dynamic>>[]);
                    placeResults.assignAll(list);
                  },
                ),
                Obx(() => Padding(
                      padding: EdgeInsets.only(top: 4.h),
                      child: Text('Selected: ${editLocLabel.value}', style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade700)),
                    )),
                Obx(() {
                  if (placeResults.isEmpty) return const SizedBox.shrink();
                  return Container(
                    constraints: BoxConstraints(maxHeight: 150.h),
                    margin: EdgeInsets.only(top: 6.h),
                    decoration: BoxDecoration(
                      border: Border.all(color: SafeColors.border),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: placeResults.length,
                      itemBuilder: (_, idx) {
                        final item = placeResults[idx];
                        return ListTile(
                          dense: true,
                          title: Text((item['title'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text((item['subtitle'] ?? '').toString(), maxLines: 1, overflow: TextOverflow.ellipsis),
                          onTap: () {
                            editLat.value = (item['lat'] as num).toDouble();
                            editLng.value = (item['lng'] as num).toDouble();
                            editLocLabel.value = (item['title'] ?? '').toString();
                            placeResults.clear();
                            searchCtrl.clear();
                          },
                        );
                      },
                    ),
                  );
                }),
                SizedBox(height: 10.h),
                TextField(
                  controller: radiusCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Radius (meters, min 50)', border: OutlineInputBorder()),
                ),
              ],
              SizedBox(height: 10.h),
              Obx(() => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Zone Active'),
                    value: isActive.value,
                    activeColor: SafeColors.primary,
                    onChanged: (v) => isActive.value = v,
                  )),
              Obx(() => SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Schedule Enabled'),
                    value: scheduleEnabled.value,
                    activeColor: SafeColors.primary,
                    onChanged: (v) => scheduleEnabled.value = v,
                  )),
              Obx(() {
                if (!scheduleEnabled.value) return const SizedBox.shrink();
                return Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 9, minute: 0),
                          );
                          if (picked != null) {
                            startTime.value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          }
                        },
                        child: Text('Start: ${startTime.value}'),
                      ),
                    ),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 18, minute: 0),
                          );
                          if (picked != null) {
                            endTime.value = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                          }
                        },
                        child: Text('End: ${endTime.value}'),
                      ),
                    ),
                  ],
                );
              }),
              Obx(() {
                if (memberStates.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 10.h),
                    Text('Live Member Status', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
                    ...memberStates.whereType<Map>().map((ms) {
                      final u = ms['user'] as Map?;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((u?['Name'] ?? 'Member #${ms['userId']}').toString()),
                        trailing: Chip(label: Text((ms['status'] ?? 'unknown').toString())),
                      );
                    }),
                  ],
                );
              }),
              SizedBox(height: 14.h),
              Obx(() => SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving.value
                          ? null
                          : () async {
                              saving.value = true;
                              try {
                                final payload = <String, dynamic>{
                                  'name': nameCtrl.text.trim(),
                                  'isActive': isActive.value,
                                  'scheduleEnabled': scheduleEnabled.value,
                                  if (scheduleEnabled.value) ...{
                                    'startTime': startTime.value,
                                    'endTime': endTime.value,
                                  },
                                  if (z.zoneShape == 'circle') ...{
                                    'centerLat': editLat.value,
                                    'centerLng': editLng.value,
                                    'radiusMeters': (int.tryParse(radiusCtrl.text.trim()) ?? 500).clamp(50, 50000),
                                  },
                                };
                                await SafeModuleRepo.updateSafeZone(z.id, payload);
                                Get.back();
                                await _loadAll();
                                Get.snackbar('Updated', 'Safe Zone updated successfully.');
                              } catch (e) {
                                Get.snackbar('Error', e.toString());
                              } finally {
                                saving.value = false;
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafeColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(saving.value ? 'Saving...' : 'Save Changes'),
                    ),
                  )),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _openRouteDetailAndEdit(SafeRouteModel r) {
    final nameCtrl = TextEditingController(text: r.name);
    final corridorCtrl = TextEditingController(text: r.corridorRadiusMeters.toString());
    final RxString originName = (r.originName ?? 'Origin').obs;
    final RxDouble originLat = r.originLat.obs;
    final RxDouble originLng = r.originLng.obs;
    final RxString destName = (r.destinationName ?? 'Destination').obs;
    final RxDouble destLat = r.destinationLat.obs;
    final RxDouble destLng = r.destinationLng.obs;
    final RxList<Map<String, dynamic>> altRoutes = <Map<String, dynamic>>[].obs;
    final RxInt selectedAltIdx = 0.obs;
    final RxString status = r.status.obs;
    final RxBool saving = false.obs;
    final RxList<dynamic> memberStates = <dynamic>[].obs;

    SafeModuleRepo.getSafeRouteById(r.id).then((detail) {
      if (detail['memberStates'] is List) {
        memberStates.assignAll(detail['memberStates'] as List);
      }
    }).catchError((_) {});

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Safe Route Details & Edit', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 6.h),
              Text(
                '${r.originName ?? 'Origin'} → ${r.destinationName ?? 'Destination'}',
                style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Route Name', border: OutlineInputBorder()),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.trip_origin, size: 16),
                      label: Obx(() => Text(originName.value, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      onPressed: () => _pickPlaceInEdit('Select Start', (title, lat, lng) async {
                        originName.value = title;
                        originLat.value = lat;
                        originLng.value = lng;
                        final list = await SafeModuleRepo.getDirections(
                          originLat: originLat.value,
                          originLng: originLng.value,
                          destinationLat: destLat.value,
                          destinationLng: destLng.value,
                        ).catchError((_) => <Map<String, dynamic>>[]);
                        altRoutes.assignAll(list);
                        selectedAltIdx.value = 0;
                      }),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.location_on, size: 16),
                      label: Obx(() => Text(destName.value, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      onPressed: () => _pickPlaceInEdit('Select Destination', (title, lat, lng) async {
                        destName.value = title;
                        destLat.value = lat;
                        destLng.value = lng;
                        final list = await SafeModuleRepo.getDirections(
                          originLat: originLat.value,
                          originLng: originLng.value,
                          destinationLat: destLat.value,
                          destinationLng: destLng.value,
                        ).catchError((_) => <Map<String, dynamic>>[]);
                        altRoutes.assignAll(list);
                        selectedAltIdx.value = 0;
                      }),
                    ),
                  ),
                ],
              ),
              Obx(() {
                if (altRoutes.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 8.h),
                    Text('Select New Route', style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.bold)),
                    ...List.generate(altRoutes.length, (idx) {
                      final rt = altRoutes[idx];
                      return RadioListTile<int>(
                        dense: true,
                        value: idx,
                        groupValue: selectedAltIdx.value,
                        onChanged: (v) {
                          if (v != null) selectedAltIdx.value = v;
                        },
                        title: Text('${rt['name']} (${rt['distanceKm']} km • ${rt['etaMin']} min)'),
                      );
                    }),
                  ],
                );
              }),
              SizedBox(height: 10.h),
              TextField(
                controller: corridorCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Deviation Limit (meters, min 50)', border: OutlineInputBorder()),
              ),
              SizedBox(height: 10.h),
              Obx(() => DropdownButtonFormField<String>(
                    value: status.value,
                    decoration: const InputDecoration(labelText: 'Status', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('Active')),
                      DropdownMenuItem(value: 'completed', child: Text('Completed')),
                      DropdownMenuItem(value: 'cancelled', child: Text('Cancelled')),
                    ],
                    onChanged: (v) {
                      if (v != null) status.value = v;
                    },
                  )),
              Obx(() {
                if (memberStates.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(height: 10.h),
                    Text('Live Member Route Status', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
                    ...memberStates.whereType<Map>().map((ms) {
                      final u = ms['user'] as Map?;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((u?['Name'] ?? 'Member #${ms['userId']}').toString()),
                        trailing: Chip(label: Text((ms['status'] ?? 'unknown').toString())),
                      );
                    }),
                  ],
                );
              }),
              SizedBox(height: 14.h),
              Obx(() => SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving.value
                          ? null
                          : () async {
                              saving.value = true;
                              try {
                                final payload = <String, dynamic>{
                                  'name': nameCtrl.text.trim(),
                                  'originName': originName.value,
                                  'originLat': originLat.value,
                                  'originLng': originLng.value,
                                  'destinationName': destName.value,
                                  'destinationLat': destLat.value,
                                  'destinationLng': destLng.value,
                                  'corridorRadiusMeters': (int.tryParse(corridorCtrl.text.trim()) ?? 150).clamp(50, 50000),
                                  'status': status.value,
                                };
                                if (altRoutes.isNotEmpty && selectedAltIdx.value < altRoutes.length) {
                                  final chosen = altRoutes[selectedAltIdx.value];
                                  if (chosen['points'] is List) {
                                    payload['waypoints'] = chosen['points'];
                                  }
                                  if (chosen['distanceMeters'] != null) {
                                    payload['distanceMeters'] = chosen['distanceMeters'];
                                  }
                                  if (chosen['etaMin'] != null) {
                                    payload['durationSeconds'] = (chosen['etaMin'] as num).toInt() * 60;
                                  }
                                }
                                await SafeModuleRepo.updateSafeRoute(r.id, payload);
                                Get.back();
                                await _loadAll();
                                Get.snackbar('Updated', 'Safe Route updated successfully.');
                              } catch (e) {
                                Get.snackbar('Error', e.toString());
                              } finally {
                                saving.value = false;
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafeColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(saving.value ? 'Saving...' : 'Save Changes'),
                    ),
                  )),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildRoleFilterBar() {
    return Padding(
      padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
      child: Row(
        children: [
          _filterChip('All', 'all'),
          SizedBox(width: 8.w),
          _filterChip('Created by Me', 'created_by_me'),
          SizedBox(width: 8.w),
          _filterChip('Assigned to Me', 'assigned_to_me'),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String val) {
    final selected = _roleFilter == val;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11.sp)),
      selected: selected,
      selectedColor: SafeColors.primary.withOpacity(0.18),
      onSelected: (_) => setState(() => _roleFilter = val),
    );
  }

  Widget _buildRoleBadge({required bool isCreatedByMe, String? adminName, String? targetName}) {
    final text = isCreatedByMe
        ? 'CREATED BY YOU${targetName != null ? ' → $targetName' : ''}'
        : 'ASSIGNED BY ${adminName ?? 'Admin'}';
    final bg = isCreatedByMe ? const Color(0xFFEDE9FE) : const Color(0xFFCCFBF1);
    final fg = isCreatedByMe ? SafeColors.primary : Colors.teal.shade800;

    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6.r)),
      child: Text(
        text,
        style: TextStyle(fontSize: 10.sp, fontWeight: FontWeight.bold, color: fg),
      ),
    );
  }

  Widget _buildZonesList() {
    final filtered = _roleFilter == 'all'
        ? _zones
        : _zones.where((z) => z.ownershipRole == _roleFilter).toList();

    return Column(
      children: [
        _buildRoleFilterBar(),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No Safe Zones found for this filter.'))
              : ListView.separated(
                  padding: EdgeInsets.all(16.w),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => SizedBox(height: 10.h),
                  itemBuilder: (_, i) {
                    final z = filtered[i];
                    return InkWell(
                      onTap: z.isCreatedByMe
                          ? () => Get.to(
                                () => SafeLiveTrackScreen(
                                  zone: z,
                                  onEditPressed: () => _openZoneDetailAndEdit(z),
                                ),
                              )
                          : null,
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: SafeColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildRoleBadge(
                                        isCreatedByMe: z.isCreatedByMe,
                                        adminName: z.adminName,
                                        targetName: z.targetName,
                                      ),
                                      Text(z.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                                      SizedBox(height: 4.h),
                                      Text(
                                        '${z.targetType.toUpperCase()} • ${z.zoneShape == 'polygon' ? 'Polygon' : '${z.radiusMeters ?? 0}m'} • ${z.isActive ? 'Active' : 'Paused'}${z.isCreatedByMe ? ' • Tap for live map' : ' • ${z.myConsentStatus.toUpperCase()}'}',
                                        style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ),
                                ),
                                if (z.isCreatedByMe) ...[
                                  IconButton(
                                    tooltip: 'Edit',
                                    icon: const Icon(Icons.edit_outlined, color: SafeColors.primary),
                                    onPressed: () => _openZoneDetailAndEdit(z),
                                  ),
                                  Switch(
                                    value: z.isActive,
                                    activeColor: SafeColors.primary,
                                    onChanged: (_) => _toggleZone(z),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    onPressed: () => _deleteZone(z),
                                  ),
                                ],
                              ],
                            ),
                            if (!z.isCreatedByMe && z.isConsentPending) ...[
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _respondToZone(z, 'reject'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(color: Colors.red),
                                      ),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _respondToZone(z, 'accept'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: SafeColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Accept'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRoutesList() {
    final filtered = _roleFilter == 'all'
        ? _routes
        : _routes.where((r) => r.ownershipRole == _roleFilter).toList();

    return Column(
      children: [
        _buildRoleFilterBar(),
        Expanded(
          child: filtered.isEmpty
              ? const Center(child: Text('No Safe Routes found for this filter.'))
              : ListView.separated(
                  padding: EdgeInsets.all(16.w),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => SizedBox(height: 10.h),
                  itemBuilder: (_, i) {
                    final r = filtered[i];
                    return InkWell(
                      onTap: r.isCreatedByMe
                          ? () => Get.to(
                                () => SafeLiveTrackScreen(
                                  route: r,
                                  onEditPressed: () => _openRouteDetailAndEdit(r),
                                ),
                              )
                          : null,
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14.r),
                          border: Border.all(color: SafeColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildRoleBadge(
                              isCreatedByMe: r.isCreatedByMe,
                              adminName: r.adminName,
                              targetName: r.targetName,
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(r.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                                ),
                                if (r.isCreatedByMe)
                                  IconButton(
                                    tooltip: 'Edit',
                                    icon: const Icon(Icons.edit_outlined, color: SafeColors.primary),
                                    onPressed: () => _openRouteDetailAndEdit(r),
                                  ),
                                Chip(label: Text(r.status, style: TextStyle(fontSize: 11.sp))),
                              ],
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              '${r.targetType.toUpperCase()} • Corridor ${r.corridorRadiusMeters}m${r.isCreatedByMe ? ' • Tap for live map' : ' • ${r.myConsentStatus.toUpperCase()}'}',
                              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                            ),
                            if (!r.isCreatedByMe && r.isConsentPending) ...[
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _respondToRoute(r, 'reject'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                        side: const BorderSide(color: Colors.red),
                                      ),
                                      child: const Text('Reject'),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _respondToRoute(r, 'accept'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: SafeColors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: const Text('Accept'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (r.isCreatedByMe && r.status == 'active') ...[
                              SizedBox(height: 8.h),
                              Row(
                                children: [
                                  TextButton(
                                    onPressed: () => _updateRouteStatus(r, 'completed'),
                                    child: const Text('Mark Completed'),
                                  ),
                                  TextButton(
                                    onPressed: () => _updateRouteStatus(r, 'cancelled'),
                                    child: const Text('Cancel Route', style: TextStyle(color: Colors.red)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildAlertsList() {
    if (_alerts.isEmpty) {
      return const Center(child: Text('No alert logs recorded yet.'));
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.w),
      itemCount: _alerts.length,
      separatorBuilder: (_, __) => SizedBox(height: 10.h),
      itemBuilder: (_, i) {
        final a = _alerts[i];
        return InkWell(
          onTap: () => _markAlertRead(a),
          child: Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: a.isRead ? Colors.white : const Color(0xFFFFF5F5),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: SafeColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      a.alertType.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12.sp,
                        color: a.alertType.contains('exit') || a.alertType.contains('deviation')
                            ? Colors.red
                            : Colors.green,
                      ),
                    ),
                    if (!a.isRead)
                      Text('UNREAD', style: TextStyle(fontSize: 10.sp, color: Colors.red, fontWeight: FontWeight.bold)),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(a.message, style: TextStyle(fontSize: 13.sp)),
                SizedBox(height: 4.h),
                Text(
                  '${a.latitude.toStringAsFixed(4)}, ${a.longitude.toStringAsFixed(4)}',
                  style: TextStyle(fontSize: 11.sp, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
