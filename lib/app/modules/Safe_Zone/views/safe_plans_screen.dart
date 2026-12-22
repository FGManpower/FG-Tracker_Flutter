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

String _formatCurrencyPrefix(String currency) {
  switch (currency.toUpperCase()) {
    case 'INR':
      return '₹';
    case 'USD':
      return '\$';
    case 'EUR':
      return '€';
    case 'GBP':
      return '£';
    default:
      return '$currency ';
  }
}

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
  final int _seats = 5;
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
        SafeModuleRepo.getPlans(featureType: _featureType),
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
        context.l10n.safety_trialStartedMsg(
          _featureType == 'safe_route'
              ? context.l10n.safeRoute_title
              : context.l10n.safeZone_title,
        ),
      );
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
    } catch (e) {
      await SafeFeedbackDialog.showError(
        context.l10n.safety_freeTrialTitle,
        e,
      );
    } finally {
      if (mounted) setState(() => _isStartingTrial = false);
    }
  }

  Future<void> _openPlanDetails(SafePlanModel plan) async {
    final result = await Get.to<bool>(
      () => _SafePlanDetailScreen(
        initialPlan: plan,
        allFeaturePlans: _plans,
        initialSeats: plan.planType == 'single'
            ? 1
            : _seats.clamp(plan.minMembers, plan.maxMembers ?? 50),
      ),
    );
    if (result == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  void _showHelpSheet() {
    final isRoute = _featureType == 'safe_route';
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRoute ? 'About Safe Route Plans' : 'About Safe Zone Plans',
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w700,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                isRoute
                    ? 'Monitor trips in real time and receive instant alerts if someone deviates from their planned safe route. Choose Single for 1 person or Group to protect your family or team.'
                    : 'Set custom circular or polygon safe zones and get instant entry/exit alerts. Choose Single for 1 person or Group to protect multiple members under one plan.',
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 13.sp,
                  color: SafetyA4Colors.textSecondary,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 16.h),
              SizedBox(
                width: double.infinity,
                height: 44.h,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafetyA4Colors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final singlePlans =
        _plans.where((p) => p.planType == 'single').toList();
    final groupPlans =
        _plans.where((p) => p.planType == 'group').toList();
    final primarySingle = singlePlans.firstOrNull;
    final primaryGroup = groupPlans.firstOrNull;

    final displayPlans = <SafePlanModel>[
      if (primarySingle != null) primarySingle,
      if (primaryGroup != null) primaryGroup,
    ];

    return Scaffold(
      backgroundColor: SafetyA4Colors.primary,
      body: Column(
        children: [
          _buildPurpleHeader(context),
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: SafetyA4Colors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
              ),
              child: _isLoading
                  ? _buildPlansSkeleton()
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: EdgeInsets.all(20.w),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: SafetyA4Colors.danger,
                                    fontSize: 13.sp,
                                  ),
                                ),
                                SizedBox(height: 10.h),
                                TextButton(
                                  onPressed: _loadPlans,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : displayPlans.isEmpty
                          ? Center(
                              child: Text(
                                'No plans available for this selection.',
                                style: TextStyle(
                                  color: SafetyA4Colors.textSecondary,
                                  fontSize: 13.sp,
                                ),
                              ),
                            )
                          : RefreshIndicator(
                              color: SafetyA4Colors.primary,
                              onRefresh: _loadPlans,
                              child: ListView(
                                physics: const AlwaysScrollableScrollPhysics(
                                  parent: BouncingScrollPhysics(),
                                ),
                                padding:
                                    EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                                children: [
                                  _buildTrialBanner(),
                                  SizedBox(height: 12.h),
                                  Text(
                                    'CHOOSE A PLAN',
                                    style: TextStyle(
                                      fontFamily: FontFamily.interBold,
                                      fontSize: 11.sp.clamp(10.5, 12.0),
                                      letterSpacing: 0.6,
                                      fontWeight: FontWeight.w700,
                                      color: SafetyA4Colors.textSecondary,
                                    ),
                                  ),
                                  SizedBox(height: 10.h),
                                  ...displayPlans.asMap().entries.map((entry) {
                                    final isLast =
                                        entry.key == displayPlans.length - 1;
                                    return Padding(
                                      padding: EdgeInsets.only(
                                          bottom: isLast ? 0 : 12.h),
                                      child: _buildPlanCard(entry.value),
                                    );
                                  }),
                                ],
                              ),
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPurpleHeader(BuildContext context) {
    final isRoute = _featureType == 'safe_route';
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
            child: Row(
              children: [
                _headerGlassButton(
                  icon: Icons.arrow_back_rounded,
                  onTap: () => Navigator.of(context).pop(),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Text(
                    'Plans',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
                _headerGlassButton(
                  icon: Icons.help_outline_rounded,
                  onTap: _showHelpSheet,
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 2.h, 16.w, 16.h),
            child: Row(
              children: [
                Container(
                  width: 44.w,
                  height: 44.w,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(13.r),
                  ),
                  child: Icon(
                    isRoute ? Icons.alt_route_rounded : Icons.shield_rounded,
                    color: Colors.white,
                    size: 23.sp,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRoute
                            ? context.l10n.safeRoute_title
                            : context.l10n.safeZone_title,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 18.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 2.h),
                      Text(
                        isRoute
                            ? 'Alert when someone goes off the route'
                            : 'Get alerts when someone leaves a zone',
                        style: TextStyle(
                          fontFamily: FontFamily.interRegular,
                          fontSize: 12.sp,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // 2 Tabs: Safe Zone | Safe Route
          Row(
            children: [
              _headerTab(
                label: context.l10n.safeZone_title,
                selected: _featureType == 'safe_zone',
                onTap: () {
                  if (_featureType != 'safe_zone') {
                    setState(() => _featureType = 'safe_zone');
                    _loadPlans();
                  }
                },
              ),
              _headerTab(
                label: context.l10n.safeRoute_title,
                selected: _featureType == 'safe_route',
                onTap: () {
                  if (_featureType != 'safe_route') {
                    setState(() => _featureType = 'safe_route');
                    _loadPlans();
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerGlassButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(11.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11.r),
        child: SizedBox(
          width: 36.w,
          height: 36.w,
          child: Icon(icon, color: Colors.white, size: 19.sp),
        ),
      ),
    );
  }

  Widget _headerTab({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 10.h),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily:
                      selected ? FontFamily.interBold : FontFamily.interMedium,
                  fontSize: 13.5.sp,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.70),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3.h,
              margin: EdgeInsets.symmetric(horizontal: 20.w),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(3.r),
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
      description: 'Just for 1 person',
      featureType: _featureType,
      planType: 'single',
      billingInterval: 'month',
      durationMonths: 1,
      pricePerMember: 99,
      currency: 'INR',
      minMembers: 1,
      features: const [
        'Circle & polygon zones',
        'Exit / entry alerts',
      ],
    );
    final placeholderGroup = SafePlanModel(
      id: 1,
      name: 'Safe Zone Group Plan',
      description: 'Family, staff, team • 2–50',
      featureType: _featureType,
      planType: 'group',
      billingInterval: 'month',
      durationMonths: 1,
      pricePerMember: 79,
      currency: 'INR',
      minMembers: 2,
      maxMembers: 50,
      features: const [
        'Admin live view',
        'Instant group alerts',
      ],
    );

    return Skeletonizer(
      enabled: true,
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
        children: [
          _buildPlanCard(placeholderSingle),
          SizedBox(height: 12.h),
          _buildPlanCard(placeholderGroup),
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
          borderRadius: BorderRadius.circular(14.r),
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

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: SafetyA4Colors.primarySoft,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: SafetyA4Colors.plansBorder),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_outlined,
            size: 18.sp,
            color: SafetyA4Colors.primary,
          ),
          SizedBox(width: 8.w),
          Expanded(
            child: Text(
              context.l10n.safety_sevenDayFreeTrialCta,
              style: TextStyle(
                fontFamily: FontFamily.interSemiBold,
                fontSize: 12.sp,
                fontWeight: FontWeight.w600,
                color: SafetyA4Colors.primaryDark,
              ),
            ),
          ),
          TextButton(
            onPressed: _isStartingTrial ? null : _startFreeTrial,
            style: TextButton.styleFrom(
              backgroundColor: SafetyA4Colors.primary,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            child: Text(
              _isStartingTrial ? '...' : 'Start',
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(SafePlanModel plan) {
    final isGroup = plan.planType == 'group';
    final prefix = _formatCurrencyPrefix(plan.currency);
    final priceText = '$prefix${plan.pricePerMember.toStringAsFixed(0)}';
    final periodText =
        isGroup ? '/member/${plan.billingInterval}' : '/${plan.billingInterval}';
    final featureLabel =
        _featureType == 'safe_route' ? 'Safe Route' : 'Safe Zone';
    final limitLine = plan.maxMonitors != null && plan.maxMonitors! > 0
        ? 'Create up to ${plan.maxMonitors} $featureLabel${plan.maxMonitors == 1 ? '' : 's'}'
        : 'Unlimited $featureLabel creations';
    final defaultFeatures = _featureType == 'safe_route'
        ? (isGroup
            ? const ['Admin live view', 'Off-route group alerts']
            : const ['Start → destination route', 'Off-route alerts'])
        : (isGroup
            ? const ['Admin live view', 'Group zone alerts']
            : const ['Circle & polygon zones', 'Exit / entry alerts']);
    final baseBullets =
        plan.features.isNotEmpty ? plan.features.take(2).toList() : defaultFeatures;
    final bullets = <String>[limitLine, ...baseBullets];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openPlanDetails(plan),
        borderRadius: BorderRadius.circular(20.r),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: isGroup
                      ? SafetyA4Colors.primary.withValues(alpha: 0.45)
                      : SafetyA4Colors.border,
                  width: isGroup ? 1.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF17142B).withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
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
                        child: Icon(
                          isGroup
                              ? Icons.groups_rounded
                              : Icons.person_rounded,
                          color: SafetyA4Colors.primary,
                          size: 20.sp,
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isGroup ? 'Group' : 'Single',
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 15.5.sp,
                                fontWeight: FontWeight.w700,
                                color: SafetyA4Colors.textPrimary,
                              ),
                            ),
                            Text(
                              isGroup
                                  ? 'Family, staff, team • ${plan.minMembers}–${plan.maxMembers ?? 50}'
                                  : 'Just for 1 person',
                              style: TextStyle(
                                fontFamily: FontFamily.interRegular,
                                fontSize: 11.5.sp,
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
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        priceText,
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 22.sp,
                          fontWeight: FontWeight.w800,
                          color: SafetyA4Colors.primary,
                        ),
                      ),
                      SizedBox(width: 3.w),
                      Text(
                        periodText,
                        style: TextStyle(
                          fontFamily: FontFamily.interMedium,
                          fontSize: 12.sp,
                          color: SafetyA4Colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10.h),
                  ...bullets.map(
                    (f) => Padding(
                      padding: EdgeInsets.only(bottom: 5.h),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_rounded,
                            size: 15.sp,
                            color: SafetyA4Colors.success,
                          ),
                          SizedBox(width: 6.w),
                          Expanded(
                            child: Text(
                              f,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 12.sp,
                                color: SafetyA4Colors.textBody,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    children: [
                      Text(
                        'View plan',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w700,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 32.w,
                        height: 32.w,
                        decoration: const BoxDecoration(
                          color: SafetyA4Colors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                          size: 16.sp,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (isGroup)
              Positioned(
                top: -10.h,
                right: 16.w,
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    'Best for teams',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Full-Screen Plan Detail: Purple hero + Members/Pick-from-chats (for Group) + Pick Duration + Continue.
class _SafePlanDetailScreen extends StatefulWidget {
  final SafePlanModel initialPlan;
  final List<SafePlanModel> allFeaturePlans;
  final int initialSeats;

  const _SafePlanDetailScreen({
    required this.initialPlan,
    required this.allFeaturePlans,
    required this.initialSeats,
  });

  @override
  State<_SafePlanDetailScreen> createState() => _SafePlanDetailScreenState();
}

class _SafePlanDetailScreenState extends State<_SafePlanDetailScreen> {
  late SafePlanModel _selectedPlan;
  late int _seats;
  List<SafeTargetMemberModel> _pickedMembers = [];
  int? _pickedGroupId;

  List<SafePlanModel> get _durationOptions {
    final matching = widget.allFeaturePlans
        .where((p) => p.planType == widget.initialPlan.planType)
        .toList();
    if (matching.isEmpty) return [widget.initialPlan];
    matching.sort((a, b) => a.durationMonths.compareTo(b.durationMonths));
    return matching;
  }

  @override
  void initState() {
    super.initState();
    _selectedPlan = widget.initialPlan;
    _seats = widget.initialSeats;
  }

  Future<void> _openPickMembers() async {
    final res = await Get.to<
        ({List<SafeTargetMemberModel> members, int? groupId})>(
      () => _SafePickMembersScreen(
        initialSelectedIds: _pickedMembers.map((m) => m.userId).toSet(),
        seats: _seats,
      ),
    );
    if (res != null && mounted) {
      setState(() {
        _pickedMembers = res.members;
        _pickedGroupId = res.groupId;
        if (_pickedMembers.isNotEmpty) {
          final maxSeats = _selectedPlan.maxMembers ?? 50;
          _seats = _pickedMembers.length
              .clamp(_selectedPlan.minMembers, maxSeats);
        }
      });
    }
  }

  Future<void> _continueToPay() async {
    final result = await Get.to<bool>(
      () => SafeOrderSummaryScreen(
        plan: _selectedPlan,
        initialSeats: _selectedPlan.planType == 'single' ? 1 : _seats,
        groupId: _pickedGroupId,
        skipSeatsStep: true,
      ),
    );
    if (result == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  String _durationLabel(SafePlanModel p) {
    if (p.durationMonths == 1) return 'Monthly';
    if (p.durationMonths == 3) return 'Quarterly';
    if (p.durationMonths == 6) return 'Half-Yearly';
    if (p.durationMonths >= 12) return 'Yearly';
    return '${p.durationMonths} Months';
  }

  @override
  Widget build(BuildContext context) {
    final p = _selectedPlan;
    final isRoute = p.featureType == 'safe_route';
    final isGroup = p.planType == 'group';
    final prefix = _formatCurrencyPrefix(p.currency);
    final effectiveSeats = isGroup ? _seats : 1;
    final total = p.pricePerMember * effectiveSeats;
    final durations = _durationOptions;
    final monthlyBaseline = durations.first.pricePerMember;

    return Scaffold(
      backgroundColor: SafetyA4Colors.primary,
      body: Column(
        children: [
          // Purple Hero Header
          SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 18.h),
              child: Column(
                children: [
                  Row(
                    children: [
                      _glassCircleBtn(
                        icon: Icons.close_rounded,
                        onTap: () => Navigator.of(context).pop(false),
                      ),
                      Expanded(
                        child: Text(
                          isRoute
                              ? context.l10n.safeRoute_title
                              : context.l10n.safeZone_title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      _glassCircleBtn(
                        icon: Icons.help_outline_rounded,
                        onTap: () => SafeFeedbackDialog.showSuccess(
                          p.name,
                          p.description ??
                              (isGroup
                                  ? 'Protect your group members under one unified plan.'
                                  : 'Real-time safety alerts and tracking for 1 person.'),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Container(
                    width: 52.w,
                    height: 52.w,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(16.r),
                    ),
                    child: Icon(
                      isRoute
                          ? Icons.alt_route_rounded
                          : Icons.shield_rounded,
                      color: Colors.white,
                      size: 26.sp,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    '${isRoute ? 'Safe Route' : 'Safe Zone'} · ${isGroup ? 'Group' : 'Single'}',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 17.sp,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    isGroup
                        ? 'One plan, everyone protected'
                        : (isRoute
                            ? 'Alert when someone goes off the route'
                            : 'Get alerts when someone leaves a zone'),
                    style: TextStyle(
                      fontFamily: FontFamily.interRegular,
                      fontSize: 12.sp,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$prefix${total.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 30.sp,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        '/${p.billingInterval}',
                        style: TextStyle(
                          fontFamily: FontFamily.interMedium,
                          fontSize: 13.sp,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      isGroup
                          ? '$prefix${p.pricePerMember.toStringAsFixed(0)} per member × $_seats'
                          : '1 person · cancel anytime',
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // White Rounded Sheet
          Expanded(
            child: Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: SafetyA4Colors.background,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
              ),
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
                      children: [
                        if (isGroup) ...[
                          _buildMembersCard(p),
                          SizedBox(height: 14.h),
                        ] else ...[
                          _buildFeaturesChecklistCard(p, isRoute),
                          SizedBox(height: 14.h),
                        ],
                        Text(
                          'PICK DURATION',
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 11.sp.clamp(10.5, 12.0),
                            letterSpacing: 0.5,
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Row(
                          children: durations.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final dPlan = entry.value;
                            final selected = dPlan.id == _selectedPlan.id;
                            final isPopular = durations.length > 1 &&
                                idx == durations.length - 1;
                            final expectedTotal =
                                monthlyBaseline * dPlan.durationMonths;
                            final savePct = expectedTotal > 0 &&
                                    dPlan.pricePerMember < expectedTotal
                                ? (((expectedTotal - dPlan.pricePerMember) /
                                            expectedTotal) *
                                        100)
                                    .round()
                                : 0;

                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: idx < durations.length - 1 ? 8.w : 0,
                                ),
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedPlan = dPlan),
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        width: double.infinity,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10.w,
                                          vertical: 12.h,
                                        ),
                                        decoration: BoxDecoration(
                                          color: selected
                                              ? SafetyA4Colors.primary
                                              : Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(14.r),
                                          border: Border.all(
                                            color: selected
                                                ? SafetyA4Colors.primary
                                                : SafetyA4Colors.border,
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _durationLabel(dPlan),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                    FontFamily.interMedium,
                                                fontSize: 11.sp,
                                                color: selected
                                                    ? Colors.white
                                                        .withValues(alpha: 0.85)
                                                    : SafetyA4Colors
                                                        .textSecondary,
                                              ),
                                            ),
                                            SizedBox(height: 4.h),
                                            Text(
                                              '$prefix${dPlan.pricePerMember.toStringAsFixed(0)}',
                                              style: TextStyle(
                                                fontFamily: FontFamily.interBold,
                                                fontSize: 16.sp,
                                                fontWeight: FontWeight.w800,
                                                color: selected
                                                    ? Colors.white
                                                    : SafetyA4Colors.textPrimary,
                                              ),
                                            ),
                                            SizedBox(height: 2.h),
                                            Text(
                                              savePct > 0
                                                  ? 'Save $savePct%'
                                                  : (isGroup
                                                      ? 'per member'
                                                      : 'for 1 person'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                    FontFamily.interSemiBold,
                                                fontSize: 10.sp,
                                                color: selected
                                                    ? Colors.white
                                                        .withValues(alpha: 0.85)
                                                    : (savePct > 0
                                                        ? SafetyA4Colors.success
                                                        : SafetyA4Colors
                                                            .textSecondary),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isPopular)
                                        Positioned(
                                          top: -9.h,
                                          right: 8.w,
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 7.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B),
                                              borderRadius:
                                                  BorderRadius.circular(10.r),
                                            ),
                                            child: Text(
                                              'Popular',
                                              style: TextStyle(
                                                fontFamily: FontFamily.interBold,
                                                fontSize: 9.sp,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  // Sticky Bottom CTA Bar
                  Container(
                    padding: EdgeInsets.fromLTRB(16.w, 10.h, 16.w, 12.h),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        top: BorderSide(color: SafetyA4Colors.border),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$prefix${total.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 19.sp,
                                    fontWeight: FontWeight.w800,
                                    color: SafetyA4Colors.textPrimary,
                                  ),
                                ),
                                Text(
                                  isGroup
                                      ? '$_seats × $prefix${p.pricePerMember.toStringAsFixed(0)} · ${_durationLabel(p)}'
                                      : 'Single · ${_durationLabel(p)}',
                                  style: TextStyle(
                                    fontFamily: FontFamily.interMedium,
                                    fontSize: 11.sp,
                                    color: SafetyA4Colors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _continueToPay,
                            icon: const SizedBox.shrink(),
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Continue',
                                  style: TextStyle(
                                    fontFamily: FontFamily.interBold,
                                    fontSize: 13.5.sp,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(width: 6.w),
                                Icon(Icons.arrow_forward_rounded, size: 17.sp),
                              ],
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SafetyA4Colors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: EdgeInsets.symmetric(
                                horizontal: 22.w,
                                vertical: 13.h,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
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
        ],
      ),
    );
  }

  Widget _glassCircleBtn({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(11.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11.r),
        child: SizedBox(
          width: 36.w,
          height: 36.w,
          child: Icon(icon, color: Colors.white, size: 19.sp),
        ),
      ),
    );
  }

  Widget _buildMembersCard(SafePlanModel p) {
    final maxSeats = p.maxMembers ?? 50;
    final avatarColors = [
      SafetyA4Colors.primary,
      SafetyA4Colors.success,
      const Color(0xFFF59E0B),
      SafetyA4Colors.danger,
      SafetyA4Colors.routeBlue,
    ];
    final displayCount = _pickedMembers.isNotEmpty
        ? _pickedMembers.length.clamp(1, 5)
        : _seats.clamp(1, 5);

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Members',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  SizedBox(
                    height: 26.w,
                    width: (displayCount * 18.0 + 12).w,
                    child: Stack(
                      children: List.generate(displayCount, (i) {
                        final label = _pickedMembers.isNotEmpty &&
                                i < _pickedMembers.length
                            ? _pickedMembers[i].name.trim().isNotEmpty
                                ? _pickedMembers[i].name.trim()[0].toUpperCase()
                                : 'M'
                            : '${i + 1}';
                        return Positioned(
                          left: (i * 18).w,
                          child: Container(
                            width: 26.w,
                            height: 26.w,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: avatarColors[i % avatarColors.length],
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 1.5),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontFamily: FontFamily.interBold,
                                fontSize: 10.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  _stepperBtn(
                    icon: Icons.remove_rounded,
                    enabled: _seats > p.minMembers,
                    onTap: () => setState(() => _seats--),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: Text(
                      '$_seats',
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w800,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                  ),
                  _stepperBtn(
                    icon: Icons.add_rounded,
                    enabled: _seats < maxSeats,
                    onTap: () => setState(() => _seats++),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 18, color: SafetyA4Colors.divider),
          InkWell(
            onTap: _openPickMembers,
            borderRadius: BorderRadius.circular(10.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 4.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.group_add_outlined,
                    size: 16.sp,
                    color: SafetyA4Colors.primary,
                  ),
                  SizedBox(width: 6.w),
                  Text(
                    _pickedMembers.isNotEmpty
                        ? '${_pickedMembers.length} members picked · Edit'
                        : '+ Pick members from chats',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 12.5.sp,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepperBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? SafetyA4Colors.primarySoft : SafetyA4Colors.background,
      borderRadius: BorderRadius.circular(10.r),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10.r),
        child: SizedBox(
          width: 32.w,
          height: 32.w,
          child: Icon(
            icon,
            size: 18.sp,
            color: enabled
                ? SafetyA4Colors.primaryDark
                : SafetyA4Colors.chevronMuted,
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesChecklistCard(SafePlanModel p, bool isRoute) {
    final items = p.features.isNotEmpty
        ? p.features
        : (isRoute
            ? const [
                'Start → destination route',
                'Off-route alerts',
                'Live trip view',
              ]
            : const [
                'Circle & polygon zones',
                'Exit / entry alerts',
                'Schedules',
              ]);

    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items.map((f) {
          return Padding(
            padding: EdgeInsets.symmetric(vertical: 5.h),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16.sp,
                  color: SafetyA4Colors.success,
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    f,
                    style: TextStyle(
                      fontFamily: FontFamily.interMedium,
                      fontSize: 12.5.sp,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Pick members from groups screen matching the middle 3 mockups.
class _SafePickMembersScreen extends StatefulWidget {
  final Set<int> initialSelectedIds;
  final int seats;

  const _SafePickMembersScreen({
    required this.initialSelectedIds,
    required this.seats,
  });

  @override
  State<_SafePickMembersScreen> createState() => _SafePickMembersScreenState();
}

class _SafePickMembersScreenState extends State<_SafePickMembersScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  bool _loading = true;
  String? _error;
  List<SafeTargetGroupModel> _groups = [];
  List<SafeTargetMemberModel> _members = [];
  late Set<int> _selectedIds;
  final Set<int> _expandedGroupIds = {};
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedIds = Set<int>.from(widget.initialSelectedIds);
    _loadTargets();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTargets() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await SafeModuleRepo.getMonitorTargets();
      if (!mounted) return;
      setState(() {
        _groups = res.groups;
        _members = res.members;
        if (_groups.isNotEmpty) {
          _expandedGroupIds.add(_groups.first.id);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<SafeTargetMemberModel> _membersInGroup(int groupId) {
    final q = _query.trim().toLowerCase();
    return _members.where((m) {
      final inGroup = m.groupId == groupId || m.groupIds.contains(groupId);
      if (!inGroup) return false;
      if (q.isEmpty) return true;
      return m.name.toLowerCase().contains(q) ||
          m.mobileNo.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selectedMembers =
        _members.where((m) => _selectedIds.contains(m.userId)).toList();
    final filteredGroups = _groups.where((g) {
      final q = _query.trim().toLowerCase();
      if (q.isEmpty) return true;
      return g.groupName.toLowerCase().contains(q) ||
          _membersInGroup(g.id).isNotEmpty;
    }).toList();

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      appBar: SafeAppBar(
        title: 'Pick members',
        subtitle: '${_selectedIds.length} of ${widget.seats} seats',
        backgroundColor: SafetyA4Colors.background,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 8.h),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: 'Search group or member',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: SafetyA4Colors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14.r),
                  borderSide: const BorderSide(color: SafetyA4Colors.border),
                ),
              ),
            ),
          ),
          if (selectedMembers.isNotEmpty)
            SizedBox(
              height: 40.h,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                scrollDirection: Axis.horizontal,
                itemCount: selectedMembers.length,
                separatorBuilder: (_, __) => SizedBox(width: 6.w),
                itemBuilder: (_, i) {
                  final m = selectedMembers[i];
                  return InputChip(
                    backgroundColor: SafetyA4Colors.primarySoft,
                    side: const BorderSide(color: SafetyA4Colors.plansBorder),
                    label: Text(
                      m.name,
                      style: TextStyle(
                        fontFamily: FontFamily.interSemiBold,
                        fontSize: 11.5.sp,
                        color: SafetyA4Colors.primaryDark,
                      ),
                    ),
                    onDeleted: () =>
                        setState(() => _selectedIds.remove(m.userId)),
                  );
                },
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 6.h),
            child: Text(
              'YOUR GROUPS',
              style: TextStyle(
                fontFamily: FontFamily.interBold,
                fontSize: 11.sp,
                letterSpacing: 0.5,
                color: SafetyA4Colors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.w),
                    child: const SafeTargetListSkeleton(),
                  )
                : _error != null
                    ? Center(child: Text(_error!))
                    : filteredGroups.isEmpty
                        ? const Center(child: Text('No groups found.'))
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(16.w, 4.h, 16.w, 20.h),
                            itemCount: filteredGroups.length,
                            separatorBuilder: (_, __) => SizedBox(height: 10.h),
                            itemBuilder: (_, idx) {
                              final g = filteredGroups[idx];
                              final groupMembers = _membersInGroup(g.id);
                              final expanded =
                                  _expandedGroupIds.contains(g.id);
                              final selectedInGroup = groupMembers
                                  .where((m) => _selectedIds.contains(m.userId))
                                  .length;
                              final allSelected = groupMembers.isNotEmpty &&
                                  selectedInGroup == groupMembers.length;

                              return Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16.r),
                                  border: Border.all(
                                    color: selectedInGroup > 0
                                        ? SafetyA4Colors.primary
                                        : SafetyA4Colors.border,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    InkWell(
                                      onTap: () => setState(() {
                                        if (expanded) {
                                          _expandedGroupIds.remove(g.id);
                                        } else {
                                          _expandedGroupIds.add(g.id);
                                        }
                                      }),
                                      borderRadius: BorderRadius.circular(16.r),
                                      child: Padding(
                                        padding: EdgeInsets.all(12.w),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              radius: 18,
                                              backgroundColor:
                                                  SafetyA4Colors.primarySoft,
                                              child: Text(
                                                g.groupName.isNotEmpty
                                                    ? g.groupName[0]
                                                        .toUpperCase()
                                                    : 'G',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                  color: SafetyA4Colors.primary,
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: 10.w),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    g.groupName,
                                                    style: TextStyle(
                                                      fontFamily:
                                                          FontFamily.interBold,
                                                      fontSize: 13.5.sp,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: SafetyA4Colors
                                                          .textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    selectedInGroup > 0
                                                        ? '${groupMembers.length} members · $selectedInGroup selected'
                                                        : '${groupMembers.length} members',
                                                    style: TextStyle(
                                                      fontFamily: FontFamily
                                                          .interRegular,
                                                      fontSize: 11.5.sp,
                                                      color: SafetyA4Colors
                                                          .textSecondary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Icon(
                                              expanded
                                                  ? Icons
                                                      .keyboard_arrow_up_rounded
                                                  : Icons
                                                      .keyboard_arrow_down_rounded,
                                              color:
                                                  SafetyA4Colors.textSecondary,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    if (expanded && groupMembers.isNotEmpty) ...[
                                      const Divider(
                                        height: 1,
                                        color: SafetyA4Colors.divider,
                                      ),
                                      CheckboxListTile(
                                        dense: true,
                                        value: allSelected,
                                        activeColor: SafetyA4Colors.primary,
                                        title: Text(
                                          'Select all ${groupMembers.length}',
                                          style: TextStyle(
                                            fontFamily: FontFamily.interBold,
                                            fontSize: 12.sp,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        onChanged: (val) {
                                          setState(() {
                                            if (val == true) {
                                              for (final m in groupMembers) {
                                                _selectedIds.add(m.userId);
                                              }
                                            } else {
                                              for (final m in groupMembers) {
                                                _selectedIds.remove(m.userId);
                                              }
                                            }
                                          });
                                        },
                                      ),
                                      ...groupMembers.map((m) {
                                        final checked =
                                            _selectedIds.contains(m.userId);
                                        return CheckboxListTile(
                                          dense: true,
                                          value: checked,
                                          activeColor: SafetyA4Colors.primary,
                                          secondary: CircleAvatar(
                                            radius: 15,
                                            backgroundColor:
                                                SafetyA4Colors.primarySoft,
                                            child: Text(
                                              m.name.isNotEmpty
                                                  ? m.name[0].toUpperCase()
                                                  : 'M',
                                              style: TextStyle(
                                                fontSize: 11.sp,
                                                fontWeight: FontWeight.w700,
                                                color: SafetyA4Colors.primary,
                                              ),
                                            ),
                                          ),
                                          title: Text(
                                            m.name,
                                            style: TextStyle(
                                              fontFamily:
                                                  FontFamily.interSemiBold,
                                              fontSize: 12.5.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          subtitle: Text(
                                            m.locationSharing
                                                ? 'On FG Tracker'
                                                : 'Private mode',
                                            style: TextStyle(fontSize: 11.sp),
                                          ),
                                          onChanged: (val) {
                                            setState(() {
                                              if (val == true) {
                                                _selectedIds.add(m.userId);
                                              } else {
                                                _selectedIds.remove(m.userId);
                                              }
                                            });
                                          },
                                        );
                                      }),
                                    ],
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 12.h),
          child: SizedBox(
            height: 48.h,
            child: ElevatedButton(
              onPressed: _selectedIds.isEmpty
                  ? null
                  : () {
                      final picked = _members
                          .where((m) => _selectedIds.contains(m.userId))
                          .toList();
                      final firstGroup = picked.isNotEmpty
                          ? (picked.first.groupId != 0
                              ? picked.first.groupId
                              : (picked.first.groupIds.isNotEmpty
                                  ? picked.first.groupIds.first
                                  : null))
                          : null;
                      Navigator.of(context).pop((
                        members: picked,
                        groupId: firstGroup,
                      ));
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: SafetyA4Colors.primaryDark,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE2E0EC),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: Text(
                _selectedIds.isEmpty
                    ? 'Select members'
                    : 'Done · ${_selectedIds.length} selected',
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
