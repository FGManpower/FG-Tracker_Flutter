import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/starter_checkout_service.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_assign_member_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_plan_details_screen.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_trial_v2_body.dart';
import 'package:flutter/material.dart';

class AttendanceTrialDetailsScreen extends StatefulWidget {
  final int? groupId;
  final List<dynamic>? groupMembers;
  final AttendanceSubscriptionStatusModel? initialStatus;

  const AttendanceTrialDetailsScreen({
    super.key,
    this.groupId,
    this.groupMembers,
    this.initialStatus,
  });

  @override
  State<AttendanceTrialDetailsScreen> createState() =>
      _AttendanceTrialDetailsScreenState();
}

class _AttendanceTrialDetailsScreenState
    extends State<AttendanceTrialDetailsScreen> {
  bool _loading = true;
  bool _startingTrial = false;
  String? _error;
  AttendanceMyPlanModel? _myPlan;

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final myPlan =
          await AttendanceSubscriptionRepo.getMyPlan(groupId: widget.groupId);
      if (!mounted) return;
      setState(() {
        _myPlan = myPlan;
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

  Future<void> _startTrial() async {
    if (_startingTrial) return;
    setState(() => _startingTrial = true);
    try {
      final starterOffer = _myPlan?.starterOffer;
      if (starterOffer != null && starterOffer.eligible) {
        await StarterCheckoutService.instance.startFirstMonthStarter(
          module: 'attendance',
          offer: starterOffer,
          groupId: widget.groupId,
        );
        if (mounted) {
          await AttendanceFeedbackDialog.showSuccess(
            context: context,
            title: '1st Month Activated',
            message:
                'Your 1-month Attendance starter plan (${starterOffer.formattedPrice}) is now active.',
          );
        }
      } else {
        final res = await TrialOverviewRepo.startModuleTrial('attendance');
        if (mounted) {
          await AttendanceFeedbackDialog.showSuccess(
            context: context,
            title: context.l10n.att_trialActivated,
            message: res['message']?.toString() ??
                context.l10n.att_trialStartedMessage,
          );
        }
      }
      await _loadOverview();
    } catch (e) {
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: 'Could Not Start Plan',
          message: e,
        );
      }
    } finally {
      if (mounted) setState(() => _startingTrial = false);
    }
  }

  Future<void> _openPlans() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendancePlanDetailsScreen(
          groupId: widget.groupId,
          initialSeats: widget.initialStatus?.groupMemberCount ?? 5,
        ),
      ),
    );
    if (ok == true) {
      await _loadOverview();
      if (mounted && widget.groupId != null) {
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _renewSub(AttendanceOwnedSubscriptionModel sub) async {
    final plansRes =
        await AttendanceSubscriptionRepo.getPlans(currency: sub.currency);
    final match = plansRes.plans.where((p) => p.id == sub.planId).toList();
    if (!mounted) return;
    if (match.isEmpty && plansRes.plans.isEmpty) {
      AttendanceFeedbackDialog.showWarning(
        context: context,
        title: context.l10n.att_planUnavailable,
        message: context.l10n.att_planNoLongerAvailable,
      );
      _openPlans();
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceOrderSummaryScreen(
          plan: match.isNotEmpty ? match.first : plansRes.plans.first,
          purchasedSeats: sub.purchasedSeats,
          groupId: sub.groupId ?? widget.groupId,
          subscriptionId: sub.id,
          orderPurpose: 'renew_subscription',
        ),
      ),
    );
    if (ok == true) {
      await _loadOverview();
      if (mounted && widget.groupId != null) {
        Navigator.pop(context, true);
      }
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final trialActive = _myPlan?.trialStatus == 'active';
    final trialDays = _myPlan?.trialDaysRemaining ?? 0;
    final canStartStarter = (_myPlan?.starterOffer.eligible ?? false) &&
        _myPlan?.trialStatus == null;
    final canStartTrial =
        canStartStarter ||
        ((_myPlan?.canStartTrial ?? false) && _myPlan?.trialStatus == null);

    return AttendanceTrialV2Body(
      loading: _loading,
      error: _error,
      myPlan: _myPlan,
      initialStatus: widget.initialStatus,
      trialActive: trialActive,
      trialDays: trialDays,
      canStartTrial: canStartTrial,
      startingTrial: _startingTrial,
      onStartTrial: _startTrial,
      formatDate: _formatDate,
      onRefresh: _loadOverview,
      onRetry: _loadOverview,
      onOpenPlans: _openPlans,
      onOpenAssignMembers: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AttendanceAssignMemberScreen(
              groupId: widget.groupId,
              groupMembers: widget.groupMembers,
              purchasedSeats: widget.initialStatus?.purchasedSeats ?? 0,
            ),
          ),
        );
        _loadOverview();
      },
      onOpenSubAssign: (sub) async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AttendanceAssignMemberScreen(
              groupId: widget.groupId ?? sub.groupId,
              subscriptionId: sub.id,
              purchasedSeats: sub.purchasedSeats,
              groupMembers: widget.groupMembers,
            ),
          ),
        );
        _loadOverview();
      },
      onRenewSub: _renewSub,
    );
  }
}
