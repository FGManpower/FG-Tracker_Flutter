import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_live_track_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_route_view.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_zone_view.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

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
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safeZone_updatedTitle,
        !z.isActive
            ? context.l10n.safeZone_activatedStatusMsg(z.name)
            : context.l10n.safeZone_pausedStatusMsg(z.name),
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.common_error, e);
    }
  }

  Future<bool> _confirmActionDialog({
    required String title,
    required String message,
    required String confirmLabel,
    String? cancelLabel,
    IconData icon = Icons.delete_outline_rounded,
  }) async {
    final resolvedCancelLabel = cancelLabel ?? context.l10n.common_cancel;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: SafetyA4Colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22.r),
        ),
        child: Padding(
          padding: EdgeInsets.all(18.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48.w,
                height: 48.w,
                decoration: const BoxDecoration(
                  color: SafetyA4Colors.dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: SafetyA4Colors.danger,
                  size: 24.sp,
                ),
              ),
              SizedBox(height: 12.h),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp.clamp(15.0, 18.0),
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 12.5.sp.clamp(11.5, 13.5),
                  color: SafetyA4Colors.textSecondary,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 18.h),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44.h.clamp(40.0, 48.0),
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: SafetyA4Colors.textPrimary,
                          side: const BorderSide(color: SafetyA4Colors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          resolvedCancelLabel,
                          style: TextStyle(
                            fontFamily: FontFamily.interSemiBold,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: SizedBox(
                      height: 44.h.clamp(40.0, 48.0),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafetyA4Colors.danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          confirmLabel,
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
    return result ?? false;
  }

  Future<void> _deleteZone(SafeZoneModel z) async {
    final confirmed = await _confirmActionDialog(
      title: context.l10n.safeZone_deleteTitle,
      message: context.l10n.safeZone_deleteConfirmMsg(z.name),
      confirmLabel: context.l10n.common_delete,
    );
    if (!confirmed) return;
    try {
      await SafeModuleRepo.deleteSafeZone(z.id);
      await _loadAll();
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safeZone_deletedTitle,
        context.l10n.safeZone_deletedMsg(z.name),
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.common_error, e);
    }
  }

  Future<void> _cancelRouteWithConfirm(SafeRouteModel r) async {
    final confirmed = await _confirmActionDialog(
      title: context.l10n.safety_cancelRouteTitle,
      message: context.l10n.safety_cancelRouteConfirmMsg(r.name),
      confirmLabel: context.l10n.safety_cancelRouteBtn,
      cancelLabel: context.l10n.safety_keepBtn,
      icon: Icons.cancel_outlined,
    );
    if (!confirmed) return;
    await _updateRouteStatus(r, 'cancelled');
  }

  Future<void> _updateRouteStatus(SafeRouteModel r, String status) async {
    try {
      await SafeModuleRepo.updateSafeRoute(r.id, {'status': status});
      await _loadAll();
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safety_routeUpdatedTitle,
        context.l10n.safety_routeMarkedAsMsg(r.name, status),
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.common_error, e);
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
      await SafeFeedbackDialog.showSuccess(
        action == 'accept'
            ? context.l10n.safety_acceptedTitle
            : context.l10n.safety_declinedTitle,
        action == 'accept'
            ? context.l10n.safety_liveTrackingNowEnabledMsg(z.name)
            : context.l10n.safety_declinedTrackingMsg(z.name),
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.common_error, e);
    }
  }

  Future<void> _respondToRoute(SafeRouteModel r, String action) async {
    try {
      await SafeModuleRepo.respondToSafeRoute(r.id, action);
      await _loadAll();
      await SafeFeedbackDialog.showSuccess(
        action == 'accept'
            ? context.l10n.safety_acceptedTitle
            : context.l10n.safety_declinedTitle,
        action == 'accept'
            ? context.l10n.safety_liveTrackingNowEnabledMsg(r.name)
            : context.l10n.safety_declinedTrackingMsg(r.name),
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.common_error, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _alerts.where((a) => !a.isRead).length;

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                _buildHeader(context),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    14.w.clamp(12.0, 18.0),
                    0,
                    14.w.clamp(12.0, 18.0),
                    4.h,
                  ),
                  child: Container(
                    padding: EdgeInsets.all(3.5.w),
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.surface,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: SafetyA4Colors.border),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      dividerColor: Colors.transparent,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicator: BoxDecoration(
                        color: SafetyA4Colors.primary,
                        borderRadius: BorderRadius.circular(9.r),
                      ),
                      labelColor: Colors.white,
                      unselectedLabelColor: SafetyA4Colors.textSecondary,
                      labelPadding: EdgeInsets.symmetric(horizontal: 4.w),
                      labelStyle: TextStyle(
                        fontSize: 11.sp.clamp(10.0, 12.0),
                        fontFamily: FontFamily.interSemiBold,
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: TextStyle(
                        fontSize: 11.sp.clamp(10.0, 12.0),
                        fontFamily: FontFamily.interMedium,
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: [
                        Tab(
                            height: 34,
                            text: context.l10n
                                .safeZone_tabZonesCount(_zones.length)),
                        Tab(
                            height: 34,
                            text: context.l10n
                                .safety_tabRoutesCount(_routes.length)),
                        Tab(
                            height: 34,
                            text: context.l10n
                                .safety_tabAlertsCount(unreadCount)),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? _buildSavedItemsSkeleton()
                      : RefreshIndicator(
                          color: SafetyA4Colors.primary,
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
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        10.h,
        14.w.clamp(12.0, 20.0),
        10.h,
      ),
      child: Row(
        children: [
          AppBackButton(onTap: () => Get.back()),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.safety_savedItemsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 17.5.sp.clamp(16.5, 19.5),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  context.l10n.safety_savedItemsSubtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 11.5.sp.clamp(10.5, 12.5),
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(IconData icon, String message) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        SizedBox(height: 64.h),
        Center(
          child: Container(
            width: 52.w,
            height: 52.w,
            decoration: const BoxDecoration(
              color: SafetyA4Colors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 24.sp, color: SafetyA4Colors.primary),
          ),
        ),
        SizedBox(height: 12.h),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp.clamp(11.5, 13.5),
              fontFamily: FontFamily.interMedium,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
        ),
      ],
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
              decoration: InputDecoration(
                hintText: context.l10n.safety_searchLocalityHint,
                prefixIcon: const Icon(Icons.search),
                border: const OutlineInputBorder(),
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

  Future<void> _openZoneEditWizard(SafeZoneModel z) async {
    final updated = await Get.to(() => SafeZoneView(editingZone: z));
    if (updated == true && mounted) {
      await _loadAll();
    }
  }

  Future<void> _openRouteEditWizard(SafeRouteModel r) async {
    final updated = await Get.to(() => SafeRouteView(editingRoute: r));
    if (updated == true && mounted) {
      await _loadAll();
    }
  }

  void _openZoneDetailAndEdit(SafeZoneModel z) {
    final nameCtrl = TextEditingController(text: z.name);
    final radiusCtrl = TextEditingController(
      text: (z.radiusMeters ?? 500).toString(),
    );
    final searchCtrl = TextEditingController();

    final RxDouble editLat = (z.centerLat ?? 19.0522).obs;
    final RxDouble editLng = (z.centerLng ?? 72.8973).obs;
    final RxString editLocLabel =
        '${z.centerLat?.toStringAsFixed(4) ?? ''}, '
            '${z.centerLng?.toStringAsFixed(4) ?? ''}'
            .obs;

    final RxList<Map<String, dynamic>> placeResults =
        <Map<String, dynamic>>[].obs;
    final RxBool scheduleEnabled = z.scheduleEnabled.obs;
    final RxString startTime = (z.startTime ?? '09:00').obs;
    final RxString endTime = (z.endTime ?? '18:00').obs;
    final RxBool isActive = z.isActive.obs;
    final RxBool saving = false.obs;
    final RxBool removing = false.obs;
    final RxList<dynamic> memberStates = <dynamic>[].obs;

    SafeModuleRepo.getSafeZoneById(z.id).then((detail) {
      if (detail['memberStates'] is List) {
        memberStates.assignAll(detail['memberStates'] as List);
      }
    }).catchError((_) {});

    InputDecoration fieldDecoration({
      required String label,
      required IconData icon,
      String? hint,
    }) {
      OutlineInputBorder border(Color color, double width) {
        return OutlineInputBorder(
          borderRadius: BorderRadius.circular(11.r),
          borderSide: BorderSide(color: color, width: width),
        );
      }

      return InputDecoration(
        isDense: true,
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        prefixIcon: Icon(
          icon,
          size: 19.sp,
          color: SafetyA4Colors.primary,
        ),
        prefixIconConstraints: BoxConstraints(
          minWidth: 43.w,
          minHeight: 43.h,
        ),
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12.w,
          vertical: 12.h,
        ),
        labelStyle: TextStyle(
          fontFamily: FontFamily.interMedium,
          fontSize: 13.sp.clamp(12.5, 14.0).toDouble(),
          color: SafetyA4Colors.textSecondary,
        ),
        floatingLabelStyle: TextStyle(
          fontFamily: FontFamily.interSemiBold,
          fontSize: 13.sp.clamp(12.5, 14.0).toDouble(),
          color: SafetyA4Colors.primary,
        ),
        hintStyle: TextStyle(
          fontFamily: FontFamily.interRegular,
          fontSize: 12.sp.clamp(11.5, 13.0).toDouble(),
          color: SafetyA4Colors.textSecondary,
        ),
        border: border(SafetyA4Colors.border, 1),
        enabledBorder: border(SafetyA4Colors.border, 1),
        focusedBorder: border(SafetyA4Colors.primary, 1.5),
      );
    }

    final inputStyle = TextStyle(
      fontFamily: FontFamily.interMedium,
      fontSize: 14.sp.clamp(13.5, 15.0).toDouble(),
      color: SafetyA4Colors.textPrimary,
    );

    final sectionStyle = TextStyle(
      fontFamily: FontFamily.interBold,
      fontSize: 12.sp.clamp(11.5, 13.0).toDouble(),
      fontWeight: FontWeight.w700,
      color: SafetyA4Colors.textPrimary,
    );

    Get.bottomSheet<void>(
      Builder(
        builder: (sheetContext) {
          final media = MediaQuery.of(sheetContext);
          final keyboardHeight = media.viewInsets.bottom;

          final maxSheetHeight = (media.size.height -
              media.viewPadding.top -
              media.viewPadding.bottom -
              keyboardHeight -
              16)
              .clamp(0.0, media.size.height * 0.88)
              .toDouble();

          return SafeArea(
            top: true,
            bottom: true,
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 600,
                  maxHeight: maxSheetHeight,
                ),
                child: Material(
                    color: const Color(0xFFF8F7FB),
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(22.r),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Compact header.
                        Container(
                          color: Colors.white,
                          padding: EdgeInsets.fromLTRB(
                            14.w,
                            8.h,
                            8.w,
                            8.h,
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 36.w,
                                height: 4.h,
                                decoration: BoxDecoration(
                                  color: SafetyA4Colors.border,
                                  borderRadius: BorderRadius.circular(20.r),
                                ),
                              ),
                              SizedBox(height: 7.h),
                              Row(
                                children: [
                                  Container(
                                    width: 36.w,
                                    height: 36.w,
                                    decoration: BoxDecoration(
                                      color: SafetyA4Colors.primarySoft,
                                      borderRadius: BorderRadius.circular(10.r),
                                    ),
                                    child: Icon(
                                      Icons.shield_outlined,
                                      color: SafetyA4Colors.primary,
                                      size: 20.sp,
                                    ),
                                  ),
                                  SizedBox(width: 9.w),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context.l10n.safeZone_edit,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 16.sp
                                                .clamp(15.0, 18.0)
                                                .toDouble(),
                                            fontWeight: FontWeight.w700,
                                            color:
                                            SafetyA4Colors.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          '${z.targetType.toUpperCase()}  •  '
                                              '${z.zoneShape.toUpperCase()}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily:
                                            FontFamily.interMedium,
                                            fontSize: 12.sp
                                                .clamp(11.5, 13.0)
                                                .toDouble(),
                                            color:
                                            SafetyA4Colors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: context.l10n.common_close,
                                    onPressed: () =>
                                        Navigator.of(sheetContext).pop(),
                                    icon: Icon(
                                      Icons.close_rounded,
                                      color: SafetyA4Colors.textPrimary,
                                      size: 21.sp,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Scrollable form.
                        Flexible(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: EdgeInsets.fromLTRB(
                              14.w,
                              12.h,
                              14.w,
                              14.h,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(context.l10n.safeZone_zoneDetailsCaps,
                                    style: sectionStyle),
                                SizedBox(height: 8.h),

                                TextField(
                                  controller: nameCtrl,
                                  style: inputStyle,
                                  textCapitalization:
                                  TextCapitalization.words,
                                  decoration: fieldDecoration(
                                    label: context.l10n.safeZone_zoneNameLabel,
                                    icon: Icons.edit_outlined,
                                  ),
                                ),

                                if (z.zoneShape == 'circle') ...[
                                  SizedBox(height: 9.h),
                                  TextField(
                                    controller: searchCtrl,
                                    style: inputStyle,
                                    decoration: fieldDecoration(
                                      label: context
                                          .l10n.safeZone_changeLocationLabel,
                                      hint:
                                          context.l10n.safeZone_searchAreaHint,
                                      icon: Icons.search_rounded,
                                    ),
                                    onChanged: (val) async {
                                      if (val.trim().length < 2) {
                                        placeResults.clear();
                                        return;
                                      }

                                      final list =
                                      await SafeModuleRepo.searchPlaces(
                                        val,
                                      ).catchError(
                                            (_) => <Map<String, dynamic>>[],
                                      );

                                      placeResults.assignAll(list);
                                    },
                                  ),

                                  Obx(() {
                                    if (placeResults.isEmpty) {
                                      return const SizedBox.shrink();
                                    }

                                    return Container(
                                      constraints: BoxConstraints(
                                        maxHeight: 150.h,
                                      ),
                                      margin: EdgeInsets.only(top: 6.h),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius:
                                        BorderRadius.circular(11.r),
                                        border: Border.all(
                                          color: SafetyA4Colors.border,
                                        ),
                                      ),
                                      child: ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: placeResults.length,
                                        itemBuilder: (_, idx) {
                                          final item = placeResults[idx];

                                          return ListTile(
                                            dense: true,
                                            visualDensity:
                                            VisualDensity.compact,
                                            leading: Icon(
                                              Icons.place_outlined,
                                              color: SafetyA4Colors.primary,
                                              size: 19.sp,
                                            ),
                                            title: Text(
                                              (item['title'] ?? '').toString(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                FontFamily.interSemiBold,
                                                fontSize: 13.sp,
                                                color: SafetyA4Colors
                                                    .textPrimary,
                                              ),
                                            ),
                                            subtitle: Text(
                                              (item['subtitle'] ?? '')
                                                  .toString(),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                FontFamily.interRegular,
                                                fontSize: 12.sp,
                                                color: SafetyA4Colors
                                                    .textSecondary,
                                              ),
                                            ),
                                            onTap: () {
                                              editLat.value =
                                                  (item['lat'] as num)
                                                      .toDouble();
                                              editLng.value =
                                                  (item['lng'] as num)
                                                      .toDouble();
                                              editLocLabel.value =
                                                  (item['title'] ?? '')
                                                      .toString();

                                              placeResults.clear();
                                              searchCtrl.clear();
                                              FocusScope.of(sheetContext)
                                                  .unfocus();
                                            },
                                          );
                                        },
                                      ),
                                    );
                                  }),

                                  SizedBox(height: 7.h),
                                  Obx(
                                        () => Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 17.sp,
                                          color: SafetyA4Colors.primary,
                                        ),
                                        SizedBox(width: 5.w),
                                        Expanded(
                                          child: Text(
                                            context.l10n.safety_selectedLocation(
                                                editLocLabel.value),
                                            maxLines: 1,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily:
                                              FontFamily.interMedium,
                                              fontSize: 12.sp
                                                  .clamp(11.5, 13.0)
                                                  .toDouble(),
                                              color: SafetyA4Colors
                                                  .textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  SizedBox(height: 9.h),
                                  TextField(
                                    controller: radiusCtrl,
                                    style: inputStyle,
                                    keyboardType: TextInputType.number,
                                    decoration: fieldDecoration(
                                      label: context
                                          .l10n.safeZone_radiusMetersLabel,
                                      icon: Icons.radar_rounded,
                                    ),
                                  ),
                                ],

                                SizedBox(height: 14.h),
                                Text(context.l10n.safeZone_monitoringCaps,
                                    style: sectionStyle),
                                SizedBox(height: 8.h),

                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 11.w,
                                    vertical: 3.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius:
                                    BorderRadius.circular(12.r),
                                    border: Border.all(
                                      color: SafetyA4Colors.border,
                                    ),
                                  ),
                                  child: Obx(
                                        () => Column(
                                      children: [
                                        Row(
                                          children: [
                                            Icon(
                                              Icons
                                                  .verified_user_outlined,
                                              color: SafetyA4Colors.primary,
                                              size: 19.sp,
                                            ),
                                            SizedBox(width: 9.w),
                                            Expanded(
                                              child: Text(
                                                context
                                                    .l10n.safeZone_zoneActiveLabel,
                                                style: TextStyle(
                                                  fontFamily: FontFamily
                                                      .interSemiBold,
                                                  fontSize: 13.sp
                                                      .clamp(12.5, 14.0)
                                                      .toDouble(),
                                                  color: SafetyA4Colors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            Switch.adaptive(
                                              value: isActive.value,
                                              activeColor:
                                              SafetyA4Colors.primary,
                                              materialTapTargetSize:
                                              MaterialTapTargetSize
                                                  .shrinkWrap,
                                              onChanged: (v) =>
                                              isActive.value = v,
                                            ),
                                          ],
                                        ),
                                        Divider(
                                          height: 1,
                                          color: SafetyA4Colors.divider,
                                        ),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.schedule_rounded,
                                              color: SafetyA4Colors.primary,
                                              size: 19.sp,
                                            ),
                                            SizedBox(width: 9.w),
                                            Expanded(
                                              child: Text(
                                                context.l10n
                                                    .safeZone_scheduleEnabledLabel,
                                                style: TextStyle(
                                                  fontFamily: FontFamily
                                                      .interSemiBold,
                                                  fontSize: 13.sp
                                                      .clamp(12.5, 14.0)
                                                      .toDouble(),
                                                  color: SafetyA4Colors
                                                      .textPrimary,
                                                ),
                                              ),
                                            ),
                                            Switch.adaptive(
                                              value:
                                              scheduleEnabled.value,
                                              activeColor:
                                              SafetyA4Colors.primary,
                                              materialTapTargetSize:
                                              MaterialTapTargetSize
                                                  .shrinkWrap,
                                              onChanged: (v) =>
                                              scheduleEnabled.value = v,
                                            ),
                                          ],
                                        ),

                                        if (scheduleEnabled.value) ...[
                                          SizedBox(height: 4.h),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: () async {
                                                    final picked =
                                                    await showTimePicker(
                                                      context: sheetContext,
                                                      initialTime:
                                                      const TimeOfDay(
                                                        hour: 9,
                                                        minute: 0,
                                                      ),
                                                    );

                                                    if (picked != null) {
                                                      startTime.value =
                                                      '${picked.hour.toString().padLeft(2, '0')}:'
                                                          '${picked.minute.toString().padLeft(2, '0')}';
                                                    }
                                                  },
                                                  style: OutlinedButton
                                                      .styleFrom(
                                                    foregroundColor:
                                                    SafetyA4Colors
                                                        .primary,
                                                    padding:
                                                    EdgeInsets.symmetric(
                                                      horizontal: 6.w,
                                                      vertical: 9.h,
                                                    ),
                                                    side: BorderSide(
                                                      color: SafetyA4Colors
                                                          .border,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    context.l10n
                                                        .safeZone_startTimeValue(
                                                            startTime.value),
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontFamily: FontFamily
                                                          .interSemiBold,
                                                      fontSize: 12.sp,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              SizedBox(width: 8.w),
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: () async {
                                                    final picked =
                                                    await showTimePicker(
                                                      context: sheetContext,
                                                      initialTime:
                                                      const TimeOfDay(
                                                        hour: 18,
                                                        minute: 0,
                                                      ),
                                                    );

                                                    if (picked != null) {
                                                      endTime.value =
                                                      '${picked.hour.toString().padLeft(2, '0')}:'
                                                          '${picked.minute.toString().padLeft(2, '0')}';
                                                    }
                                                  },
                                                  style: OutlinedButton
                                                      .styleFrom(
                                                    foregroundColor:
                                                    SafetyA4Colors
                                                        .primary,
                                                    padding:
                                                    EdgeInsets.symmetric(
                                                      horizontal: 6.w,
                                                      vertical: 9.h,
                                                    ),
                                                    side: BorderSide(
                                                      color: SafetyA4Colors
                                                          .border,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    context.l10n
                                                        .safeZone_endTimeValue(
                                                            endTime.value),
                                                    maxLines: 1,
                                                    overflow:
                                                    TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontFamily: FontFamily
                                                          .interSemiBold,
                                                      fontSize: 12.sp,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          SizedBox(height: 6.h),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),

                                // Existing member status, compact presentation.
                                Obx(() {
                                  if (memberStates.isEmpty) {
                                    return const SizedBox.shrink();
                                  }

                                  return Padding(
                                    padding: EdgeInsets.only(top: 14.h),
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context
                                              .l10n.safety_liveMemberStatusCaps,
                                          style: sectionStyle,
                                        ),
                                        SizedBox(height: 8.h),
                                        Container(
                                          width: double.infinity,
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 11.w,
                                            vertical: 5.h,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                            BorderRadius.circular(12.r),
                                            border: Border.all(
                                              color:
                                              SafetyA4Colors.border,
                                            ),
                                          ),
                                          child: Column(
                                            children: memberStates
                                                .whereType<Map>()
                                                .map((ms) {
                                              final u =
                                              ms['user'] as Map?;
                                              final name = (u?['Name'] ??
                                                  context.l10n.safety_memberNumber(
                                                      int.tryParse('${ms['userId']}') ??
                                                          0))
                                                  .toString();
                                              final status =
                                              (ms['status'] ??
                                                  'unknown')
                                                  .toString();

                                              return Padding(
                                                padding:
                                                EdgeInsets.symmetric(
                                                  vertical: 6.h,
                                                ),
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons
                                                          .person_outline_rounded,
                                                      size: 18.sp,
                                                      color:
                                                      SafetyA4Colors
                                                          .primary,
                                                    ),
                                                    SizedBox(width: 8.w),
                                                    Expanded(
                                                      child: Text(
                                                        name,
                                                        maxLines: 1,
                                                        overflow:
                                                        TextOverflow
                                                            .ellipsis,
                                                        style: TextStyle(
                                                          fontFamily:
                                                          FontFamily
                                                              .interMedium,
                                                          fontSize:
                                                          13.sp,
                                                          color:
                                                          SafetyA4Colors
                                                              .textPrimary,
                                                        ),
                                                      ),
                                                    ),
                                                    SizedBox(width: 8.w),
                                                    Text(
                                                      status,
                                                      style: TextStyle(
                                                        fontFamily:
                                                        FontFamily
                                                            .interSemiBold,
                                                        fontSize: 12.sp,
                                                        color:
                                                        SafetyA4Colors
                                                            .primary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),

                        // Fixed bottom buttons.
                        Container(
                          padding: EdgeInsets.fromLTRB(
                            14.w,
                            9.h,
                            14.w,
                            10.h,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border(
                              top: BorderSide(
                                color: SafetyA4Colors.border,
                              ),
                            ),
                          ),
                          child: Obx(
                                () => Row(
                              children: [
                                Expanded(
                                  flex: 4,
                                  child: SizedBox(
                                    height: 46.h
                                        .clamp(44.0, 50.0)
                                        .toDouble(),
                                    child: OutlinedButton.icon(
                                      onPressed: saving.value ||
                                          removing.value
                                          ? null
                                          : () async {
                                        final confirmed =
                                        await _confirmActionDialog(
                                          title: context
                                              .l10n.safeZone_deleteTitle,
                                          message: context.l10n
                                              .safeZone_deleteConfirmMsg(
                                                  z.name),
                                          confirmLabel:
                                              context.l10n.common_delete,
                                        );

                                        if (!confirmed) return;

                                        removing.value = true;
                                        try {
                                          await SafeModuleRepo
                                              .deleteSafeZone(
                                            z.id,
                                          );

                                          if (sheetContext.mounted) {
                                            Navigator.of(
                                              sheetContext,
                                            ).pop();
                                          }

                                          await _loadAll();
                                          await SafeFeedbackDialog.showSuccess(
                                            context.l10n.safeZone_deletedTitle,
                                            context.l10n
                                                .safeZone_deletedMsg(z.name),
                                          );
                                        } catch (e) {
                                          await SafeFeedbackDialog.showError(
                                            context.l10n.common_error,
                                            e,
                                          );
                                        } finally {
                                          removing.value = false;
                                        }
                                      },
                                      icon: Icon(
                                        Icons.delete_outline_rounded,
                                        size: 17.sp,
                                      ),
                                      label: Text(
                                        removing.value
                                            ? context.l10n.safety_removing
                                            : context.l10n.common_remove,
                                        maxLines: 1,
                                        overflow:
                                        TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: FontFamily
                                              .interSemiBold,
                                          fontSize: 12.5.sp,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                        SafetyA4Colors.danger,
                                        padding:
                                        EdgeInsets.symmetric(
                                          horizontal: 5.w,
                                        ),
                                        side: BorderSide(
                                          color:
                                          SafetyA4Colors.danger,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(
                                            10.r,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  flex: 6,
                                  child: SizedBox(
                                    height: 46.h
                                        .clamp(44.0, 50.0)
                                        .toDouble(),
                                    child: ElevatedButton.icon(
                                      onPressed: saving.value ||
                                          removing.value
                                          ? null
                                          : () async {
                                        saving.value = true;

                                        try {
                                          final payload =
                                          <String, dynamic>{
                                            'name': nameCtrl.text
                                                .trim(),
                                            'isActive':
                                            isActive.value,
                                            'scheduleEnabled':
                                            scheduleEnabled
                                                .value,
                                            if (scheduleEnabled
                                                .value) ...{
                                              'startTime':
                                              startTime.value,
                                              'endTime':
                                              endTime.value,
                                            },
                                            if (z.zoneShape ==
                                                'circle') ...{
                                              'centerLat':
                                              editLat.value,
                                              'centerLng':
                                              editLng.value,
                                              'radiusMeters':
                                              (int.tryParse(
                                                radiusCtrl
                                                    .text
                                                    .trim(),
                                              ) ??
                                                  500)
                                                  .clamp(
                                                50,
                                                50000,
                                              ),
                                            },
                                          };

                                          await SafeModuleRepo
                                              .updateSafeZone(
                                            z.id,
                                            payload,
                                          );

                                          if (sheetContext.mounted) {
                                            Navigator.of(
                                              sheetContext,
                                            ).pop();
                                          }

                                          await _loadAll();
                                          await SafeFeedbackDialog.showSuccess(
                                            context.l10n.safeZone_updatedTitle,
                                            context.l10n
                                                .safeZone_updatedSuccessMsg,
                                          );
                                        } catch (e) {
                                          await SafeFeedbackDialog.showError(
                                            context.l10n.common_error,
                                            e,
                                          );
                                        } finally {
                                          saving.value = false;
                                        }
                                      },
                                      icon: saving.value
                                          ? SizedBox(
                                        width: 16.w,
                                        height: 16.w,
                                        child:
                                        const CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                          : Icon(
                                        Icons.check_rounded,
                                        size: 18.sp,
                                      ),
                                      label: Text(
                                        saving.value
                                            ? context.l10n.safeRoute_saving
                                            : context.l10n.safety_saveChanges,
                                        maxLines: 1,
                                        overflow:
                                        TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily:
                                          FontFamily.interBold,
                                          fontSize: 13.sp,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                        SafetyA4Colors.primary,
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding:
                                        EdgeInsets.symmetric(
                                          horizontal: 5.w,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                          BorderRadius.circular(
                                            10.r,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
        },
      ),
      backgroundColor: Colors.transparent,
      barrierColor: SafetyA4Colors.scrim,
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }
  void _openRouteDetailAndEdit(SafeRouteModel r) {
    final nameCtrl = TextEditingController(text: r.name);
    final corridorCtrl = TextEditingController(text: r.corridorRadiusMeters.toString());
    final RxString originName = (r.originName ?? context.l10n.safety_origin).obs;
    final RxDouble originLat = r.originLat.obs;
    final RxDouble originLng = r.originLng.obs;
    final RxString destName =
        (r.destinationName ?? context.l10n.safeRoute_destination).obs;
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
              Text(context.l10n.safety_routeDetailsEditTitle,
                  style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
              SizedBox(height: 6.h),
              Text(
                '${r.originName ?? context.l10n.safety_origin} → ${r.destinationName ?? context.l10n.safeRoute_destination}',
                style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: context.l10n.safety_routeNameLabel,
                    border: const OutlineInputBorder()),
              ),
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.trip_origin, size: 16),
                      label: Obx(() => Text(originName.value, maxLines: 1, overflow: TextOverflow.ellipsis)),
                      onPressed: () => _pickPlaceInEdit(
                          context.l10n.safety_selectStart, (title, lat, lng) async {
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
                      onPressed: () => _pickPlaceInEdit(
                          context.l10n.safeRoute_selectDestination,
                          (title, lat, lng) async {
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
                    Text(context.l10n.safety_selectNewRoute,
                        style: TextStyle(
                            fontSize: 12.sp, fontWeight: FontWeight.bold)),
                    ...List.generate(altRoutes.length, (idx) {
                      final rt = altRoutes[idx];
                      return RadioListTile<int>(
                        dense: true,
                        value: idx,
                        groupValue: selectedAltIdx.value,
                        onChanged: (v) {
                          if (v != null) selectedAltIdx.value = v;
                        },
                        title: Text(
                            '${rt['name']} (${context.l10n.safeRoute_distanceEta('${rt['distanceKm']}', int.tryParse('${rt['etaMin']}') ?? 0)})'),
                      );
                    }),
                  ],
                );
              }),
              SizedBox(height: 10.h),
              TextField(
                controller: corridorCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: context.l10n.safety_deviationLimitMetersLabel,
                    border: const OutlineInputBorder()),
              ),
              SizedBox(height: 10.h),
              Obx(() => DropdownButtonFormField<String>(
                    value: status.value,
                    decoration: InputDecoration(
                        labelText: context.l10n.safety_statusLabel,
                        border: const OutlineInputBorder()),
                    items: [
                      DropdownMenuItem(
                          value: 'active',
                          child: Text(context.l10n.safety_active)),
                      DropdownMenuItem(
                          value: 'completed',
                          child: Text(context.l10n.safety_statusCompleted)),
                      DropdownMenuItem(
                          value: 'cancelled',
                          child: Text(context.l10n.safety_statusCancelled)),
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
                    Text(context.l10n.safety_liveMemberRouteStatus,
                        style: TextStyle(
                            fontSize: 13.sp, fontWeight: FontWeight.bold)),
                    ...memberStates.whereType<Map>().map((ms) {
                      final u = ms['user'] as Map?;
                      return ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text((u?['Name'] ??
                                context.l10n.safety_memberNumber(
                                    int.tryParse('${ms['userId']}') ?? 0))
                            .toString()),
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
                                await SafeFeedbackDialog.showSuccess(
                                  context.l10n.safety_routeUpdatedTitle,
                                  context.l10n.safety_routeUpdatedSuccessMsg,
                                );
                              } catch (e) {
                                await SafeFeedbackDialog.showError(
                                    context.l10n.common_error, e);
                              } finally {
                                saving.value = false;
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafeColors.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(saving.value
                          ? context.l10n.safeRoute_saving
                          : context.l10n.safety_saveChanges),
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
      padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 4.h),
      child: Row(
        children: [
          Expanded(child: _filterChip(context.l10n.safety_filterAll, 'all')),
          SizedBox(width: 8.w),
          Expanded(
              child: _filterChip(
                  context.l10n.safety_filterCreatedByMe, 'created_by_me')),
          SizedBox(width: 8.w),
          Expanded(
              child: _filterChip(
                  context.l10n.safety_filterAssignedToMe, 'assigned_to_me')),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String val) {
    final selected = _roleFilter == val;
    return GestureDetector(
      onTap: () => setState(() => _roleFilter = val),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.symmetric(vertical: 8.h, horizontal: 6.w),
        decoration: BoxDecoration(
          color: selected ? SafetyA4Colors.primarySoft : SafetyA4Colors.surface,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? SafetyA4Colors.primary : SafetyA4Colors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.sp.clamp(10.5, 12.0),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: selected
                  ? SafetyA4Colors.primary
                  : SafetyA4Colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleBadge({required bool isCreatedByMe, String? adminName, String? targetName}) {
    final text = isCreatedByMe
        ? '${context.l10n.safety_createdByYouCaps}${targetName != null ? ' → $targetName' : ''}'
        : context.l10n.safety_assignedByCaps(adminName ?? context.l10n.safety_admin);
    final bg = isCreatedByMe
        ? SafetyA4Colors.primarySoft
        : SafetyA4Colors.success.withValues(alpha: 0.12);
    final fg = isCreatedByMe ? SafetyA4Colors.primary : SafetyA4Colors.success;

    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 9.5.sp.clamp(9.0, 11.0),
          fontFamily: FontFamily.interBold,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildSavedItemsSkeleton() {
    return Skeletonizer(
      enabled: true,
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(14.w, 6.h, 14.w, 20.h),
        itemCount: 4,
        separatorBuilder: (_, __) => SizedBox(height: 10.h),
        itemBuilder: (_, __) => Container(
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
                    width: 38.w,
                    height: 38.w,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.primarySoft,
                      borderRadius: BorderRadius.circular(11.r),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Safe Zone / Route Name'),
                        SizedBox(height: 4.h),
                        const Text('Assigned to Member • Active'),
                      ],
                    ),
                  ),
                  Container(
                    width: 56.w,
                    height: 22.h,
                    decoration: BoxDecoration(
                      color: SafetyA4Colors.primarySoft,
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              const Text('Chembur, Mumbai • 500 m radius'),
            ],
          ),
        ),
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
              ? _emptyState(
                  Icons.shield_outlined,
                  context.l10n.safeZone_noneForFilter,
                )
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
                                  onEditPressed: () => _openZoneEditWizard(z),
                                ),
                              )
                          : null,
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFE7E2F4)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF17142B).withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 36.w,
                                  height: 36.w,
                                  decoration: BoxDecoration(
                                    color: SafetyA4Colors.primarySoft,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Icon(
                                    Icons.shield_outlined,
                                    size: 18.sp,
                                    color: SafetyA4Colors.primary,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildRoleBadge(
                                        isCreatedByMe: z.isCreatedByMe,
                                        adminName: z.adminName,
                                        targetName: z.targetName,
                                      ),
                                      Text(
                                        z.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontFamily: FontFamily.interBold,
                                          fontSize: 13.5.sp.clamp(12.5, 15.0),
                                          color: SafetyA4Colors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (z.isCreatedByMe)
                                  Switch.adaptive(
                                    value: z.isActive,
                                    activeThumbColor: SafetyA4Colors.primary,
                                    onChanged: (_) => _toggleZone(z),
                                  ),
                              ],
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              '${z.targetType.toUpperCase()} · ${z.zoneShape == 'polygon' ? context.l10n.safeZone_polygon : '${z.radiusMeters ?? 0}m'} · ${z.isActive ? context.l10n.safety_active : context.l10n.safety_paused}${z.isCreatedByMe ? ' · ${context.l10n.safety_tapForLiveMap}' : ' · ${z.myConsentStatus.toUpperCase()}'}',
                              style: TextStyle(
                                fontSize: 11.sp.clamp(10.5, 12.0),
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                            if (z.isCreatedByMe) ...[
                              SizedBox(height: 8.h),
                              const Divider(
                                height: 1,
                                color: SafetyA4Colors.divider,
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _openZoneEditWizard(z),
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      size: 15.sp,
                                      color: SafetyA4Colors.primary,
                                    ),
                                    label: Text(
                                      context.l10n.common_edit,
                                      style: TextStyle(
                                        fontSize: 11.5.sp,
                                        fontFamily: FontFamily.interSemiBold,
                                        color: SafetyA4Colors.primary,
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 34),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: () => _deleteZone(z),
                                    icon: Icon(
                                      Icons.delete_outline_rounded,
                                      size: 15.sp,
                                      color: SafetyA4Colors.danger,
                                    ),
                                    label: Text(
                                      context.l10n.common_delete,
                                      style: TextStyle(
                                        fontSize: 11.5.sp,
                                        fontFamily: FontFamily.interSemiBold,
                                        color: SafetyA4Colors.danger,
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 34),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 8.w,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                ],
                              ),
                            ],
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
                                      child: Text(context.l10n.safety_reject),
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
                                      child: Text(context.l10n.safety_accept),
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
              ? _emptyState(
                  Icons.alt_route_rounded,
                  context.l10n.safety_noRoutesForFilter,
                )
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
                                  onEditPressed: () => _openRouteEditWizard(r),
                                ),
                              )
                          : null,
                      child: Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18.r),
                          border: Border.all(color: const Color(0xFFE7E2F4)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF17142B).withValues(alpha: 0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Container(
                                  width: 36.w,
                                  height: 36.w,
                                  decoration: BoxDecoration(
                                    color: SafetyA4Colors.routeSoft,
                                    borderRadius: BorderRadius.circular(10.r),
                                  ),
                                  child: Icon(
                                    Icons.alt_route_rounded,
                                    size: 18.sp,
                                    color: SafetyA4Colors.routeBlue,
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      _buildRoleBadge(
                                        isCreatedByMe: r.isCreatedByMe,
                                        adminName: r.adminName,
                                        targetName: r.targetName,
                                      ),
                                      Text(
                                        r.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontFamily: FontFamily.interBold,
                                          fontSize: 13.5.sp.clamp(12.5, 15.0),
                                          color: SafetyA4Colors.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                SizedBox(width: 8.w),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 9.w,
                                    vertical: 4.h,
                                  ),
                                  decoration: BoxDecoration(
                                    color: r.status == 'active'
                                        ? const Color(0xFFE3F4EB)
                                        : SafetyA4Colors.listTileBg,
                                    borderRadius: BorderRadius.circular(20.r),
                                  ),
                                  child: Text(
                                    r.status,
                                    style: TextStyle(
                                      fontSize: 10.5.sp,
                                      fontFamily: FontFamily.interSemiBold,
                                      fontWeight: FontWeight.w600,
                                      color: r.status == 'active'
                                          ? SafetyA4Colors.success
                                          : SafetyA4Colors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 6.h),
                            Text(
                              '${r.targetType.toUpperCase()} · ${context.l10n.safety_corridorMeters(r.corridorRadiusMeters)}${r.isCreatedByMe ? ' · ${context.l10n.safety_tapForLiveMap}' : ' · ${r.myConsentStatus.toUpperCase()}'}',
                              style: TextStyle(
                                fontSize: 11.sp.clamp(10.5, 12.0),
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                            if (!r.isCreatedByMe && r.isConsentPending) ...[
                              SizedBox(height: 10.h),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _respondToRoute(r, 'reject'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: SafetyA4Colors.danger,
                                        side: const BorderSide(
                                          color: SafetyA4Colors.danger,
                                        ),
                                      ),
                                      child: Text(context.l10n.safety_reject),
                                    ),
                                  ),
                                  SizedBox(width: 10.w),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _respondToRoute(r, 'accept'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: SafetyA4Colors.primary,
                                        foregroundColor: Colors.white,
                                      ),
                                      child: Text(context.l10n.safety_accept),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (r.isCreatedByMe) ...[
                              SizedBox(height: 8.h),
                              const Divider(
                                height: 1,
                                color: SafetyA4Colors.divider,
                              ),
                              SizedBox(height: 4.h),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _openRouteEditWizard(r),
                                    icon: Icon(
                                      Icons.edit_outlined,
                                      size: 15.sp,
                                      color: SafetyA4Colors.primary,
                                    ),
                                    label: Text(
                                      context.l10n.common_edit,
                                      style: TextStyle(
                                        fontSize: 11.5.sp,
                                        fontFamily: FontFamily.interSemiBold,
                                        color: SafetyA4Colors.primary,
                                      ),
                                    ),
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(44, 34),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 6.w,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                  if (r.status == 'active') ...[
                                    TextButton(
                                      onPressed: () =>
                                          _updateRouteStatus(r, 'completed'),
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(44, 34),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6.w,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        context.l10n.safety_completeBtn,
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          fontFamily: FontFamily.interSemiBold,
                                          color: SafetyA4Colors.success,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () => _cancelRouteWithConfirm(r),
                                      style: TextButton.styleFrom(
                                        minimumSize: const Size(44, 34),
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 6.w,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        context.l10n.common_cancel,
                                        style: TextStyle(
                                          fontSize: 11.5.sp,
                                          fontFamily: FontFamily.interSemiBold,
                                          color: SafetyA4Colors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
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

  String _formatAlertTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return context.l10n.common_justNow;
    if (diff.inMinutes < 60) {
      return context.l10n.safety_minutesAgoShort(diff.inMinutes);
    }
    if (diff.inHours < 24) {
      return context.l10n.safety_hoursAgoShort(diff.inHours);
    }
    return context.l10n.safety_daysAgoShort(diff.inDays);
  }

  void _openAlertDetailSheet(SafeAlertModel a) {
    final isZone = a.alertCategory == 'safe_zone';
    final alert = SafetyAlert(
      id: a.id,
      type: isZone
          ? context.l10n.safeZone_alertTitle
          : context.l10n.safeRoute_alertTitle,
      desc: a.message,
      location:
          '${a.latitude.toStringAsFixed(4)}, ${a.longitude.toStringAsFixed(4)}',
      time: _formatAlertTime(a.createdAt),
      isZone: isZone,
      latitude: a.latitude,
      longitude: a.longitude,
      isRead: a.isRead,
    );
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: SafetyA4Colors.scrim,
      builder: (_) => SafetyA4AlertSheet(
        alert: alert,
        onClose: () => Navigator.of(context).pop(),
        onMarkAsRead: !a.isRead
            ? () async {
                Navigator.of(context).pop();
                await _markAlertRead(a);
              }
            : null,
        onViewAllLogs: () => Navigator.of(context).pop(),
      ),
    );
  }

  Widget _buildAlertsList() {
    if (_alerts.isEmpty) {
      return _emptyState(
        Icons.notifications_none_rounded,
        context.l10n.safety_noAlertLogs,
      );
    }
    return ListView.separated(
      padding: EdgeInsets.fromLTRB(14.w, 12.h, 14.w, 16.h),
      itemCount: _alerts.length,
      separatorBuilder: (_, __) => SizedBox(height: 9.h),
      itemBuilder: (_, i) {
        final a = _alerts[i];
        final isZone = a.alertCategory == 'safe_zone';
        final isDanger = a.alertType.contains('exit') ||
            a.alertType.contains('deviation');
        final timeStr = _formatAlertTime(a.createdAt);
        return InkWell(
          onTap: () => _openAlertDetailSheet(a),
          borderRadius: BorderRadius.circular(18.r),
          child: Container(
            padding: EdgeInsets.all(12.w),
            decoration: BoxDecoration(
              color: a.isRead
                  ? SafetyA4Colors.surface
                  : SafetyA4Colors.messageCardBg,
              borderRadius: BorderRadius.circular(18.r),
              border: Border.all(
                color: a.isRead
                    ? SafetyA4Colors.border
                    : SafetyA4Colors.messageCardBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF17142B).withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: isDanger
                        ? SafetyA4Colors.dangerSoft
                        : SafetyA4Colors.routeSoft,
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Icon(
                    isZone
                        ? Icons.gpp_maybe_outlined
                        : Icons.alt_route_rounded,
                    size: 18.sp,
                    color: isDanger
                        ? SafetyA4Colors.danger
                        : SafetyA4Colors.routeBlue,
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isZone
                                  ? context.l10n.safeZone_alertTitle
                                  : context.l10n.safeRoute_alertTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5.sp.clamp(11.5, 13.5),
                                color: isDanger
                                    ? SafetyA4Colors.danger
                                    : SafetyA4Colors.routeBlue,
                              ),
                            ),
                          ),
                          if (timeStr.isNotEmpty) ...[
                            SizedBox(width: 6.w),
                            Text(
                              timeStr,
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 10.5.sp.clamp(9.5, 11.5),
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                          ],
                          if (!a.isRead) ...[
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 7.w,
                                vertical: 2.h,
                              ),
                              decoration: BoxDecoration(
                                color: SafetyA4Colors.dangerSoft,
                                borderRadius: BorderRadius.circular(20.r),
                              ),
                              child: Text(
                                context.l10n.safety_unreadCaps,
                                style: TextStyle(
                                  fontSize: 9.sp,
                                  fontFamily: FontFamily.interBold,
                                  color: SafetyA4Colors.danger,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      SizedBox(height: 3.h),
                      Text(
                        a.message,
                        style: TextStyle(
                          fontSize: 12.sp.clamp(11.0, 13.0),
                          height: 1.35,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.w,
                          vertical: 4.h,
                        ),
                        decoration: BoxDecoration(
                          color: SafetyA4Colors.background,
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 12.sp,
                              color: SafetyA4Colors.textSecondary,
                            ),
                            SizedBox(width: 4.w),
                            Text(
                              '${a.latitude.toStringAsFixed(4)}, ${a.longitude.toStringAsFixed(4)}',
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontFamily: FontFamily.interSemiBold,
                                fontWeight: FontWeight.w600,
                                color: SafetyA4Colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
