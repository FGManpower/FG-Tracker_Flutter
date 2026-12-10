import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_plan_select_v2_body.dart';
import 'package:flutter/material.dart';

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

  @override
  void initState() {
    super.initState();
    _seats = widget.initialSeats > 0 ? widget.initialSeats : 1;
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Currency is auto-detected by backend from user's country code & Admin Panel packages
      final res = await AttendanceSubscriptionRepo.getPlans();
      if (!mounted) return;
      setState(() {
        _currency = res.currency;
        _plans = res.plans;
        _selectedPlan = _plans.isNotEmpty ? _plans.first : null;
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
    return AttendancePlanSelectV2Body(
      loading: _loading,
      error: _error,
      currency: _currency,
      plans: _plans,
      selectedPlan: _selectedPlan,
      seats: _seats,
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
        final ok = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => AttendanceOrderSummaryScreen(
              plan: _selectedPlan!,
              purchasedSeats: _seats,
              groupId: widget.groupId,
              subscriptionId: widget.subscriptionId,
              orderPurpose: widget.orderPurpose,
            ),
          ),
        );
        if (ok == true && context.mounted) {
          Navigator.pop(context, true);
        }
      },
    );
  }
}
