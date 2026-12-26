import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/starter_checkout_service.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_plans_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_saved_items_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safety_dashboard_view.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

class SafeTrialOverviewScreen extends StatefulWidget {
  const SafeTrialOverviewScreen({super.key});

  @override
  State<SafeTrialOverviewScreen> createState() => _SafeTrialOverviewScreenState();
}

class _SafeTrialOverviewScreenState extends State<SafeTrialOverviewScreen> {
  bool _loading = true;
  bool _activating = false;
  List<SafeSubscriptionModel> _owned = [];
  List<dynamic> _trials = [];
  List<SafeZoneModel> _assignedZones = [];
  List<SafeRouteModel> _assignedRoutes = [];
  TrialOverviewModel? _trialOverview;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  Future<void> _loadState() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        SafeModuleRepo.getMySubscriptions(),
        SafeModuleRepo.getSafeZones().catchError((_) => <SafeZoneModel>[]),
        SafeModuleRepo.getSafeRoutes().catchError((_) => <SafeRouteModel>[]),
        TrialOverviewRepo.getTrialOverview().catchError((_) => TrialOverviewModel(
              trialDays: 7,
              hasAnyActiveTrial: false,
              hasAnyEligibleTrial: false,
              activeTrialCount: 0,
              maxRemainingDays: 0,
              shouldShowTrialOverview: false,
              modules: const [],
            )),
      ]);
      if (!mounted) return;
      final subs = results[0] as ({List<SafeSubscriptionModel> owned, List<dynamic> trials});
      final allZones = results[1] as List<SafeZoneModel>;
      final allRoutes = results[2] as List<SafeRouteModel>;
      final overview = results[3] as TrialOverviewModel;
      SafeModuleRepo.syncPendingMarkerFromLists(allZones, allRoutes);
      final zones = allZones.where((z) => !z.isCreatedByMe).toList();
      final routes = allRoutes.where((r) => !r.isCreatedByMe).toList();
      setState(() {
        _owned = subs.owned;
        _trials = subs.trials;
        _assignedZones = zones;
        _assignedRoutes = routes;
        _trialOverview = overview;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _trialFor(String featureType) {
    for (final t in _trials) {
      if (t is Map && t['featureType']?.toString() == featureType) {
        return Map<String, dynamic>.from(t);
      }
    }
    return null;
  }

  bool _isTrialActive(String featureType) {
    final t = _trialFor(featureType);
    if (t == null || t['status']?.toString() != 'active') return false;
    final exp = DateTime.tryParse(t['expiresAt']?.toString() ?? '');
    return exp == null || exp.isAfter(DateTime.now());
  }

  int _trialDaysLeft(String featureType) {
    final t = _trialFor(featureType);
    final exp = DateTime.tryParse(t?['expiresAt']?.toString() ?? '');
    if (exp == null) return 0;
    return exp.difference(DateTime.now()).inDays.clamp(0, 7);
  }

  bool _hasActiveSubscriptionFor(String featureType) =>
      _owned.any((s) =>
          s.isActive &&
          (s.featureType == featureType || s.featureType == 'combo'));

  bool get _hasActiveSubscription =>
      _owned.any((s) => s.status == 'active' && (s.expiresAt == null || s.expiresAt!.isAfter(DateTime.now())));

  bool get _hasAnyActiveTrial => _isTrialActive('safe_zone') || _isTrialActive('safe_route');

  TrialModuleItem? get _szOverview => _trialOverview?.moduleByKey('safe_zone');
  TrialModuleItem? get _srOverview => _trialOverview?.moduleByKey('safe_route');
  TrialModuleItem? get _comboOverview => _trialOverview?.moduleByKey('combo');

  bool get _hasStarterOffer =>
      (_szOverview?.isStarterEligible ?? false) ||
      (_srOverview?.isStarterEligible ?? false) ||
      (_comboOverview?.isStarterEligible ?? false);

  StarterOfferModel? get _primaryStarterOffer {
    if (_szOverview?.isStarterEligible ?? false) return _szOverview!.starterOffer;
    if (_srOverview?.isStarterEligible ?? false) return _srOverview!.starterOffer;
    if (_comboOverview?.isStarterEligible ?? false) return _comboOverview!.starterOffer;
    return null;
  }

  bool get _canStartAnyTrial =>
      _hasStarterOffer ||
      (_trialFor('safe_zone') == null && _szOverview?.canStartTrial == true) ||
      (_trialFor('safe_route') == null && _srOverview?.canStartTrial == true);

  bool get _canOpenDashboard => _hasActiveSubscription || _hasAnyActiveTrial;

  Future<void> _activateStarterFor(String featureType) async {
    if (_activating) return;
    final overviewItem = featureType == 'combo'
        ? _comboOverview
        : (featureType == 'safe_route' ? _srOverview : _szOverview);
    if (overviewItem == null || !overviewItem.isStarterEligible) return;
    setState(() => _activating = true);
    try {
      await StarterCheckoutService.instance.startFirstMonthStarter(
        module: featureType,
        offer: overviewItem.starterOffer,
        context: context,
      );
      await _loadState();
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  Future<void> _activateFreeTrials() async {
    if (_activating) return;
    if (_szOverview?.isStarterEligible ?? false) {
      await _activateStarterFor('safe_zone');
      return;
    }
    if (_srOverview?.isStarterEligible ?? false) {
      await _activateStarterFor('safe_route');
      return;
    }
    setState(() => _activating = true);
    try {
      if (_trialFor('safe_zone') == null) {
        await SafeModuleRepo.startTrial(featureType: 'safe_zone');
      }
      if (_trialFor('safe_route') == null) {
        await SafeModuleRepo.startTrial(featureType: 'safe_route');
      }
      await _loadState();
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
      await SafeFeedbackDialog.showSuccess(
        context.l10n.safety_trialActivatedTitle,
        context.l10n.safety_trialActivatedMsg,
      );
    } catch (e) {
      await SafeFeedbackDialog.showError(context.l10n.safety_freeTrialTitle, e);
    } finally {
      if (mounted) setState(() => _activating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: SafeAppBar(
        title: context.l10n.safety_zoneAndRouteTitle,
        subtitle: context.l10n.safety_trialOverviewSubtitle,
      ),
      body: _loading
          ? Skeletonizer(
              enabled: true,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 100.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroCard(),
                    SizedBox(height: 14.h),
                    _buildTrialDetailsCard(),
                    SizedBox(height: 14.h),
                    _buildFeaturesCard(),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadState,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                padding: EdgeInsets.fromLTRB(16.w, 14.h, 16.w, 100.h),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroCard(),
                    if (_assignedZones.isNotEmpty || _assignedRoutes.isNotEmpty) ...[
                      SizedBox(height: 14.h),
                      _buildAssignedRequestsCard(),
                    ],
                    SizedBox(height: 14.h),
                    _buildTrialDetailsCard(),
                    SizedBox(height: 14.h),
                    _buildFeaturesCard(),
                    SizedBox(height: 14.h),
                    _buildPlansLinkCard(),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _loading ? null : _buildBottomBar(),
    );
  }

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6B4DFF), Color(0xFF5338EE)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10.r),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(Icons.shield_rounded, color: Colors.white, size: 26.r),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.safety_realTimeMonitoring,
                      style: TextStyle(color: Colors.white, fontSize: 16.sp, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.safety_geofencesSubtitle,
                      style: TextStyle(color: Colors.white70, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Text(
            context.l10n.safety_heroDesc,
            style: TextStyle(color: Colors.white.withOpacity(0.92), fontSize: 12.5.sp, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedRequestsCard() {
    final pendingZones = _assignedZones.where((z) => z.isConsentPending).toList();
    final pendingRoutes = _assignedRoutes.where((r) => r.isConsentPending).toList();
    final totalAssigned = _assignedZones.length + _assignedRoutes.length;

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.primary.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_rounded, color: SafeColors.primary, size: 20.r),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  context.l10n.safety_assignedToYouCount(totalAssigned),
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
                ),
              ),
              TextButton(
                onPressed: () async {
                  await Get.to(() => const SafeSavedItemsScreen());
                  _loadState();
                },
                child: Text(context.l10n.common_viewAll),
              ),
            ],
          ),
          if (pendingZones.isEmpty && pendingRoutes.isEmpty)
            Text(
              context.l10n.safety_assignedMonitorsDesc(totalAssigned),
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
            ),
          ...pendingZones.map((z) => _pendingRequestTile(
                title: z.name,
                subtitle: context.l10n
                    .safeZone_assignedBy(z.adminName ?? context.l10n.safety_admin),
                onAccept: () async {
                  await SafeModuleRepo.respondToSafeZone(z.id, 'accept');
                  await _loadState();
                  await SafeFeedbackDialog.showSuccess(
                    context.l10n.safety_acceptedTitle,
                    context.l10n.safety_acceptedTrackingMsg(z.name),
                  );
                },
                onReject: () async {
                  await SafeModuleRepo.respondToSafeZone(z.id, 'reject');
                  await _loadState();
                  await SafeFeedbackDialog.showSuccess(
                    context.l10n.safety_declinedTitle,
                    context.l10n.safety_declinedItemMsg(z.name),
                  );
                },
              )),
          ...pendingRoutes.map((r) => _pendingRequestTile(
                title: r.name,
                subtitle: context.l10n.safety_routeAssignedBy(
                    r.adminName ?? context.l10n.safety_admin),
                onAccept: () async {
                  await SafeModuleRepo.respondToSafeRoute(r.id, 'accept');
                  await _loadState();
                  await SafeFeedbackDialog.showSuccess(
                    context.l10n.safety_acceptedTitle,
                    context.l10n.safety_acceptedTrackingMsg(r.name),
                  );
                },
                onReject: () async {
                  await SafeModuleRepo.respondToSafeRoute(r.id, 'reject');
                  await _loadState();
                  await SafeFeedbackDialog.showSuccess(
                    context.l10n.safety_declinedTitle,
                    context.l10n.safety_declinedItemMsg(r.name),
                  );
                },
              )),
        ],
      ),
    );
  }

  Widget _pendingRequestTile({
    required String title,
    required String subtitle,
    required Future<void> Function() onAccept,
    required Future<void> Function() onReject,
  }) {
    return Container(
      margin: EdgeInsets.only(top: 8.h),
      padding: EdgeInsets.all(10.w),
      decoration: BoxDecoration(
        color: SafeColors.bg,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
          Text(subtitle, style: TextStyle(fontSize: 11.5.sp, color: Colors.grey.shade700)),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    try {
                      await onReject();
                    } catch (e) {
                      await SafeFeedbackDialog.showError(
                          context.l10n.common_error, e);
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                  ),
                  child: Text(context.l10n.safety_reject),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await onAccept();
                    } catch (e) {
                      await SafeFeedbackDialog.showError(
                          context.l10n.common_error, e);
                    }
                  },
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
      ),
    );
  }

  Widget _buildTrialDetailsCard() {
    final szTrial = _trialFor('safe_zone');
    final srTrial = _trialFor('safe_route');

    Widget statusPill(String label, String featureType, Map<String, dynamic>? trial, bool active, int days) {
      final overviewItem = featureType == 'safe_route' ? _srOverview : _szOverview;
      final bool isStarter =
          !_hasActiveSubscriptionFor(featureType) &&
          !active &&
          (overviewItem?.isStarterEligible ?? false);

      final info = SafePlanStatusInfo.resolve(
        hasActiveSubscription: _hasActiveSubscriptionFor(featureType),
        isTrialActive: active,
        canStartTrial: !isStarter && trial == null && overviewItem?.canStartTrial == true,
        isTrialExpired: trial != null && !active,
        trialDaysLeft: days,
      );

      final pillLabel = isStarter ? overviewItem!.starterOffer.badgeLabel : info.label;
      final pillColor = isStarter ? const Color(0xFF5A3EFE) : info.color;
      final pillBg = isStarter ? const Color(0xFFEDE9FE) : info.bgColor;

      return Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
        decoration: BoxDecoration(color: pillBg, borderRadius: BorderRadius.circular(10.r)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('$label: ', style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.w600, color: pillColor)),
            Text(pillLabel, style: TextStyle(fontSize: 11.sp, fontWeight: FontWeight.bold, color: pillColor)),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.card_giftcard_rounded, color: SafeColors.primary, size: 20.r),
              SizedBox(width: 8.w),
              Text(
                  _hasStarterOffer
                      ? '1st Month Starter (${_primaryStarterOffer?.formattedPrice ?? "₹9"})'
                      : context.l10n.safety_freeTrialDetails,
                  style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
            ],
          ),
          SizedBox(height: 10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              statusPill(context.l10n.safeZone_title, 'safe_zone', szTrial,
                  _isTrialActive('safe_zone'), _trialDaysLeft('safe_zone')),
              statusPill(context.l10n.safeRoute_title, 'safe_route', srTrial,
                  _isTrialActive('safe_route'), _trialDaysLeft('safe_route')),
            ],
          ),
          SizedBox(height: 12.h),
          _bullet(context.l10n.safety_trialBullet1),
          _bullet(context.l10n.safety_trialBullet2),
          _bullet(context.l10n.safety_trialBullet3),
          if (_hasStarterOffer) ...[
            if (_szOverview?.isStarterEligible ?? false) ...[
              SizedBox(height: 12.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _activating ? null : () => _activateStarterFor('safe_zone'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    'Start Safe Zone @ ${_szOverview!.starterOffer.formattedPrice} (1st Month)',
                  ),
                ),
              ),
            ],
            if (_srOverview?.isStarterEligible ?? false) ...[
              SizedBox(height: 10.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _activating ? null : () => _activateStarterFor('safe_route'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(
                    'Start Safe Route @ ${_srOverview!.starterOffer.formattedPrice} (1st Month)',
                  ),
                ),
              ),
            ],
            if (_comboOverview?.isStarterEligible ?? false) ...[
              SizedBox(height: 10.h),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _activating ? null : () => _activateStarterFor('combo'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                  ),
                  icon: const Icon(Icons.layers_rounded),
                  label: Text(
                    'Start Combo (Zone + Route) @ ${_comboOverview!.starterOffer.formattedPrice} (1st Month)',
                  ),
                ),
              ),
            ],
          ] else if (_canStartAnyTrial) ...[
            SizedBox(height: 12.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _activating ? null : _activateFreeTrials,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafeColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                icon: const Icon(Icons.play_arrow_rounded),
                label: Text(_activating
                    ? context.l10n.safety_activating
                    : context.l10n.safety_startSevenDayTrial),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeaturesCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.safety_whatYouGet,
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 10.h),
          _featureRow(
            Icons.radar_rounded,
            context.l10n.safeZone_featureCirclePolygonTitle,
            context.l10n.safeZone_featureCirclePolygonDesc,
          ),
          _featureRow(
            Icons.alt_route_rounded,
            context.l10n.safety_featureRouteModesTitle,
            context.l10n.safety_featureRouteModesDesc,
          ),
          _featureRow(
            Icons.my_location_rounded,
            context.l10n.safety_featureLiveMapTitle,
            context.l10n.safety_featureLiveMapDesc,
          ),
          _featureRow(
            Icons.verified_user_outlined,
            context.l10n.safety_featureConsentTitle,
            context.l10n.safety_featureConsentDesc,
          ),
        ],
      ),
    );
  }

  Widget _buildPlansLinkCard() {
    return InkWell(
      onTap: () async {
        await Get.to(() => const SafePlansScreen(showContinueToDashboard: true));
        _loadState();
      },
      child: Container(
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: SafeColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.workspace_premium_rounded, color: Colors.amber.shade700, size: 24.r),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.safety_paidPlansTitle,
                      style: TextStyle(
                          fontSize: 14.sp, fontWeight: FontWeight.bold)),
                  Text(
                    context.l10n.safety_paidPlansDesc,
                    style:
                        TextStyle(fontSize: 11.5.sp, color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 16.h),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, -3)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton(
                onPressed: _canOpenDashboard
                    ? () => Get.off(() => SafetyDashboardView())
                    : (_canStartAnyTrial
                        ? _activateFreeTrials
                        : () => Get.to(() => const SafePlansScreen(showContinueToDashboard: true))),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafeColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 13.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
                ),
                child: Text(
                  _canOpenDashboard
                      ? context.l10n.safety_openZoneAndRoute
                      : (_canStartAnyTrial
                          ? (_hasStarterOffer
                              ? 'Start 1st Month @ ${_primaryStarterOffer?.formattedPrice ?? "₹9"}'
                              : context.l10n.safety_startFreeTrial)
                          : context.l10n.safety_viewPlansUpgrade),
                  style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bullet(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.check_circle_rounded, color: Colors.green.shade600, size: 16.r),
          SizedBox(width: 8.w),
          Expanded(child: Text(text, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade700))),
        ],
      ),
    );
  }

  Widget _featureRow(IconData icon, String title, String desc) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              color: SafeColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Icon(icon, color: SafeColors.primary, size: 18.r),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.bold)),
                SizedBox(height: 2.h),
                Text(desc, style: TextStyle(fontSize: 11.5.sp, color: Colors.grey.shade600, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
