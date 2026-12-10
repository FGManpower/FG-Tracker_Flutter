import 'package:fgtracker/app/Data/Repositories/attendance_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_poll_model.dart';
import 'package:fgtracker/app/modules/Attendance/views/view_attendance_sheet.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/components/member_progress_row.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/components/segmented_pill.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/components/stat_card.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/components/status_chip.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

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
  late final TabController _tabController;
  int _activeTab = 0;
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
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging && _activeTab != _tabController.index) {
        setState(() => _activeTab = _tabController.index);
      }
    });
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
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_failedToLoadHistory,
          message: e,
        );
      }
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
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_failedToLoadSchedules,
          message: e,
        );
      }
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
      if (mounted) {
        AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: context.l10n.att_scheduleUpdated,
          message: context.l10n.att_scheduleMarkedStatus(newStatus),
        );
      }
      _loadSchedules();
    } catch (e) {
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_updateFailed,
          message: e,
        );
      }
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
    final tabLabels = <String>[
      context.l10n.att_dailyPolls,
      context.l10n.att_schedules,
      if (widget.isAdmin) context.l10n.att_monthly,
    ];

    return Scaffold(
      backgroundColor: AttendanceTokens.background,
      body: Column(
        children: [
          // ── Primary Header with Segmented Tabs ──
          Container(
            color: AttendanceTokens.primary,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AttendanceTokens.screenPadding,
                  10.h,
                  AttendanceTokens.screenPadding,
                  14.h,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AppBackButton(
                          onTap: () => Navigator.of(context).pop(),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.l10n.att_attendanceHistory,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AttendanceTokens.textStyle(
                                  size: 18,
                                  weight: FontWeight.w700,
                                  color: AttendanceTokens.surface,
                                ),
                              ),
                              if (widget.groupName.isNotEmpty) ...[
                                SizedBox(height: 2.h),
                                Text(
                                  widget.groupName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AttendanceTokens.textStyle(
                                    size: 12.5,
                                    weight: FontWeight.w400,
                                    color: AttendanceTokens.surface
                                        .withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 14.h),
                    SegmentedPill(
                      labels: tabLabels,
                      selectedIndex: _activeTab,
                      height: 36,
                      showSelectedShadow: false,
                      trackColor:
                          AttendanceTokens.surface.withValues(alpha: 0.14),
                      selectedColor: AttendanceTokens.surface,
                      selectedTextColor: AttendanceTokens.headerTabText,
                      unselectedTextColor:
                          AttendanceTokens.surface.withValues(alpha: 0.85),
                      onSelected: (index) {
                        setState(() => _activeTab = index);
                        _tabController.animateTo(index);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ── Month Switcher Card ──
          Padding(
            padding: EdgeInsets.fromLTRB(
              AttendanceTokens.screenPadding,
              AttendanceTokens.cardGap,
              AttendanceTokens.screenPadding,
              0,
            ),
            child: Container(
              padding: EdgeInsets.all(6.w),
              decoration: BoxDecoration(
                color: AttendanceTokens.surface,
                borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
                border: Border.all(color: AttendanceTokens.border, width: 1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    button: true,
                    label: context.l10n.att_previousMonth,
                    child: IconButton(
                      constraints:
                          BoxConstraints(minWidth: 40.w, minHeight: 40.w),
                      tooltip: context.l10n.att_previousMonth,
                      onPressed: () => _shiftMonth(-1),
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: AttendanceTokens.textPrimary,
                        size: 22.sp,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('MMMM yyyy').format(_selectedMonth),
                        style: AttendanceTokens.textStyle(
                          size: 15,
                          weight: FontWeight.w700,
                          color: AttendanceTokens.textPrimary,
                        ),
                      ),
                      if (_activeTab == 0 && !_loadingPolls) ...[
                        SizedBox(height: 1.h),
                        Text(
                          context.l10n.att_pollsSummary(
                            _polls.length,
                            _polls.where((p) => p.isOpen).length,
                          ),
                          style: AttendanceTokens.textStyle(
                            size: 11,
                            weight: FontWeight.w500,
                            color: AttendanceTokens.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  Semantics(
                    button: true,
                    label: context.l10n.att_nextMonth,
                    child: IconButton(
                      constraints:
                          BoxConstraints(minWidth: 40.w, minHeight: 40.w),
                      tooltip: context.l10n.att_nextMonth,
                      onPressed: () => _shiftMonth(1),
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: AttendanceTokens.textPrimary,
                        size: 22.sp,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Tab Views ──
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

  Widget _buildEmptyState(
    IconData icon,
    String title, {
    String? helper,
    bool showGoToCurrentMonth = true,
  }) {
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;
    final currentMonthLabel = DateFormat('MMMM yyyy').format(now);

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24.w, 16.h, 24.w, 64.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 102.w,
              height: 102.w,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 96.w,
                    height: 96.w,
                    decoration: BoxDecoration(
                      color: AttendanceTokens.primarySoft,
                      borderRadius: BorderRadius.circular(28.r),
                    ),
                    child: Icon(
                      icon,
                      size: 44.sp,
                      color: AttendanceTokens.primary,
                    ),
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32.w,
                      height: 32.w,
                      decoration: BoxDecoration(
                        color: AttendanceTokens.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF17142B)
                                .withValues(alpha: 0.12),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        Icons.search_rounded,
                        size: 16.sp,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AttendanceTokens.textStyle(
                size: 17,
                weight: FontWeight.w700,
                color: AttendanceTokens.textPrimary,
              ),
            ),
            if (helper != null && helper.isNotEmpty) ...[
              SizedBox(height: 6.h),
              Text(
                helper,
                textAlign: TextAlign.center,
                style: AttendanceTokens.textStyle(
                  size: 13,
                  weight: FontWeight.w400,
                  color: AttendanceTokens.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
            if (showGoToCurrentMonth && !isCurrentMonth) ...[
              SizedBox(height: 14.h),
              TextButton(
                onPressed: () {
                  final deltaMonths =
                      (now.year - _selectedMonth.year) * 12 +
                          (now.month - _selectedMonth.month);
                  _shiftMonth(deltaMonths);
                },
                child: Text(
                  context.l10n.att_goToMonth(currentMonthLabel),
                  style: AttendanceTokens.textStyle(
                    size: 14,
                    weight: FontWeight.w600,
                    color: AttendanceTokens.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _daySectionLabel(BuildContext context, AttendancePoll p) {
    final dt = DateTime.tryParse(p.eventDate ?? '') ?? p.createdAt?.toLocal();
    if (dt == null) return (p.eventDate ?? context.l10n.att_other).toUpperCase();
    return DateFormat('EEE, dd MMM').format(dt).toUpperCase();
  }

  String _pollTimeRange(BuildContext context, AttendancePoll p) {
    final start = p.formattedEventTime;
    final end = p.deadlineAt != null
        ? DateFormat('hh:mm a').format(p.deadlineAt!.toLocal())
        : null;
    if (start != null && end != null && start != end) {
      return '$start – $end';
    }
    if (start != null) return start;
    if (end != null) return context.l10n.att_untilTime(end);
    return p.longDate;
  }

  Widget _buildDailyTab() {
    if (_loadingPolls) {
      final dummyPoll = AttendancePoll(
        id: 0,
        title: 'Daily Attendance',
        eventDate: '2026-12-04',
        eventTime: '09:00',
        status: 'open',
        totalVotes: 8,
        options: const [
          AttendanceOption(id: '1', label: 'Present'),
          AttendanceOption(id: '2', label: 'Absent'),
        ],
        countsByOption: const {'1': 6, '2': 2},
      );
      return Skeletonizer(
        enabled: true,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(AttendanceTokens.screenPadding),
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                'FRI, 04 DEC',
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
            ),
            for (int i = 0; i < 4; i++) ...[
              _buildDailyPollCard(dummyPoll),
              if (i < 3) SizedBox(height: 12.h),
            ],
          ],
        ),
      );
    }
    if (_polls.isEmpty) {
      return _buildEmptyState(
        Icons.calendar_today_outlined,
        context.l10n.att_noAttendanceInMonth(
            DateFormat('MMMM yyyy').format(_selectedMonth)),
        helper: context.l10n.att_pollsGroupedByDayHelper,
      );
    }

    // Group polls by day label while preserving existing order.
    final grouped = <String, List<AttendancePoll>>{};
    for (final p in _polls) {
      final key = _daySectionLabel(context, p);
      grouped.putIfAbsent(key, () => []).add(p);
    }
    final entries = grouped.entries.toList();

    return RefreshIndicator(
      color: AttendanceTokens.primary,
      onRefresh: _loadPolls,
      child: ListView(
        padding: EdgeInsets.all(AttendanceTokens.screenPadding),
        children: [
          for (int g = 0; g < entries.length; g++) ...[
            if (g > 0) SizedBox(height: 16.h),
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                entries[g].key,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textSecondary,
                ).copyWith(letterSpacing: 0.5),
              ),
            ),
            for (int i = 0; i < entries[g].value.length; i++) ...[
              _buildDailyPollCard(entries[g].value[i]),
              if (i < entries[g].value.length - 1) SizedBox(height: 12.h),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildDailyPollCard(AttendancePoll p) {
    final isLive = p.isOpen;
    final timeText = _pollTimeRange(context, p);

    int presentCount = 0;
    int absentCount = 0;
    for (final o in p.options) {
      final lower = o.label.toLowerCase().trim();
      final c = p.countFor(o.id);
      if (lower == 'present') {
        presentCount += c;
      } else if (lower == 'absent') {
        absentCount += c;
      }
    }
    final total = p.totalVotes > 0 ? p.totalVotes : (presentCount + absentCount);
    final presentFlex = total > 0 ? ((presentCount / total) * 1000).round() : 0;
    final absentFlex = total > 0 ? ((absentCount / total) * 1000).round() : 0;
    final restFlex = (1000 - presentFlex - absentFlex).clamp(0, 1000);

    return Material(
      color: AttendanceTokens.surface,
      borderRadius: BorderRadius.circular(16.r),
      child: InkWell(
        onTap: () => ViewAttendanceSheet.show(
          context,
          p.id,
          groupName: widget.groupName,
          isAdmin: widget.isAdmin,
        ),
        borderRadius: BorderRadius.circular(16.r),
        child: Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: AttendanceTokens.border, width: 1),
          ),
          child: Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: isLive
                      ? AttendanceTokens.primarySoft
                      : AttendanceTokens.segmentedTrack,
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusInput),
                ),
                child: Icon(
                  Icons.event_available_outlined,
                  color: isLive
                      ? AttendanceTokens.primary
                      : AttendanceTokens.textSecondary,
                  size: 21.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            p.title.isNotEmpty
                                ? p.title
                                : context.l10n.attendance_title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AttendanceTokens.textStyle(
                              size: 14,
                              weight: FontWeight.w700,
                              color: AttendanceTokens.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        isLive ? StatusChip.live() : StatusChip.closed(),
                      ],
                    ),
                    if (timeText.isNotEmpty) ...[
                      SizedBox(height: 3.h),
                      Text(
                        timeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AttendanceTokens.textStyle(
                          size: 12,
                          weight: FontWeight.w400,
                          color: AttendanceTokens.textSecondary,
                        ),
                      ),
                    ],
                    SizedBox(height: 8.h),
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusPill),
                            child: SizedBox(
                              height: 6.h,
                              child: Row(
                                children: [
                                  if (presentFlex > 0)
                                    Expanded(
                                      flex: presentFlex,
                                      child: Container(
                                          color: AttendanceTokens.success),
                                    ),
                                  if (absentFlex > 0)
                                    Expanded(
                                      flex: absentFlex,
                                      child: Container(
                                          color: AttendanceTokens.danger),
                                    ),
                                  if (restFlex > 0)
                                    Expanded(
                                      flex: restFlex,
                                      child: Container(
                                          color: AttendanceTokens.divider),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Text(
                          context.l10n.att_markedCount(p.totalVotes),
                          style: AttendanceTokens.textStyle(
                            size: 11,
                            weight: FontWeight.w600,
                            color: AttendanceTokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 6.w),
              Icon(
                Icons.chevron_right_rounded,
                color: AttendanceTokens.textSecondary,
                size: 20.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatScheduleDate(String raw) {
    final dt = DateTime.tryParse(raw);
    return dt != null ? DateFormat('dd MMM yyyy').format(dt) : raw;
  }

  String _scheduleDurationLabel(BuildContext context, AttendanceScheduleModel s) {
    final start = DateTime.tryParse(s.startDate);
    final end = DateTime.tryParse(s.endDate);
    if (start == null || end == null) return '';
    final days = end.difference(start).inDays + 1;
    if (days >= 28) return context.l10n.att_oneMonth;
    return context.l10n.att_daysCount(days);
  }

  Widget _buildSchedulesTab() {
    if (_loadingSchedules) {
      const dummySchedule = AttendanceScheduleModel(
        id: 0,
        groupId: 0,
        title: 'Daily Attendance Schedule',
        startDate: '2026-12-04',
        endDate: '2027-01-02',
        startTime: '09:00',
        endTime: '18:00',
        status: 'active',
      );
      return Skeletonizer(
        enabled: true,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(AttendanceTokens.screenPadding),
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                context.l10n.att_runningHeader,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
            ),
            _buildRunningScheduleCard(dummySchedule),
            SizedBox(height: AttendanceTokens.cardGap),
            _buildEndedScheduleRow(dummySchedule),
          ],
        ),
      );
    }
    if (_schedules.isEmpty) {
      return _buildEmptyState(
        Icons.schedule_outlined,
        context.l10n.att_noSchedulesYet,
        helper: context.l10n.att_schedulesEmptyHelper,
        showGoToCurrentMonth: false,
      );
    }

    final running = _schedules
        .where((s) => s.status == 'active' || s.status == 'paused')
        .toList();
    final ended = _schedules
        .where((s) => s.status != 'active' && s.status != 'paused')
        .toList();

    return RefreshIndicator(
      color: AttendanceTokens.primary,
      onRefresh: _loadSchedules,
      child: ListView(
        padding: EdgeInsets.all(AttendanceTokens.screenPadding),
        children: [
          if (running.isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                context.l10n.att_runningHeader,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textSecondary,
                ).copyWith(letterSpacing: 0.5),
              ),
            ),
            for (int i = 0; i < running.length; i++) ...[
              _buildRunningScheduleCard(running[i]),
              if (i < running.length - 1)
                SizedBox(height: AttendanceTokens.cardGap),
            ],
          ],
          if (ended.isNotEmpty) ...[
            if (running.isNotEmpty) SizedBox(height: 18.h),
            Padding(
              padding: EdgeInsets.only(bottom: 10.h),
              child: Text(
                context.l10n.att_endedHeader,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.textSecondary,
                ).copyWith(letterSpacing: 0.5),
              ),
            ),
            for (int i = 0; i < ended.length; i++) ...[
              _buildEndedScheduleRow(ended[i]),
              if (i < ended.length - 1) SizedBox(height: 10.h),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRunningScheduleCard(AttendanceScheduleModel s) {
    final isActive = s.status == 'active';
    final duration = _scheduleDurationLabel(context, s);
    final startFormatted = formatAttendanceTime(s.startTime) ?? s.startTime;
    final endFormatted = formatAttendanceTime(s.endTime) ?? s.endTime;
    final subtitleParts = [
      '$startFormatted – $endFormatted',
      if (duration.isNotEmpty) duration,
    ];

    final startDt = DateTime.tryParse(s.startDate);
    final endDt = DateTime.tryParse(s.endDate);
    final int totalDays = (startDt != null && endDt != null)
        ? (endDt.difference(startDt).inDays + 1).clamp(1, 3650)
        : 1;
    final today = DateUtils.dateOnly(DateTime.now());
    final int currentDay = startDt != null
        ? (today.difference(startDt).inDays + 1).clamp(1, totalDays)
        : 1;
    final double progress = (currentDay / totalDays).clamp(0.0, 1.0);

    final StatusChip chip = isActive
        ? StatusChip.live(label: context.l10n.att_active)
        : StatusChip(
            label: context.l10n.att_paused,
            tone: StatusChipTone.custom,
            foregroundColor: const Color(0xFF8A5200),
            backgroundColor: const Color(0xFFFFF1DC),
            showDot: true,
          );

    return Container(
      padding: EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusSheetCard),
        border: Border.all(color: AttendanceTokens.border, width: 1),
        boxShadow: AttendanceTokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44.w,
                height: 44.w,
                decoration: BoxDecoration(
                  color: AttendanceTokens.primarySoft,
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusInput),
                ),
                child: Icon(
                  Icons.schedule_outlined,
                  color: AttendanceTokens.primary,
                  size: 22.sp,
                ),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AttendanceTokens.textStyle(
                        size: 15,
                        weight: FontWeight.w700,
                        color: AttendanceTokens.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitleParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AttendanceTokens.textStyle(
                        size: 12,
                        weight: FontWeight.w400,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              chip,
            ],
          ),
          SizedBox(height: 14.h),
          Row(
            children: [
              Expanded(
                child: _scheduleInfoTile(
                    context.l10n.att_startsOn, _formatScheduleDate(s.startDate)),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: _scheduleInfoTile(
                    context.l10n.att_endsOn, _formatScheduleDate(s.endDate)),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(AttendanceTokens.radiusPill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6.h,
              backgroundColor: AttendanceTokens.divider,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AttendanceTokens.primary),
            ),
          ),
          SizedBox(height: 8.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                context.l10n.att_dayOfTotal(currentDay, totalDays),
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
              Text(
                context.l10n.att_autoPostsMinEarly(s.notifyBeforeMinutes),
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w500,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
            ],
          ),
          if (widget.isAdmin) ...[
            SizedBox(height: 14.h),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: AttendanceTokens.minTouchTarget,
                    child: OutlinedButton(
                      onPressed: () => _changeScheduleStatus(
                          s, isActive ? 'paused' : 'active'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AttendanceTokens.textPrimary,
                        side: const BorderSide(
                            color: AttendanceTokens.border, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusInput),
                        ),
                      ),
                      child: Text(
                        isActive
                            ? context.l10n.att_pause
                            : context.l10n.att_resume,
                        style: AttendanceTokens.textStyle(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: AttendanceTokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: SizedBox(
                    height: AttendanceTokens.minTouchTarget,
                    child: TextButton(
                      onPressed: () => _changeScheduleStatus(s, 'cancelled'),
                      style: TextButton.styleFrom(
                        backgroundColor: AttendanceTokens.dangerSoft,
                        foregroundColor: AttendanceTokens.dangerText,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusInput),
                        ),
                      ),
                      child: Text(
                        context.l10n.att_cancelSchedule,
                        style: AttendanceTokens.textStyle(
                          size: 13.5,
                          weight: FontWeight.w600,
                          color: AttendanceTokens.dangerText,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _scheduleInfoTile(String label, String value) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: AttendanceTokens.inputFill,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
        border: Border.all(color: AttendanceTokens.border, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AttendanceTokens.textStyle(
              size: 11,
              weight: FontWeight.w600,
              color: AttendanceTokens.textSecondary,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 14,
              weight: FontWeight.w700,
              color: AttendanceTokens.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEndedScheduleRow(AttendanceScheduleModel s) {
    final duration = _scheduleDurationLabel(context, s);
    final endedLabel = _formatScheduleDate(s.endDate);
    final sub = [
      if (duration.isNotEmpty) duration,
      context.l10n.att_endedOn(endedLabel),
    ].join(' · ');

    return Opacity(
      opacity: 0.85,
      child: Container(
        padding: EdgeInsets.all(12.w),
        decoration: BoxDecoration(
          color: AttendanceTokens.surface,
          borderRadius: BorderRadius.circular(16.r),
          border: Border.all(color: AttendanceTokens.border, width: 1),
        ),
        child: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: AttendanceTokens.segmentedTrack,
                borderRadius:
                    BorderRadius.circular(AttendanceTokens.radiusInput),
              ),
              child: Icon(
                Icons.schedule_outlined,
                color: AttendanceTokens.textSecondary,
                size: 20.sp,
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AttendanceTokens.textStyle(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AttendanceTokens.textPrimary,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AttendanceTokens.textStyle(
                      size: 12,
                      weight: FontWeight.w400,
                      color: AttendanceTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 8.w),
            StatusChip.closed(
              label: s.status == 'cancelled'
                  ? context.l10n.att_cancelled
                  : context.l10n.att_ended,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportTab() {
    if (_loadingReport) {
      return Skeletonizer(
        enabled: true,
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.all(AttendanceTokens.screenPadding),
          children: [
            Row(
              children: [
                Expanded(
                  child: StatCard(
                      label: context.l10n.att_attendanceDays, value: '12'),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: StatCard(
                      label: context.l10n.att_avgPresent, value: '85%'),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: StatCard(
                      label: context.l10n.att_activeSchedules, value: '1'),
                ),
              ],
            ),
            SizedBox(height: AttendanceTokens.cardGap),
            Container(
              padding: EdgeInsets.all(AttendanceTokens.cardPadding),
              decoration: BoxDecoration(
                color: AttendanceTokens.surface,
                borderRadius:
                    BorderRadius.circular(AttendanceTokens.radiusSheetCard),
                border: Border.all(color: AttendanceTokens.border, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        context.l10n.attendance_members,
                        style: AttendanceTokens.textStyle(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AttendanceTokens.textSecondary,
                        ),
                      ),
                      Text(
                        context.l10n.att_presentDays,
                        style: AttendanceTokens.textStyle(
                          size: 13,
                          weight: FontWeight.w600,
                          color: AttendanceTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 6.h),
                  for (int i = 0; i < 4; i++) ...[
                    const MemberProgressRow(
                      name: 'Team Member Name',
                      subtitle: 'Fixed: 10 · Field: 2',
                      markedCount: 10,
                      totalDays: 12,
                    ),
                    if (i < 3)
                      const Divider(height: 1, color: AttendanceTokens.divider),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }
    final members =
        ((_report?['members'] as List?) ?? const []).whereType<Map>().toList();
    final int totalDays = (_report?['totalDays'] is num)
        ? (_report!['totalDays'] as num).toInt()
        : int.tryParse('${_report?['totalDays'] ?? 0}') ?? 0;

    if (members.isEmpty) {
      return _buildEmptyState(
        Icons.analytics_outlined,
        context.l10n.att_noReportInMonth(
            DateFormat('MMMM yyyy').format(_selectedMonth)),
        helper: context.l10n.att_monthlyReportEmptyHelper,
      );
    }

    int sumMarked = 0;
    for (final m in members) {
      final v = m['totalMarked'];
      sumMarked += (v is num) ? v.toInt() : int.tryParse('$v') ?? 0;
    }
    final int avgPresentPct = (totalDays > 0 && members.isNotEmpty)
        ? ((sumMarked / (members.length * totalDays)) * 100).round().clamp(0, 100)
        : 0;
    final int activeSchedulesCount =
        _schedules.where((s) => s.status == 'active').length;

    return RefreshIndicator(
      color: AttendanceTokens.primary,
      onRefresh: _loadReport,
      child: ListView(
        padding: EdgeInsets.all(AttendanceTokens.screenPadding),
        children: [
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: context.l10n.att_attendanceDays,
                  value: '$totalDays',
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: StatCard(
                  label: context.l10n.att_avgPresent,
                  value: '$avgPresentPct%',
                  valueColor: AttendanceTokens.success,
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: StatCard(
                  label: context.l10n.att_activeSchedules,
                  value: '$activeSchedulesCount',
                ),
              ),
            ],
          ),
          SizedBox(height: AttendanceTokens.cardGap),
          Container(
            padding: EdgeInsets.all(AttendanceTokens.cardPadding),
            decoration: BoxDecoration(
              color: AttendanceTokens.surface,
              borderRadius:
                  BorderRadius.circular(AttendanceTokens.radiusSheetCard),
              border: Border.all(color: AttendanceTokens.border, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n.attendance_members,
                      style: AttendanceTokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                    Text(
                      context.l10n.att_presentDays,
                      style: AttendanceTokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                for (int i = 0; i < members.length; i++) ...[
                  Builder(
                    builder: (_) {
                      final m = members[i];
                      final marked = (m['totalMarked'] is num)
                          ? (m['totalMarked'] as num).toInt()
                          : int.tryParse('${m['totalMarked'] ?? 0}') ?? 0;
                      final fixed = m['fixedLocationCount'] ?? 0;
                      final field = m['fieldLocationCount'] ?? 0;
                      return MemberProgressRow(
                        name: '${m['name'] ?? context.l10n.att_member}',
                        subtitle: context.l10n
                            .att_fixedFieldCounts('$fixed', '$field'),
                        markedCount: marked,
                        totalDays: totalDays,
                      );
                    },
                  ),
                  if (i < members.length - 1)
                    const Divider(height: 1, color: AttendanceTokens.divider),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
