import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Repositories/GroupRepo.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_order_summary_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';

class AttendanceAssignMemberScreen extends StatefulWidget {
  final int? groupId;
  final int? subscriptionId;
  final int purchasedSeats;
  final List<dynamic>? groupMembers;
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
  static const Color _primary = AppColors.primaryDarkblue;
  static const Color _bg = AppColors.primarySecondaryBackground;

  bool _loading = true;
  bool _saving = false;
  int? _selectedGroupId;
  int _purchasedSeats = 1;
  int _topupSeats = 1;

  List<Map<String, dynamic>> _adminGroups = [];
  List<Map<String, dynamic>> _members = [];
  late Set<int> _assignedIds;

  @override
  void initState() {
    super.initState();
    _selectedGroupId = widget.groupId;
    _purchasedSeats = widget.purchasedSeats;
    _assignedIds = Set<int>.from(widget.initialAssignedIds ?? const []);
    _init();
  }

  Future<void> _init() async {
    setState(() => _loading = true);
    try {
      if (widget.groupMembers != null && widget.groupMembers!.isNotEmpty) {
        _members = widget.groupMembers!
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }

      if (_selectedGroupId == null) {
        final groupRes = await GroupRepo.getGroupData();
        final groups = groupRes.data?.groupData ?? const [];
        _adminGroups = groups
            .map((g) => {'id': g.id, 'name': g.groupName ?? 'Group #${g.id}'})
            .toList();
        if (_adminGroups.isNotEmpty) {
          _selectedGroupId = (_adminGroups.first['id'] as num?)?.toInt();
        }
      }

      if (_selectedGroupId != null) {
        final status = await AttendanceSubscriptionRepo.getSubscriptionStatus(
            _selectedGroupId!);
        if (status.hasActiveSubscription && status.accessType == 'subscription') {
          _purchasedSeats = status.purchasedSeats;
        } else {
          _purchasedSeats = 0;
        }
        if (widget.initialAssignedIds == null) {
          _assignedIds = Set<int>.from(status.assignedMemberIds);
        }
        if (_members.isEmpty) {
          final memberRes =
              await GroupRepo.getMemberData(_selectedGroupId.toString());
          final rawMembers = memberRes.memberData ?? const [];
          _members = rawMembers
              .map((m) => {
                    'userId': m.userId,
                    'Name': m.name ?? 'Member',
                  })
              .toList();
        }
      }
    } catch (_) {
      // Graceful fallback
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onGroupChanged(int? gid) async {
    if (gid == null || gid == _selectedGroupId) return;
    setState(() {
      _selectedGroupId = gid;
      _members = [];
      _loading = true;
    });
    try {
      final status =
          await AttendanceSubscriptionRepo.getSubscriptionStatus(gid);
      final memberRes = await GroupRepo.getMemberData(gid.toString());
      final rawMembers = memberRes.memberData ?? const [];
      if (!mounted) return;
      setState(() {
        _assignedIds = Set<int>.from(status.assignedMemberIds);
        if (status.purchasedSeats > 0) _purchasedSeats = status.purchasedSeats;
        _members = rawMembers
            .map((m) => {'userId': m.userId, 'Name': m.name ?? 'Member'})
            .toList();
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  int? _extractId(Map<String, dynamic> m) {
    final raw = m['userId'] ?? m['UserId'] ?? m['id'];
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw');
  }

  String _extractName(Map<String, dynamic> m) =>
      (m['Name'] ?? m['name'] ?? m['userName'] ?? 'Member').toString();

  Future<void> _saveAssignments() async {
    if (_selectedGroupId == null) {
      Fluttertoast.showToast(msg: 'Please select a group first.');
      return;
    }
    setState(() => _saving = true);
    try {
      await AttendanceSubscriptionRepo.updateMemberSeats(
        groupId: _selectedGroupId!,
        subscriptionId: widget.subscriptionId,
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
      Fluttertoast.showToast(msg: 'No active plan found for top-up.');
      return;
    }
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceOrderSummaryScreen(
          plan: plansRes.plans.first,
          purchasedSeats: _topupSeats,
          groupId: _selectedGroupId,
          subscriptionId: widget.subscriptionId,
          orderPurpose: 'topup_seats',
        ),
      ),
    );
    if (ok == true) _init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Assign Attendance Members'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_adminGroups.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
                    child: DropdownButtonFormField<int>(
                      value: _selectedGroupId,
                      decoration: InputDecoration(
                        labelText: 'Select Group',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      items: _adminGroups
                          .map((g) => DropdownMenuItem<int>(
                                value: (g['id'] as num).toInt(),
                                child: Text('${g['name']}'),
                              ))
                          .toList(),
                      onChanged: _onGroupChanged,
                    ),
                  ),
                Container(
                  margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 8.h),
                  padding: EdgeInsets.all(14.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: AppColors.textbordercolor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Seat Usage',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.sp,
                            ),
                          ),
                          Text(
                            'Only assigned members can mark attendance',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 10.w, vertical: 5.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(20.r),
                        ),
                        child: Text(
                          '${_assignedIds.length} / $_purchasedSeats seats',
                          style: TextStyle(
                            color: _primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5.sp,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _members.isEmpty
                      ? const Center(child: Text('No group members found.'))
                      : ListView.separated(
                          padding: EdgeInsets.symmetric(
                              horizontal: 16.w, vertical: 6.h),
                          itemCount: _members.length,
                          separatorBuilder: (_, __) => SizedBox(height: 6.h),
                          itemBuilder: (_, i) {
                            final m = _members[i];
                            final uid = _extractId(m);
                            if (uid == null) return const SizedBox.shrink();
                            final assigned = _assignedIds.contains(uid);
                            return Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12.r),
                                border: Border.all(
                                  color: assigned
                                      ? _primary.withValues(alpha: 0.4)
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: CheckboxListTile(
                                value: assigned,
                                activeColor: _primary,
                                title: Text(
                                  _extractName(m),
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5.sp,
                                  ),
                                ),
                                subtitle: Text(
                                  assigned
                                      ? 'Assigned (Can mark attendance)'
                                      : 'Unassigned (Revoked / No access)',
                                  style: TextStyle(
                                    fontSize: 11.5.sp,
                                    color: assigned
                                        ? const Color(0xFF16A34A)
                                        : Colors.grey.shade600,
                                  ),
                                ),
                                onChanged: (val) {
                                  setState(() {
                                    if (val == true) {
                                      if (_assignedIds.length >=
                                          _purchasedSeats) {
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
                              ),
                            );
                          },
                        ),
                ),
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 12,
                        offset: const Offset(0, -4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Need more seats?',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5.sp,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _topupSeats > 1
                                ? () => setState(() => _topupSeats--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text('+$_topupSeats',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          IconButton(
                            onPressed: () => setState(() => _topupSeats++),
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                          OutlinedButton(
                            onPressed: _openTopupSummary,
                            child: const Text('Top Up'),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      SizedBox(
                        width: double.infinity,
                        height: 48.h,
                        child: ElevatedButton(
                          onPressed: _saving
                              ? null
                              : _purchasedSeats == 0
                                  ? () => Navigator.pop(context, false)
                                  : _saveAssignments,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: Text(
                            _saving
                                ? 'Saving...'
                                : _purchasedSeats == 0
                                    ? 'Buy a Plan First to Assign Seats'
                                    : 'Save Member Assignments',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5.sp,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
