import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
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

  void _openZoneDetailAndEdit(SafeZoneModel z) {
    final nameCtrl = TextEditingController(text: z.name);
    final radiusCtrl = TextEditingController(text: (z.radiusMeters ?? 500).toString());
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
                                  if (z.zoneShape == 'circle')
                                    'radiusMeters': (int.tryParse(radiusCtrl.text.trim()) ?? 500).clamp(50, 50000),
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
                                await SafeModuleRepo.updateSafeRoute(r.id, {
                                  'name': nameCtrl.text.trim(),
                                  'corridorRadiusMeters': (int.tryParse(corridorCtrl.text.trim()) ?? 150).clamp(50, 50000),
                                  'status': status.value,
                                });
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

  Widget _buildZonesList() {
    if (_zones.isEmpty) {
      return const Center(child: Text('No Safe Zones created yet.'));
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.w),
      itemCount: _zones.length,
      separatorBuilder: (_, __) => SizedBox(height: 10.h),
      itemBuilder: (_, i) {
        final z = _zones[i];
        return InkWell(
          onTap: () => _openZoneDetailAndEdit(z),
          child: Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: SafeColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(z.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                      SizedBox(height: 4.h),
                      Text(
                        '${z.targetType.toUpperCase()} • ${z.zoneShape == 'polygon' ? 'Polygon' : '${z.radiusMeters ?? 0}m'} • ${z.isActive ? 'Active' : 'Paused'} • Tap to view/edit',
                        style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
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
            ),
          ),
        );
      },
    );
  }

  Widget _buildRoutesList() {
    if (_routes.isEmpty) {
      return const Center(child: Text('No Safe Routes created yet.'));
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.w),
      itemCount: _routes.length,
      separatorBuilder: (_, __) => SizedBox(height: 10.h),
      itemBuilder: (_, i) {
        final r = _routes[i];
        return InkWell(
          onTap: () => _openRouteDetailAndEdit(r),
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
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(r.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.sp)),
                    ),
                    Chip(label: Text(r.status, style: TextStyle(fontSize: 11.sp))),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  '${r.targetType.toUpperCase()} • Corridor ${r.corridorRadiusMeters}m • Tap to view/edit',
                  style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
                ),
                if (r.status == 'active') ...[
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
