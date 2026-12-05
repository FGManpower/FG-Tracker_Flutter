import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/safe_order_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

class SafePlansScreen extends StatefulWidget {
  final String initialFeatureType; // 'safe_zone' | 'safe_route'

  const SafePlansScreen({
    super.key,
    this.initialFeatureType = 'safe_zone',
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
      final subs = results[1] as ({List<SafeSubscriptionModel> owned, List<dynamic> trials});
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
      Get.snackbar('Trial Started', '7-day free trial activated for $_featureType.');
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
    } catch (e) {
      Get.snackbar('Free Trial', e.toString());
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: const SafeAppBar(
        title: 'Safe Plans & Pricing',
        subtitle: 'Choose Single or Group monitoring plan',
      ),
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          children: [
            _buildFeatureToggle(),
            SizedBox(height: 12.h),
            _buildPlanTypeToggle(),
            if (_planType == 'group') ...[
              SizedBox(height: 12.h),
              _buildSeatSelector(),
            ],
            SizedBox(height: 14.h),
            _buildTrialBanner(),
            SizedBox(height: 14.h),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.red, fontSize: 13.sp),
                          ),
                        )
                      : _plans.isEmpty
                          ? Center(
                              child: Text(
                                'No plans available for this selection.',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13.sp),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _plans.length,
                              separatorBuilder: (_, __) => SizedBox(height: 12.h),
                              itemBuilder: (_, idx) => _buildPlanCard(_plans[idx]),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureToggle() {
    return Row(
      children: [
        Expanded(
          child: _segmentChip(
            label: 'Safe Zone',
            selected: _featureType == 'safe_zone',
            onTap: () {
              if (_featureType != 'safe_zone') {
                setState(() => _featureType = 'safe_zone');
                _loadPlans();
              }
            },
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: _segmentChip(
            label: 'Safe Route',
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
    );
  }

  Widget _buildPlanTypeToggle() {
    return Row(
      children: [
        Expanded(
          child: _segmentChip(
            label: 'All Plans',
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
          child: _segmentChip(
            label: 'Single User',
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
          child: _segmentChip(
            label: 'Group Plan',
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

  Widget _segmentChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 11.h),
        decoration: BoxDecoration(
          color: selected ? SafeColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? SafeColors.primary : SafeColors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 12.sp,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSeatSelector() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Group Members (Seats)',
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _seats > 2 ? () => setState(() => _seats--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_seats',
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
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
    final Map? matchingTrial = matchingTrials.isNotEmpty ? matchingTrials.first : null;

    if (matchingTrial != null) {
      final expiresAt = DateTime.tryParse(matchingTrial['expiresAt']?.toString() ?? '');
      final isActive = expiresAt != null && expiresAt.isAfter(DateTime.now());
      final daysLeft = isActive ? expiresAt.difference(DateTime.now()).inDays + 1 : 0;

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
                    ? '7-Day Free Trial Active ($daysLeft day${daysLeft == 1 ? '' : 's'} remaining)'
                    : '7-Day Free Trial Used — Choose a plan below',
                style: TextStyle(
                  fontSize: 12.sp,
                  fontWeight: FontWeight.w600,
                  color: isActive ? Colors.green.shade900 : Colors.grey.shade800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_outlined, color: SafeColors.primary),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Try ${_featureType == 'safe_zone' ? 'Safe Zone' : 'Safe Route'} free for 7 days',
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _isStartingTrial ? null : _startFreeTrial,
            child: Text(_isStartingTrial ? 'Starting...' : 'Start Trial'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(SafePlanModel plan) {
    final seats = plan.planType == 'single' ? 1 : _seats;
    final total = (plan.pricePerMember * seats).toStringAsFixed(2);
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
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: plan.planType == 'group'
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(6.r),
                ),
                child: Text(
                  plan.planType == 'group' ? 'GROUP PLAN' : 'SINGLE USER',
                  style: TextStyle(
                    fontSize: 10.sp,
                    fontWeight: FontWeight.bold,
                    color: plan.planType == 'group'
                        ? Colors.green.shade800
                        : SafeColors.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${plan.currency} $total',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: SafeColors.primary,
                ),
              ),
            ],
          ),
          if (plan.description != null) ...[
            SizedBox(height: 6.h),
            Text(
              plan.description!,
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
            ),
          ],
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: plan.features
                .map(
                  (f) => Chip(
                    label: Text(f, style: TextStyle(fontSize: 11.sp)),
                    backgroundColor: SafeColors.searchBg,
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _openOrderSummary(plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: SafeColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: const Text('Continue to Order Summary'),
            ),
          ),
        ],
      ),
    );
  }
}
