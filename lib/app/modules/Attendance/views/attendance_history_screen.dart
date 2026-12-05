import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_poll_model.dart';
import 'package:fgtracker/app/modules/Attendance/views/view_attendance_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:intl/intl.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final int groupId;
  final String groupName;
  final bool isAdmin;

  const AttendanceHistoryScreen({
    super.key,
    required this.groupId,
    this.groupName = '',
    this.isAdmin = true,
  });

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen>
    with SingleTickerProviderStateMixin {
  static const Color _primary = AppColors.primaryDarkblue;
  static const Color _bg = AppColors.primarySecondaryBackground;

  late final TabController _tabController;
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  bool _loadingPolls = true;
  bool _loadingSchedules = true;
  bool _loadingReport = true;

  List<AttendancePoll> _polls = [];
  List<AttendanceScheduleModel> _schedules = [];
  Map<String, dynamic>? _report;

  String get _monthParam => DateFormat('yyyy-MM').format(_selectedMonth);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: widget.isAdmin ? 3 : 2, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    await Future.wait([
      _loadPolls(),
      _loadSchedules(),
      if (widget.isAdmin) _loadReport(),
    ]);
  }

  Future<void> _loadPolls() async {
    setState(() => _loadingPolls = true);
    try {
      final res = await AttendanceRepo.getGroupPolls(
        groupId: widget.groupId,
        month: _monthParam,
        limit: 50,
      );
      final raw = (res['data']?['data'] as List?) ??
          (res['data'] as List?) ??
          const [];
      final parsed = raw
          .map(AttendancePoll.fromJson)
          .whereType<AttendancePoll>()
          .toList();
      if (mounted) setState(() => _polls = parsed);
    } catch (e) {
      if (mounted) Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _loadingPolls = false);
    }
  }

  Future<void> _loadSchedules() async {
    setState(() => _loadingSchedules = true);
    try {
      final res = await AttendanceRepo.getGroupSchedules(widget.groupId);
      final raw = (res['data']?['schedules'] as List?) ?? const [];
      final parsed = raw
          .whereType<Map>()
          .map((e) =>
              AttendanceScheduleModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      if (mounted) setState(() => _schedules = parsed);
    } catch (e) {
      if (mounted) Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) setState(() => _loadingSchedules = false);
    }
  }

  Future<void> _loadReport() async {
    setState(() => _loadingReport = true);
    try {
      final res = await AttendanceRepo.getMonthlyReport(
        groupId: widget.groupId,
        month: _monthParam,
      );
      if (mounted) {
        setState(() {
          _report = res['data'] is Map
              ? Map<String, dynamic>.from(res['data'] as Map)
              : null;
        });
      }
    } catch (_) {
      // Optional for non-admins
    } finally {
      if (mounted) setState(() => _loadingReport = false);
    }
  }

  Future<void> _changeScheduleStatus(
      AttendanceScheduleModel s, String newStatus) async {
    try {
      await AttendanceRepo.updateScheduleStatus(s.id, newStatus);
      Fluttertoast.showToast(msg: 'Schedule marked $newStatus');
      _loadSchedules();
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    }
  }

  void _shiftMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta);
    });
    _loadPolls();
    if (widget.isAdmin) _loadReport();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text(widget.groupName.isNotEmpty
            ? '${widget.groupName} • Attendance'
            : 'Group Attendance History'),
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
            const Tab(text: 'Daily Polls'),
            const Tab(text: 'Schedules'),
            if (widget.isAdmin) const Tab(text: 'Monthly Report'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () => _shiftMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5.sp,
                  ),
                ),
                IconButton(
                  onPressed: () => _shiftMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildDailyTab(),
                _buildSchedulesTab(),
                if (widget.isAdmin) _buildReportTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyTab() {
    if (_loadingPolls) return const Center(child: CircularProgressIndicator());
    if (_polls.isEmpty) {
      return Center(
        child: Text(
          'No attendance records for ${DateFormat('MMM yyyy').format(_selectedMonth)}.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13.sp),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadPolls,
      child: ListView.separated(
        padding: EdgeInsets.all(14.w),
        itemCount: _polls.length,
        separatorBuilder: (_, __) => SizedBox(height: 10.h),
        itemBuilder: (_, i) {
          final p = _polls[i];
          return InkWell(
            onTap: () => ViewAttendanceSheet.show(
              context,
              p.id,
              groupName: widget.groupName,
              isAdmin: widget.isAdmin,
            ),
            borderRadius: BorderRadius.circular(14.r),
            child: Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 14.sp),
                        ),
                        SizedBox(height: 3.h),
                        Text(
                          '${p.longDate.isNotEmpty ? p.longDate : (p.eventDate ?? '')}'
                          '${p.formattedEventTime != null ? ' • ${p.formattedEventTime}' : ''}',
                          style: TextStyle(
                              color: Colors.grey.shade600, fontSize: 12.sp),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Marked: ${p.totalVotes}',
                          style: TextStyle(
                            color: _primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: p.isOpen
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      p.isOpen ? 'Open' : 'Closed',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w700,
                        color: p.isOpen
                            ? const Color(0xFF15803D)
                            : Colors.grey.shade700,
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSchedulesTab() {
    if (_loadingSchedules) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_schedules.isEmpty) {
      return Center(
        child: Text(
          'No multi-day or monthly schedules created yet.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13.sp),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadSchedules,
      child: ListView.separated(
        padding: EdgeInsets.all(14.w),
        itemCount: _schedules.length,
        separatorBuilder: (_, __) => SizedBox(height: 10.h),
        itemBuilder: (_, i) {
          final s = _schedules[i];
          final isActive = s.status == 'active';
          final isPaused = s.status == 'paused';
          return Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.title,
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14.sp),
                      ),
                    ),
                    Chip(
                      label: Text(s.status.toUpperCase(),
                          style: TextStyle(fontSize: 10.sp)),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                Text(
                  '${s.startDate} → ${s.endDate} • ${s.startTime} – ${s.endTime}',
                  style:
                      TextStyle(color: Colors.grey.shade700, fontSize: 12.sp),
                ),
                SizedBox(height: 4.h),
                Text(
                  'Auto-posts ${s.notifyBeforeMinutes} min before start time',
                  style: TextStyle(color: _primary, fontSize: 11.5.sp),
                ),
                if (widget.isAdmin && (isActive || isPaused)) ...[
                  SizedBox(height: 8.h),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: () => _changeScheduleStatus(
                            s, isActive ? 'paused' : 'active'),
                        child: Text(isActive ? 'Pause' : 'Resume'),
                      ),
                      SizedBox(width: 8.w),
                      TextButton(
                        onPressed: () =>
                            _changeScheduleStatus(s, 'cancelled'),
                        child: const Text('Cancel',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReportTab() {
    if (_loadingReport) {
      return const Center(child: CircularProgressIndicator());
    }
    final members = (_report?['members'] as List?) ?? const [];
    final totalDays = _report?['totalDays'] ?? 0;
    if (members.isEmpty) {
      return Center(
        child: Text(
          'No monthly report data for $_monthParam.',
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13.sp),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: EdgeInsets.all(14.w),
        children: [
          Container(
            padding: EdgeInsets.all(14.w),
            margin: EdgeInsets.only(bottom: 12.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Text(
              'Total Attendance Days in $_monthParam: $totalDays',
              style: TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 14.sp, color: _primary),
            ),
          ),
          for (final m in members.whereType<Map>())
            Container(
              margin: EdgeInsets.only(bottom: 8.h),
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${m['name'] ?? 'Member'}',
                          style: TextStyle(
                              fontWeight: FontWeight.w600, fontSize: 13.5.sp),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          'Fixed: ${m['fixedLocationCount'] ?? 0}  •  Field: ${m['fieldLocationCount'] ?? 0}',
                          style: TextStyle(
                              fontSize: 11.5.sp, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${m['totalMarked'] ?? 0} / $totalDays',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5.sp,
                      color: _primary,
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
