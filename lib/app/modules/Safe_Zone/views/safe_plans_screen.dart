import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_order_summary_screen.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safety_dashboard_view.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';

class SafePlansScreen extends StatefulWidget {
  final String initialFeatureType; // 'safe_zone' | 'safe_route'
  final bool showContinueToDashboard;

  const SafePlansScreen({
    super.key,
    this.initialFeatureType = 'safe_zone',
    this.showContinueToDashboard = false,
  });

  @override
  State<SafePlansScreen> createState() => _SafePlansScreenState();
}

class _SafePlansScreenState extends State<SafePlansScreen> {
  late String _featureType;
  String _planType = 'all'; // 'all' | 'single' | 'group'
  int _seats = 2;
  bool _isLoading = true;
  bool _isStartingTrial = false;
  List<SafePlanModel> _plans = [];
  List<dynamic> _trials = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _featureType = widget.initialFeatureType;
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        SafeModuleRepo.getPlans(
          featureType: _featureType,
          planType: _planType == 'all' ? null : _planType,
        ),
        SafeModuleRepo.getMySubscriptions().catchError(
          (_) => (owned: <SafeSubscriptionModel>[], trials: <dynamic>[]),
        ),
      ]);
      if (!mounted) return;
      final list = results[0] as List<SafePlanModel>;
      final subs =
          results[1] as ({List<SafeSubscriptionModel> owned, List<dynamic> trials});
      setState(() {
        _plans = list;
        _trials = subs.trials;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startFreeTrial() async {
    if (_isStartingTrial) return;
    setState(() => _isStartingTrial = true);
    try {
      await SafeModuleRepo.startTrial(featureType: _featureType);
      await _loadPlans();
      await SafeFeedbackDialog.showSuccess(
          context.l10n.safety_trialStartedTitle,
          context.l10n.safety_trialStartedMsg(_featureType == 'safe_route'
              ? context.l10n.safeRoute_title
              : context.l10n.safeZone_title));
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
    } catch (e) {
      await SafeFeedbackDialog.showError(
          context.l10n.safety_freeTrialTitle, e);
    } finally {
      if (mounted) setState(() => _isStartingTrial = false);
    }
  }

  Future<void> _openOrderSummary(SafePlanModel plan) async {
    final result = await Get.to(
      () => SafeOrderSummaryScreen(
        plan: plan,
        initialSeats: plan.planType == 'single' ? 1 : _seats,
      ),
    );
    if (result == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Future<void> _openPlanDetails(SafePlanModel plan) async {
    final buy = await Get.to<bool>(
      () => _SafePlanDetailScreen(plan: plan),
    );
    if (buy == true && mounted) {
      await _openOrderSummary(plan);
    }
  }

  @override
  Widget build(BuildContext context) {
    final singlePlan =
        _plans.where((p) => p.planType == 'single').firstOrNull;
    final groupPlan = _plans.where((p) => p.planType == 'group').firstOrNull;
    final showCompare =
        _planType == 'all' && singlePlan != null && groupPlan != null;

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      appBar: SafeAppBar(
        title: context.l10n.safety_plansTitle,
        subtitle: context.l10n.safety_plansSubtitle,
        backgroundColor: SafetyA4Colors.background,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
              child: Column(
                children: [
                  if (!_isLoading && _error == null) ...[
                    _buildTrialBanner(),
                    SizedBox(height: 10.h),
                  ],
                  _buildFeatureToggle(),
                  SizedBox(height: 10.h),
                  _buildPlanTypeToggle(),
                  if (_planType == 'group') ...[
                    SizedBox(height: 10.h),
                    _buildSeatSelector(),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? _buildPlansSkeleton()
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.w),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontSize: 13.sp,
                              ),
                            ),
                          ),
                        )
                      : _plans.isEmpty
                          ? Center(
                              child: Text(
                                context.l10n.safety_noPlansAvailable,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 13.sp,
                                ),
                              ),
                            )
                          : ListView(
                              physics: const BouncingScrollPhysics(),
                              padding:
                                  EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
                              children: [
                                if (showCompare) ...[
                                  _buildCompareCard(singlePlan, groupPlan),
                                  SizedBox(height: 12.h),
                                ],
                                ..._plans.asMap().entries.map((entry) {
                                  final isLast =
                                      entry.key == _plans.length - 1;
                                  return Padding(
                                    padding: EdgeInsets.only(
                                        bottom: isLast ? 0 : 12.h),
                                    child: _buildPlanCard(entry.value),
                                  );
                                }),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlansSkeleton() {
    final placeholderSingle = SafePlanModel(
      id: 0,
      name: 'Safe Zone Single Plan',
      description: 'Real-time boundary alerts and live tracking protection.',
      featureType: _featureType,
      planType: 'single',
      billingInterval: 'monthly',
      durationMonths: 1,
      pricePerMember: 199,
      currency: 'INR',
      minMembers: 1,
      features: const [
        'Unlimited safe zones & instant alerts',
        'Live location tracking & history',
        '24/7 priority safety notifications',
      ],
    );
    final placeholderGroup = SafePlanModel(
      id: 1,
      name: 'Safe Zone Group Plan',
      description: 'Protect your entire family or team with shared alerts.',
      featureType: _featureType,
      planType: 'group',
      billingInterval: 'monthly',
      durationMonths: 1,
      pricePerMember: 149,
      currency: 'INR',
      minMembers: 2,
      maxMembers: 10,
      features: const [
        'Group monitoring & member management',
        'Instant zone entry & exit notifications',
        'Shared live safety dashboard',
      ],
    );

    return Skeletonizer(
      enabled: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
        children: [
          _buildPlanCard(placeholderSingle),
          SizedBox(height: 12.h),
          _buildPlanCard(placeholderGroup),
        ],
      ),
    );
  }

  Widget _buildFeatureToggle() {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _segmentPill(
              label: context.l10n.safeZone_title,
              icon: Icons.shield_outlined,
              selected: _featureType == 'safe_zone',
              onTap: () {
                if (_featureType != 'safe_zone') {
                  setState(() => _featureType = 'safe_zone');
                  _loadPlans();
                }
              },
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            child: _segmentPill(
              label: context.l10n.safeRoute_title,
              icon: Icons.alt_route_rounded,
              selected: _featureType == 'safe_route',
              onTap: () {
                if (_featureType != 'safe_route') {
                  setState(() => _featureType = 'safe_route');
                  _loadPlans();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentPill({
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
          color: selected ? SafeColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10.r),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15.sp,
              color: selected ? Colors.white : const Color(0xFF5E5A73),
            ),
            SizedBox(width: 6.w),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF17142B),
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                fontSize: 12.5.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanTypeToggle() {
    return Row(
      children: [
        Expanded(
          child: _filterChip(
            label: context.l10n.safety_compareAll,
            selected: _planType == 'all',
            onTap: () {
              if (_planType != 'all') {
                setState(() => _planType = 'all');
                _loadPlans();
              }
            },
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _filterChip(
            label: context.l10n.safeRoute_singleUser,
            selected: _planType == 'single',
            onTap: () {
              if (_planType != 'single') {
                setState(() => _planType = 'single');
                _loadPlans();
              }
            },
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: _filterChip(
            label: context.l10n.safety_groupPlan,
            selected: _planType == 'group',
            onTap: () {
              if (_planType != 'group') {
                setState(() => _planType = 'group');
                _loadPlans();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _filterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFEFEAFD) : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: selected ? SafeColors.primary : SafeColors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: selected ? SafeColors.primary : const Color(0xFF5E5A73),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              fontSize: 11.5.sp,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompareCard(SafePlanModel single, SafePlanModel group) {
    final isRoute = _featureType == 'safe_route';
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFE7E2F4)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17142B).withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          _compareRow(
            label: context.l10n.safety_compareFeature,
            singleVal: context.l10n.safeRoute_single,
            groupVal: context.l10n.safeRoute_group,
            isHeader: true,
          ),
          const Divider(height: 14, color: Color(0xFFF1EFF7)),
          _compareRow(
            label: context.l10n.safety_compareMembers,
            singleVal: '${single.minMembers}',
            groupVal: '${group.minMembers}+',
          ),
          const Divider(height: 14, color: Color(0xFFF1EFF7)),
          _compareRow(
            label: isRoute
                ? context.l10n.safety_compareSafeRoutes
                : context.l10n.safety_compareSafeZones,
            singleVal: context.l10n.safety_comparePersonal,
            groupVal: context.l10n.safety_compareGroupWide,
          ),
          const Divider(height: 14, color: Color(0xFFF1EFF7)),
          _compareRow(
            label: isRoute
                ? context.l10n.safety_compareDeviationAlerts
                : context.l10n.safety_compareEntryExitAlerts,
            singleCheck: true,
            groupCheck: true,
          ),
          const Divider(height: 14, color: Color(0xFFF1EFF7)),
          _compareRow(
            label: context.l10n.safety_compareAdminLiveView,
            singleCheck: false,
            groupCheck: true,
          ),
          const Divider(height: 14, color: Color(0xFFF1EFF7)),
          _compareRow(
            label:
                context.l10n.safety_comparePriceInterval(single.billingInterval),
            singleVal:
                '${single.currency} ${single.pricePerMember.toStringAsFixed(0)}',
            groupVal: context.l10n.safety_perSeatPrice(
                '${group.currency} ${group.pricePerMember.toStringAsFixed(0)}'),
            boldValues: true,
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openPlanDetails(single),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF17142B),
                    side: const BorderSide(color: Color(0xFFE7E2F4)),
                    minimumSize: Size(0, 44.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.safety_getSingle,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _openPlanDetails(group),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(0, 44.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.safety_getGroup,
                    style: TextStyle(
                      fontSize: 13.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _compareRow({
    required String label,
    String? singleVal,
    String? groupVal,
    bool? singleCheck,
    bool? groupCheck,
    bool isHeader = false,
    bool boldValues = false,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.sp,
              fontFamily:
                  isHeader ? FontFamily.interSemiBold : FontFamily.interRegular,
              fontWeight: isHeader ? FontWeight.w600 : FontWeight.w500,
              color:
                  isHeader ? const Color(0xFF5E5A73) : const Color(0xFF17142B),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Center(
            child: singleCheck != null
                ? Icon(
                    singleCheck ? Icons.check_rounded : Icons.remove_rounded,
                    size: 16.sp,
                    color: singleCheck
                        ? const Color(0xFF17142B)
                        : Colors.grey.shade400,
                  )
                : Text(
                    singleVal ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: boldValues || isHeader
                          ? FontFamily.interBold
                          : FontFamily.interSemiBold,
                      fontWeight:
                          boldValues || isHeader ? FontWeight.w700 : FontWeight.w600,
                      color: isHeader
                          ? const Color(0xFF5E5A73)
                          : const Color(0xFF17142B),
                    ),
                  ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Center(
            child: groupCheck != null
                ? Icon(
                    groupCheck ? Icons.check_rounded : Icons.remove_rounded,
                    size: 16.sp,
                    color: groupCheck
                        ? SafeColors.primary
                        : Colors.grey.shade400,
                  )
                : Text(
                    groupVal ?? '',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: isHeader || boldValues
                          ? SafeColors.primary
                          : const Color(0xFF17142B),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSeatSelector() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            context.l10n.safety_groupMembersSeats,
            style: TextStyle(fontSize: 12.5.sp, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _seats > 2 ? () => setState(() => _seats--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_seats',
                style: TextStyle(fontSize: 14.5.sp, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => setState(() => _seats++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrialBanner() {
    final matchingTrials = _trials
        .whereType<Map>()
        .where((t) => t['featureType']?.toString() == _featureType)
        .toList();
    final Map? matchingTrial =
        matchingTrials.isNotEmpty ? matchingTrials.first : null;

    if (matchingTrial != null) {
      final expiresAt =
          DateTime.tryParse(matchingTrial['expiresAt']?.toString() ?? '');
      final isActive = expiresAt != null && expiresAt.isAfter(DateTime.now());
      final daysLeft =
          isActive ? expiresAt.difference(DateTime.now()).inDays + 1 : 0;

      return Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFFDCFCE7) : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: Row(
          children: [
            Icon(
              isActive ? Icons.check_circle_outline : Icons.history_toggle_off,
              color: isActive ? Colors.green.shade700 : Colors.grey.shade700,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                isActive
                    ? context.l10n.safety_trialActiveDays(daysLeft)
                    : context.l10n.safety_trialUsed,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.green.shade900 : Colors.grey.shade800,
                ),
              ),
            ),
            if (isActive && widget.showContinueToDashboard) ...[
              SizedBox(width: 8.w),
              TextButton(
                onPressed: () {
                  Get.off(() => SafetyDashboardView());
                },
                style: TextButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                ),
                child: Text(
                  context.l10n.common_open,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Center(
      child: TextButton.icon(
        onPressed: _isStartingTrial ? null : _startFreeTrial,
        icon: const Icon(Icons.verified_outlined, size: 16),
        label: Text(
          _isStartingTrial
              ? context.l10n.safety_activatingTrial
              : context.l10n.safety_sevenDayFreeTrialCta,
          style: TextStyle(
            fontSize: 12.5.sp,
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: TextButton.styleFrom(
          foregroundColor: SafeColors.primary,
          minimumSize: const Size(44, 40),
        ),
      ),
    );
  }

  Widget _buildPlanCard(SafePlanModel plan) {
    final seats = plan.planType == 'single' ? 1 : _seats;
    final total = (plan.pricePerMember * seats).toStringAsFixed(2);
    final isGroup = plan.planType == 'group';

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: isGroup
              ? SafeColors.primary.withValues(alpha: 0.28)
              : SafeColors.border,
        ),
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
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: isGroup
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(20.r),
                ),
                child: Text(
                  isGroup
                      ? context.l10n.safety_groupPlanCaps
                      : context.l10n.safety_singleUserCaps,
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.bold,
                    color: isGroup
                        ? const Color(0xFF0F7B4A)
                        : SafeColors.primary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${plan.currency} $total',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w800,
                  color: SafeColors.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            plan.name,
            style: TextStyle(
              fontSize: 15.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF17142B),
            ),
          ),
          if (plan.description != null) ...[
            SizedBox(height: 4.h),
            Text(
              plan.description!,
              style: TextStyle(fontSize: 12.sp, color: const Color(0xFF5E5A73)),
            ),
          ],
          if (plan.features.isNotEmpty) ...[
            SizedBox(height: 10.h),
            Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              children: plan.features
                  .take(3)
                  .map(
                    (f) => Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                      decoration: BoxDecoration(
                        color: SafeColors.bg,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF17142B),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _openPlanDetails(plan),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SafeColors.primary,
                    side: const BorderSide(color: Color(0xFFE7E2F4)),
                    minimumSize: Size(0, 42.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.safety_viewDetails,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _openOrderSummary(plan),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: Size(0, 42.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.safety_selectPlan,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Screen 2 (UI-only detail tabs): Features | How it works | FAQ.
class _SafePlanDetailScreen extends StatefulWidget {
  final SafePlanModel plan;

  const _SafePlanDetailScreen({required this.plan});

  @override
  State<_SafePlanDetailScreen> createState() => _SafePlanDetailScreenState();
}

class _SafePlanDetailScreenState extends State<_SafePlanDetailScreen> {
  int _tabIndex = 0; // 0: Features, 1: How it works, 2: FAQ

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    final isRoute = p.featureType == 'safe_route';
    final isGroup = p.planType == 'group';

    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: SafeAppBar(
        title: p.name,
        subtitle:
            '${isGroup ? context.l10n.safety_perSeatPrice('${p.currency} ${p.pricePerMember.toStringAsFixed(0)}') : '${p.currency} ${p.pricePerMember.toStringAsFixed(0)}'}/${p.billingInterval}',
        onBack: () => Navigator.of(context).pop(false),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
              child: Row(
                children: [
                  _tabChip(context.l10n.safety_tabFeatures, 0),
                  SizedBox(width: 8.w),
                  _tabChip(context.l10n.safety_tabHowItWorks, 1),
                  SizedBox(width: 8.w),
                  _tabChip(context.l10n.safety_tabFaq, 2),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
                children: [
                  Container(
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6B4DFF), Color(0xFF5338EE)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18.r),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44.w,
                          height: 44.w,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Icon(
                            isRoute
                                ? Icons.alt_route_rounded
                                : Icons.shield_outlined,
                            color: Colors.white,
                            size: 22.sp,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                style: TextStyle(
                                  fontSize: 16.sp,
                                  fontFamily: FontFamily.interBold,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              if (p.description != null &&
                                  p.description!.isNotEmpty) ...[
                                SizedBox(height: 3.h),
                                Text(
                                  p.description!,
                                  style: TextStyle(
                                    fontSize: 12.sp,
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14.h),
                  if (_tabIndex == 0) _buildFeaturesCard(p),
                  if (_tabIndex == 1) _buildHowItWorksCard(isRoute),
                  if (_tabIndex == 2) _buildFaqCard(isGroup),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 14.h),
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(top: BorderSide(color: Color(0xFFE7E2F4))),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${p.currency} ${p.pricePerMember.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 18.sp,
                          fontFamily: FontFamily.interBold,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF17142B),
                        ),
                      ),
                      Text(
                        isGroup
                            ? context.l10n.safety_perSeatPlusGst
                            : context.l10n.safety_plusGst,
                        style: TextStyle(
                          fontSize: 11.sp,
                          color: const Color(0xFF5E5A73),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: SizedBox(
                      height: 48.h.clamp(46.0, 52.0),
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SafeColors.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                        ),
                        child: Text(
                          context.l10n.safety_buyNow,
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontFamily: FontFamily.interBold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabChip(String label, int idx) {
    final active = _tabIndex == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tabIndex = idx),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 9.h),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFEFEAFD) : Colors.white,
            borderRadius: BorderRadius.circular(20.r),
            border: Border.all(
              color: active ? SafeColors.primary : const Color(0xFFE7E2F4),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontFamily: FontFamily.interSemiBold,
                fontWeight: FontWeight.w600,
                color: active ? SafeColors.primary : const Color(0xFF5E5A73),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesCard(SafePlanModel p) {
    final list = p.features.isNotEmpty
        ? p.features
        : [
            context.l10n.safety_defaultFeatureMonitoring,
            context.l10n.safety_defaultFeatureAlerts,
          ];
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE7E2F4)),
      ),
      child: Column(
        children: list
            .map(
              (f) => Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Row(
                  children: [
                    Container(
                      width: 22.w,
                      height: 22.w,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE3F4EB),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14.sp,
                        color: const Color(0xFF0F7B4A),
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Text(
                        f,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF17142B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildHowItWorksCard(bool isRoute) {
    final steps = isRoute
        ? [
            context.l10n.safety_howRoute1,
            context.l10n.safety_howRoute2,
            context.l10n.safety_howRoute3,
          ]
        : [
            context.l10n.safety_howZone1,
            context.l10n.safety_howRoute2,
            context.l10n.safety_howZone3,
          ];
    return _infoListCard(steps);
  }

  Widget _buildFaqCard(bool isGroup) {
    final faqs = [
      if (isGroup)
        context.l10n.safety_faqGroupSeats
      else
        context.l10n.safety_faqSinglePlan,
      context.l10n.safety_faqTaxes,
    ];
    return _infoListCard(faqs);
  }

  Widget _infoListCard(List<String> items) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFE7E2F4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map(
              (text) => Padding(
                padding: EdgeInsets.symmetric(vertical: 6.h),
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    height: 1.4,
                    fontFamily: FontFamily.interRegular,
                    color: const Color(0xFF17142B),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
