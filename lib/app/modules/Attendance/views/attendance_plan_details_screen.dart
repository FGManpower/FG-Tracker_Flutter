import 'dart:io';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_plan_select_v2_body.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class AttendancePlanDetailsScreen extends StatefulWidget {
  final int? groupId;
  final int initialSeats;
  final int? subscriptionId;
  final String orderPurpose;

  const AttendancePlanDetailsScreen({
    super.key,
    this.groupId,
    this.initialSeats = 5,
    this.subscriptionId,
    this.orderPurpose = 'new_subscription',
  });

  @override
  State<AttendancePlanDetailsScreen> createState() =>
      _AttendancePlanDetailsScreenState();
}

class _AttendancePlanDetailsScreenState
    extends State<AttendancePlanDetailsScreen> {
  bool _loading = true;
  String? _error;
  String _currency = 'INR';
  List<AttendancePlanModel> _plans = [];
  AttendancePlanModel? _selectedPlan;
  late int _seats;
  bool? _includeSafeZoneMode;

  @override
  void initState() {
    super.initState();
    _seats = widget.initialSeats > 0 ? widget.initialSeats : 1;
    if (widget.orderPurpose == 'topup_safezone') {
      _includeSafeZoneMode = true;
    } else if (widget.orderPurpose == 'topup_seats') {
      _includeSafeZoneMode = false;
    }
    _loadPlans();
  }

  List<AttendancePlanModel> get _visiblePlans {
    if (_includeSafeZoneMode == true) {
      return _plans.where((p) => p.safeZoneAddonEnabled).toList();
    }
    if (_includeSafeZoneMode == false) {
      return _plans.where((p) => !p.safeZoneAddonEnabled).toList();
    }
    return _plans;
  }

  void _selectMode(bool withSafeZone) {
    setState(() {
      _includeSafeZoneMode = withSafeZone;
      final list = _visiblePlans;
      _selectedPlan = list.isNotEmpty ? list.first : null;
      if (_selectedPlan != null) {
        if (_seats < _selectedPlan!.minMembers) {
          _seats = _selectedPlan!.minMembers;
        }
        if (_selectedPlan!.maxMembers != null &&
            _seats > _selectedPlan!.maxMembers!) {
          _seats = _selectedPlan!.maxMembers!;
        }
      }
    });
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Currency is auto-detected by backend from user's country code & Admin Panel packages
      final res = await AttendanceSubscriptionRepo.getPlans();
      var loadedPlans = res.plans;
      var loadedCurrency = res.currency;

      if (Platform.isIOS && loadedPlans.isNotEmpty) {
        final idByPlanId = <int, String>{};
        for (final p in loadedPlans) {
          idByPlanId[p.id] = AppleIapService.instance.resolveAttendanceProductId(
            billingInterval: p.billingInterval,
            durationMonths: p.durationMonths,
            orderPurpose: widget.orderPurpose,
            includeSafeZone: p.safeZoneAddonEnabled,
            purchasedSeats: _seats,
          );
        }
        final storeProducts =
            await AppleIapService.instance.fetchProducts(idByPlanId.values.toSet());
        if (storeProducts.isNotEmpty) {
          loadedPlans = loadedPlans.map((p) {
            final prod = storeProducts[idByPlanId[p.id]];
            if (prod == null) return p;
            if (prod.currencyCode.isNotEmpty) loadedCurrency = prod.currencyCode;
            return p.copyWithPrice(
              pricePerMember: prod.rawPrice,
              currency: prod.currencyCode.isNotEmpty ? prod.currencyCode : p.currency,
            );
          }).toList();
        }
      }

      if (!mounted) return;
      setState(() {
        _currency = loadedCurrency;
        _plans = loadedPlans;
        final list = _visiblePlans;
        _selectedPlan = list.isNotEmpty ? list.first : null;
        if (_selectedPlan != null) {
          if (_seats < _selectedPlan!.minMembers) {
            _seats = _selectedPlan!.minMembers;
          }
          if (_selectedPlan!.maxMembers != null &&
              _seats > _selectedPlan!.maxMembers!) {
            _seats = _selectedPlan!.maxMembers!;
          }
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

  @override
  Widget build(BuildContext context) {
    if (_includeSafeZoneMode == null) {
      return _buildModeSelectionScreen(context);
    }

    final isTopup = widget.orderPurpose == 'topup_seats' ||
        widget.orderPurpose == 'topup_safezone';

    return AttendancePlanSelectV2Body(
      loading: _loading,
      error: _error,
      currency: _currency,
      plans: _visiblePlans,
      selectedPlan: _selectedPlan,
      seats: _seats,
      includeSafeZoneMode: _includeSafeZoneMode == true,
      onBackOverride: isTopup
          ? null
          : () => setState(() => _includeSafeZoneMode = null),
      onRefresh: _loadPlans,
      onRetry: _loadPlans,
      onSelectPlan: (plan) {
        setState(() {
          _selectedPlan = plan;
          if (_seats < plan.minMembers) {
            _seats = plan.minMembers;
          }
          if (plan.maxMembers != null && _seats > plan.maxMembers!) {
            _seats = plan.maxMembers!;
          }
        });
      },
      onDecrementSeats: (_selectedPlan != null && _seats > _selectedPlan!.minMembers)
          ? () => setState(() => _seats--)
          : null,
      onIncrementSeats: (_selectedPlan != null &&
              (_selectedPlan!.maxMembers == null ||
                  _seats < _selectedPlan!.maxMembers!))
          ? () => setState(() => _seats++)
          : null,
      onContinue: () async {
        final withSafeZone = _includeSafeZoneMode == true;
        final ok = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AttendanceOrderSummaryScreen(
              plan: _selectedPlan!,
              purchasedSeats: _seats,
              groupId: widget.groupId,
              subscriptionId: widget.subscriptionId,
              orderPurpose: widget.orderPurpose,
              initialIncludeSafeZone: withSafeZone,
              lockSafeZone: true,
            ),
          ),
        );
        if (ok == true && context.mounted) {
          Navigator.pop(context, true);
        }
      },
    );
  }

  Widget _buildModeSelectionScreen(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
                  child: Row(
                    children: [
                      const AppBackButton(),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.l10n.att_attendancePlans,
                              style: TextStyle(
                                fontSize: 18.sp,
                                fontWeight: FontWeight.w700,
                                color: AttendanceV2Theme.textPrimary,
                              ),
                            ),
                            Text(
                              context.l10n.att_chooseSafeZoneGeofencing,
                              style: TextStyle(
                                fontSize: 11.5.sp,
                                color: AttendanceV2Theme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
                    children: [
                      _modeCard(
                        title: context.l10n.att_attendanceWithoutSafeZone,
                        subtitle:
                            context.l10n.att_attendanceWithoutSafeZoneDesc,
                        badge: context.l10n.att_basePlans,
                        icon: Icons.event_available_rounded,
                        bullets: [
                          context.l10n.att_featureDailyCheckInOut,
                          context.l10n.att_featureSheetsReports,
                          context.l10n.att_featureNoSafeZoneRestriction,
                        ],
                        onTap: () => _selectMode(false),
                      ),
                      SizedBox(height: 16.h),
                      _modeCard(
                        title: context.l10n.att_attendanceSafeZoneBundle,
                        subtitle:
                            context.l10n.att_attendanceSafeZoneBundleDesc,
                        badge: context.l10n.att_withSafeZone,
                        icon: Icons.radar_rounded,
                        bullets: [
                          context.l10n.att_featureEverythingInBase,
                          context.l10n.att_featureCompulsorySafeZone,
                          context.l10n.att_featureRealtimeBoundary,
                        ],
                        onTap: () => _selectMode(true),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeCard({
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required List<String> bullets,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22.r),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22.r),
        child: Container(
          padding: EdgeInsets.all(20.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22.r),
            border: Border.all(
              color: AttendanceV2Theme.cardBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 50.w,
                    height: 50.w,
                    decoration: BoxDecoration(
                      color: AttendanceV2Theme.tint,
                      borderRadius: BorderRadius.circular(15.r),
                    ),
                    child: Icon(
                      icon,
                      color: AttendanceV2Theme.primary,
                      size: 26.sp,
                    ),
                  ),
                  SizedBox(width: 14.w),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: AttendanceV2Theme.tint,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            badge,
                            style: TextStyle(
                              fontSize: 10.5.sp,
                              fontWeight: FontWeight.w700,
                              color: AttendanceV2Theme.primary,
                            ),
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.w700,
                            color: AttendanceV2Theme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16.sp,
                    color: AttendanceV2Theme.textSecondary,
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5.sp,
                  color: AttendanceV2Theme.textSecondary,
                  height: 1.4,
                ),
              ),
              SizedBox(height: 12.h),
              const Divider(height: 1, color: AttendanceV2Theme.cardBorder),
              SizedBox(height: 10.h),
              ...bullets.map(
                (b) => Padding(
                  padding: EdgeInsets.only(bottom: 6.h),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 15.sp,
                        color: AttendanceV2Theme.successHero,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          b,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w500,
                            color: AttendanceV2Theme.textPrimary,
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
    );
  }
}
