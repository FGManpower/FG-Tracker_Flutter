import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_plan_details_screen.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_assign_members_v2_body.dart';
import 'package:flutter/material.dart';

class AttendanceAssignMemberScreen extends StatefulWidget {
  final int? groupId; // kept for backward compat, not used for filtering
  final int? subscriptionId;
  final int purchasedSeats;
  final List<dynamic>? groupMembers; // kept for compat, ignored
  final List<int>? initialAssignedIds;

  const AttendanceAssignMemberScreen({
    super.key,
    this.groupId,
    this.subscriptionId,
    this.purchasedSeats = 1,
    this.groupMembers,
    this.initialAssignedIds,
  });

  @override
  State<AttendanceAssignMemberScreen> createState() =>
      _AttendanceAssignMemberScreenState();
}

class _AttendanceAssignMemberScreenState
    extends State<AttendanceAssignMemberScreen> {
  bool _loading = true;
  bool _saving = false;
  int _purchasedSeats = 1;
  int _topupSeats = 1;
  int? _subscriptionId;

  // Flat list of all co-group members (deduplicated across all groups)
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _subscriptions = [];
  late Set<int> _assignedIds;

  @override
  void initState() {
    super.initState();
    _purchasedSeats = widget.purchasedSeats;
    _subscriptionId = widget.subscriptionId;
    _assignedIds = Set<int>.from(widget.initialAssignedIds ?? const []);
    _init();
  }

  Future<void> _init() async {
    setState(() => _loading = true);
    try {
      final res = await AttendanceSubscriptionRepo.getMyMembers(
        subscriptionId: _subscriptionId,
      );
      if (!mounted) return;
      setState(() {
        _members = res.members;
        _subscriptions = res.subscriptions;
        if (widget.initialAssignedIds == null) {
          _assignedIds = Set<int>.from(res.assignedMemberIds);
        }
        if (res.purchasedSeats > 0 || res.subscriptionId == null) {
          _purchasedSeats = res.purchasedSeats;
        }
        if (res.subscriptionId != null) _subscriptionId = res.subscriptionId;
      });
    } catch (e) {
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_failedToLoadMembers,
          message: context.l10n.att_couldNotLoadMembers('$e'),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  int? _extractId(Map<String, dynamic> m) {
    final raw = m['userId'] ?? m['UserId'] ?? m['id'];
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  String _extractName(Map<String, dynamic> m) {
    final dbName = (m['name'] ?? m['Name'] ?? m['userName'])?.toString();
    final phone =
        (m['mobileNo'] ?? m['MobileNo'] ?? m['phone'] ?? m['phoneNumber'])
            ?.toString();
    final cc = (m['countryCode'] ?? m['country_code'])?.toString();
    return ContactNameResolver.instance.resolve(
      phone: phone,
      countryCode: cc,
      dbName: dbName,
      fallback: context.l10n.att_member,
    );
  }

  Future<void> _saveAssignments() async {
    if (_subscriptionId == null && _purchasedSeats == 0) {
      AttendanceFeedbackDialog.showWarning(
        context: context,
        title: context.l10n.att_planRequired,
        message: context.l10n.att_pleasePurchasePlanFirst,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await AttendanceSubscriptionRepo.updateMemberSeats(
        subscriptionId: _subscriptionId,
        replaceUserIds: _assignedIds.toList(),
      );
      if (mounted) {
        setState(() => _saving = false);
        await AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: context.l10n.att_seatsUpdated,
          message: context.l10n.att_memberSeatsUpdatedSuccess,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_updateFailed,
          message: e,
        );
      }
    }
  }

  Future<void> _openTopupSummary() async {
    final isNewSub = _subscriptionId == null;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendancePlanDetailsScreen(
          groupId: widget.groupId,
          initialSeats: _topupSeats,
          subscriptionId: _subscriptionId,
          orderPurpose: isNewSub ? 'new_subscription' : 'topup_seats',
        ),
      ),
    );
    if (ok == true) _init();
  }

  @override
  Widget build(BuildContext context) {
    return AttendanceAssignMembersV2Body(
      loading: _loading,
      saving: _saving,
      purchasedSeats: _purchasedSeats,
      topupSeats: _topupSeats,
      subscriptionId: _subscriptionId,
      subscriptions: _subscriptions,
      onSelectSubscription: (sid) {
        if (sid == _subscriptionId) return;
        setState(() => _subscriptionId = sid);
        _init();
      },
      members: _members,
      assignedIds: _assignedIds,
      extractId: _extractId,
      extractName: _extractName,
      onToggleMember: (uid, val) {
        setState(() {
          if (val == true) {
            if (_assignedIds.length >= _purchasedSeats) {
              AttendanceFeedbackDialog.showWarning(
                context: context,
                title: context.l10n.att_seatLimitReached,
                message: context.l10n.att_allSeatsUsedMessage(_purchasedSeats),
              );
              return;
            }
            _assignedIds.add(uid);
          } else {
            _assignedIds.remove(uid);
          }
        });
      },
      onDecrementTopup:
          _topupSeats > 1 ? () => setState(() => _topupSeats--) : null,
      onIncrementTopup: () => setState(() => _topupSeats++),
      onOpenTopupSummary: _openTopupSummary,
      onSaveAssignments: _saveAssignments,
      onBackNoSeats: () => Navigator.pop(context, false),
    );
  }
}
