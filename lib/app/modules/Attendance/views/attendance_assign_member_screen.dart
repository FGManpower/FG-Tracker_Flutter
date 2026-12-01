import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_assign_members_v2_body.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';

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
      final res = await AttendanceSubscriptionRepo.getMyMembers();
      if (!mounted) return;
      setState(() {
        _members = res.members;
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
        Fluttertoast.showToast(msg: 'Could not load members: $e');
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

  String _extractName(Map<String, dynamic> m) =>
      (m['name'] ?? m['Name'] ?? m['userName'] ?? 'Member').toString();

  Future<void> _saveAssignments() async {
    if (_subscriptionId == null && _purchasedSeats == 0) {
      Fluttertoast.showToast(msg: 'Please purchase a plan first.');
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
        Fluttertoast.showToast(msg: 'Member seats updated!');
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  Future<void> _openTopupSummary() async {
    final plansRes = await AttendanceSubscriptionRepo.getPlans();
    if (!mounted || plansRes.plans.isEmpty) {
      Fluttertoast.showToast(msg: 'No active plan found.');
      return;
    }
    final isNewSub = _subscriptionId == null;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceOrderSummaryScreen(
          plan: plansRes.plans.first,
          purchasedSeats: _topupSeats,
          groupId: widget.groupId,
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
      members: _members,
      assignedIds: _assignedIds,
      extractId: _extractId,
      extractName: _extractName,
      onToggleMember: (uid, val) {
        setState(() {
          if (val == true) {
            if (_assignedIds.length >= _purchasedSeats) {
              Fluttertoast.showToast(
                msg:
                    'All $_purchasedSeats seats are used. Buy extra seats below or uncheck a member to replace.',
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
