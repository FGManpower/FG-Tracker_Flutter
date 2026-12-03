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
        return Container(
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
                      '${z.targetType.toUpperCase()} • ${z.zoneShape == 'polygon' ? 'Polygon' : '${z.radiusMeters ?? 0}m'} • ${z.isActive ? 'Active' : 'Paused'}',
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
        return Container(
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
                '${r.targetType.toUpperCase()} • Corridor ${r.corridorRadiusMeters}m',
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
