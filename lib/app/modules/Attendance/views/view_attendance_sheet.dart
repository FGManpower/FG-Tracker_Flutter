import 'package:fgtracker/app/Data/Services/contact_name_resolver.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'dart:async';
import 'package:fgtracker/l10n/l10n.dart';
import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../Data/Services/Socket/Socket_Message_Services.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';
import '../controller/attendance_controller.dart';
import '../models/attendance_poll_model.dart';
import '../widgets/components/segmented_pill.dart';
import '../widgets/components/status_chip.dart';
import '../widgets/attendance_feedback_dialog.dart';

/// Voter filter: all responded, one option, or members who haven't voted.
class _VoterFilter {
  final String? optionId;
  final bool notVoted;
  const _VoterFilter({this.optionId, this.notVoted = false});

  @override
  bool operator ==(Object other) =>
      other is _VoterFilter &&
      other.optionId == optionId &&
      other.notVoted == notVoted;

  @override
  int get hashCode => Object.hash(optionId, notVoted);
}

class ViewAttendanceSheet extends StatefulWidget {
  final int pollId;
  final String groupName;
  final int memberCount;
  final bool isAdmin;

  /// userId → profile image path from the group's member list.
  final Map<String, String> memberImages;

  const ViewAttendanceSheet({
    super.key,
    required this.pollId,
    this.groupName = "",
    this.memberCount = 0,
    this.isAdmin = true,
    this.memberImages = const {},
  });

  static Future<void> show(
    BuildContext context,
    int pollId, {
    String groupName = "",
    int memberCount = 0,
    bool isAdmin = true,
    Map<String, String> memberImages = const {},
  }) {
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewAttendanceSheet(
          pollId: pollId,
          groupName: groupName,
          memberCount: memberCount,
          isAdmin: isAdmin,
          memberImages: memberImages,
        ),
      ),
    );
  }

  @override
  State<ViewAttendanceSheet> createState() => _ViewAttendanceSheetState();
}

class _ViewAttendanceSheetState extends State<ViewAttendanceSheet> {
  static const _accent = AttendanceTokens.primary;
  static const _textDark = AttendanceTokens.textPrimary;
  static const _textMuted = AttendanceTokens.textSecondary;
  static const _pageSize = 50;

  final AttendanceController _controller = AttendanceController.instance;
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;
  Timer? _liveDebounce;

  _VoterFilter _filter = const _VoterFilter();
  final List<AttendanceVoter> _voters = [];
  int _page = 1;
  bool _hasNext = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;
  int _notVotedCount = 0;
  bool _isExporting = false;

  Worker? _pollWorker;
  String? _countsSignature;

  @override
  void initState() {
    super.initState();
    _controller.watch(widget.pollId);
    _controller.ensureLoaded(widget.pollId, force: true);
    _loadVoters();
    SocketMessageService.instance.subscribeAttendance(
      widget.pollId,
      _onVoteChanged,
    );
    // Also follow the shared poll store: group-room `attendance:updated`
    // events change the counts there even if `attendance:vote_changed`
    // (admin detail room) doesn't arrive, and the list must follow.
    _countsSignature = _signatureOf(_controller.polls[widget.pollId]);
    _pollWorker = ever<Map<int, AttendancePoll>>(_controller.polls, (map) {
      final signature = _signatureOf(map[widget.pollId]);
      if (signature == _countsSignature) return;
      _countsSignature = signature;
      _scheduleLiveRefresh();
    });
  }

  @override
  void dispose() {
    _pollWorker?.dispose();
    _controller.unwatch(widget.pollId);
    SocketMessageService.instance.unsubscribeAttendance(widget.pollId);
    _searchDebounce?.cancel();
    _liveDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  String? _signatureOf(AttendancePoll? poll) => poll == null
      ? null
      : "${poll.totalVotes}|${poll.countsByOption}|${poll.status}";

  void _onVoteChanged(dynamic data) {
    if (data is! Map) return;
    final map = Map<String, dynamic>.from(data);
    // Accept {poll, version} or a flat payload carrying pollId/counts.
    _controller.handleSocketEvent(
      "attendance:updated",
      map["poll"] is Map
          ? {"poll": map["poll"], "version": map["version"]}
          // A flat vote event's own `id` may be the vote's, not the poll's.
          : {...map, "id": map["pollId"] ?? widget.pollId},
    );
    _scheduleLiveRefresh();
  }

  /// Coalesces bursts of votes into one silent list refresh.
  void _scheduleLiveRefresh() {
    _liveDebounce?.cancel();
    _liveDebounce = Timer(const Duration(milliseconds: 600), () {
      if (mounted) _loadVoters(silent: true);
    });
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), _loadVoters);
  }

  Future<void> _loadVoters({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      var page = await _controller.fetchVoters(
        pollId: widget.pollId,
        optionId: _filter.optionId,
        notVoted: _filter.notVoted,
        page: 1,
        limit: _pageSize,
        search: _searchController.text,
      );

      // If the unfiltered "Responded" list is empty while the poll has votes,
      // load each option's list and merge them.
      final poll = _controller.polls[widget.pollId];
      if (_filter == const _VoterFilter() &&
          page.voters.isEmpty &&
          (poll?.totalVotes ?? 0) > 0) {
        final perOption = await Future.wait([
          for (final o in poll!.options)
            _controller.fetchVoters(
              pollId: widget.pollId,
              optionId: o.id,
              limit: _pageSize,
              search: _searchController.text,
            ),
        ]);
        final merged = perOption.expand((p) => p.voters).toList()
          ..sort((a, b) =>
              (b.votedAt ?? DateTime(0)).compareTo(a.votedAt ?? DateTime(0)));
        page = AttendanceVotersPage(
          voters: merged,
          total: merged.length,
          countsByOption: page.countsByOption,
          notVoted: page.notVoted,
          hasNext: perOption.any((p) => p.hasNext),
        );
      }

      if (!mounted) return;
      setState(() {
        _voters
          ..clear()
          ..addAll(page.voters);
        _page = 1;
        _hasNext = page.hasNext;
        _notVotedCount = page.notVoted;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasNext) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await _controller.fetchVoters(
        pollId: widget.pollId,
        optionId: _filter.optionId,
        notVoted: _filter.notVoted,
        page: _page + 1,
        limit: _pageSize,
        search: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _voters.addAll(page.voters);
        _page += 1;
        _hasNext = page.hasNext;
      });
    } catch (e) {
      _showError(appL10n.attendance_loadMoreFailed, e.toString());
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _refresh() async {
    await Future.wait([
      _controller.ensureLoaded(widget.pollId, force: true),
      _loadVoters(silent: true),
    ]);
  }

  void _setFilter(_VoterFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    _loadVoters();
  }

  void _showError(String title, String message) {
    AttendanceFeedbackDialog.showError(
      context: mounted ? context : null,
      title: title,
      message: message,
    );
  }

  Future<void> _closePoll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(appL10n.attendance_closeConfirmTitle),
        content: Text(appL10n.attendance_closeConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appL10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(appL10n.common_close),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _controller.closePoll(widget.pollId);
    } catch (e) {
      _showError(appL10n.attendance_closeFailedShort, e.toString());
    }
  }

  Widget _buildDeletedScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FF),
      appBar: SafeAppBar(
        title: appL10n.attendance_viewTitle,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.block_rounded, size: 40.sp, color: _textMuted),
              SizedBox(height: 12.h),
              Text(
                appL10n.attendance_deletedText,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              SizedBox(height: 16.h),
              OutlinedButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(appL10n.common_back),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Downloads the CSV, then lets the admin save it to the device, open it,
  /// or share it. Saving uses the system "Save as" screen (Android Storage
  /// Access Framework / iOS Files), which needs no storage permission on any
  /// Android version.
  Future<void> _exportReport(AttendancePoll? poll) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    File? file;
    String fileName = "";
    try {
      final csv = (await _controller.exportCsv(widget.pollId)).trim();
      if (csv.isEmpty) throw appL10n.attendance_reportEmpty;
      // An error page/JSON instead of CSV means the server failed.
      if (csv.startsWith("{") || csv.startsWith("<")) {
        throw appL10n.attendance_reportInvalid;
      }

      final date =
          poll?.eventDate ?? DateFormat("yyyy-MM-dd").format(DateTime.now());
      final group = widget.groupName
          .replaceAll(RegExp(r'[^A-Za-z0-9]+'), "_")
          .replaceAll(RegExp(r'^_+|_+$'), "");
      fileName =
          "Attendance_${group.isNotEmpty ? "${group}_" : ""}${date}_${widget.pollId}.csv";

      final dir = await getTemporaryDirectory();
      file = File("${dir.path}/$fileName");
      // UTF-8 BOM so Excel shows names and symbols (•, ₹, Hindi) correctly.
      await file.writeAsBytes(
        [0xEF, 0xBB, 0xBF, ...utf8.encode(csv)],
        flush: true,
      );
    } catch (e) {
      _showError(appL10n.attendance_reportFailed, e.toString());
      return;
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }

    if (!mounted) return;
    await _showReportActions(file, fileName, poll);
  }

  Future<void> _showReportActions(
    File file,
    String fileName,
    AttendancePoll? poll,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 8.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 4.h),
                child: Text(
                  appL10n.attendance_reportReady(fileName),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: _textMuted,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.download_rounded, color: _accent),
                title: Text(appL10n.attendance_saveToDevice),
                subtitle: Text(Platform.isIOS
                    ? appL10n.attendance_saveInFiles
                    : appL10n.attendance_chooseFolder),
                onTap: () => Navigator.pop(ctx, "save"),
              ),
              ListTile(
                leading: const Icon(Icons.open_in_new_rounded, color: _accent),
                title: Text(appL10n.common_open),
                subtitle: Text(appL10n.attendance_openSubtitle),
                onTap: () => Navigator.pop(ctx, "open"),
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded, color: _accent),
                title: Text(appL10n.common_share),
                subtitle: Text(appL10n.attendance_shareSubtitle),
                onTap: () => Navigator.pop(ctx, "share"),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;

    try {
      switch (action) {
        case "save":
          final savedPath = await FilePicker.saveFile(
            dialogTitle: appL10n.attendance_saveReportDialog,
            fileName: fileName,
            type: FileType.custom,
            allowedExtensions: const ["csv"],
            bytes: await file.readAsBytes(),
          );
          if (savedPath != null && mounted) {
            AttendanceFeedbackDialog.showSuccess(
              context: context,
              title: appL10n.attendance_reportSaved,
              message: fileName,
            );
          }
          break;
        case "open":
          final result = await OpenFile.open(file.path, type: "text/csv");
          if (result.type != ResultType.done) {
            throw result.type == ResultType.noAppToOpen
                ? appL10n.attendance_noCsvApp
                : result.message;
          }
          break;
        case "share":
          final size = MediaQuery.of(context).size;
          await SharePlus.instance.share(
            ShareParams(
              files: [XFile(file.path, mimeType: "text/csv", name: fileName)],
              subject: poll != null
                  ? appL10n.attendance_reportSubjectWithTitle(poll.title)
                  : appL10n.attendance_reportSubject,
              // Required on iPad, where the share sheet is a popover.
              sharePositionOrigin:
                  Rect.fromLTWH(0, size.height / 2, size.width, 1),
            ),
          );
          break;
      }
    } catch (e) {
      _showError(appL10n.attendance_reportFailed, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      if (_controller.deletedPolls.contains(widget.pollId)) {
        return _buildDeletedScreen();
      }
      final poll = _controller.polls[widget.pollId];

      return Scaffold(
        backgroundColor: AttendanceTokens.background,
        appBar: _buildAppBar(poll),
        body: Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                color: AttendanceTokens.primary,
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.all(AttendanceTokens.screenPadding),
                  children: [
                    if (poll != null) ...[
                      _buildSummaryCard(poll),
                      SizedBox(height: AttendanceTokens.cardGap),
                    ] else ...[
                      Skeletonizer(
                        enabled: true,
                        child: _buildSummaryCard(
                          AttendancePoll(
                            id: 0,
                            title: 'Daily Attendance',
                            description: 'Will you be available today?',
                            totalVotes: 8,
                            options: const [
                              AttendanceOption(id: '1', label: 'Present'),
                              AttendanceOption(id: '2', label: 'Absent'),
                            ],
                            countsByOption: const {'1': 6, '2': 2},
                          ),
                        ),
                      ),
                      SizedBox(height: AttendanceTokens.cardGap),
                    ],
                    _buildMembersCard(poll),
                    SizedBox(height: 16.h),
                  ],
                ),
              ),
            ),
            if (widget.isAdmin) _buildDownloadButton(poll),
          ],
        ),
      );
    });
  }

  String _pollTimeSubtitle(AttendancePoll? poll) {
    final parts = <String>[
      if (widget.groupName.isNotEmpty) widget.groupName,
    ];
    if (poll != null) {
      final start = poll.formattedEventTime;
      final end = poll.deadlineAt != null
          ? DateFormat('hh:mm a').format(poll.deadlineAt!.toLocal())
          : null;
      if (start != null && end != null && start != end) {
        parts.add('$start – $end');
      } else if (start != null) {
        parts.add(start);
      }
    }
    return parts.join(' · ');
  }

  PreferredSizeWidget _buildAppBar(AttendancePoll? poll) {
    final subtitle = _pollTimeSubtitle(poll);
    return AppBar(
      backgroundColor: AttendanceTokens.surface,
      elevation: 0,
      surfaceTintColor: AppBarStyle.surfaceTintColor,
      scrolledUnderElevation: AppBarStyle.scrolledUnderElevation,
      leadingWidth: AppBarStyle.leadingWidth,
      leading: AppBarStyle.leading(onTap: () => Navigator.pop(context)),
      titleSpacing: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: AttendanceTokens.divider),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (poll != null && poll.title.isNotEmpty)
                ? poll.title
                : appL10n.attendance_title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 16,
              weight: FontWeight.w700,
              color: _textDark,
            ),
          ),
          if (subtitle.isNotEmpty) ...[
            SizedBox(height: 2.h),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AttendanceTokens.textStyle(
                size: 12,
                weight: FontWeight.w400,
                color: _textMuted,
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (poll != null)
          Padding(
            padding: EdgeInsets.only(
                right: (widget.isAdmin && poll.isOpen) ? 0 : 12.w),
            child: Center(
              child: poll.isOpen ? StatusChip.live() : StatusChip.closed(),
            ),
          ),
        if (widget.isAdmin && poll != null && poll.isOpen)
          Semantics(
            button: true,
            label: 'Poll options',
            child: PopupMenuButton<String>(
              tooltip: 'Poll options',
              icon: Icon(Icons.more_vert_rounded, color: _accent, size: 20.sp),
              onSelected: (value) {
                if (value == "close") _closePoll();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                    value: "close",
                    child: Text(appL10n.attendance_closeAction)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryCard(AttendancePoll poll) {
    final totalTarget = widget.memberCount > 0
        ? widget.memberCount
        : (poll.totalVotes + _notVotedCount);
    final ratio =
        totalTarget > 0 ? (poll.totalVotes / totalTarget).clamp(0.0, 1.0) : 0.0;
    final respondedText = widget.memberCount > 0
        ? '${poll.totalVotes} of ${widget.memberCount} responded'
        : appL10n.attendance_respondedCount(poll.totalVotes);
    final closesText = poll.deadlineAt != null
        ? 'Closes ${DateFormat('hh:mm a').format(poll.deadlineAt!.toLocal())}'
        : '';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusSheetCard),
        border: Border.all(color: AttendanceTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (poll.description != null && poll.description!.isNotEmpty) ...[
            Text(
              poll.description!,
              style: AttendanceTokens.textStyle(
                size: 15,
                weight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            SizedBox(height: 14.h),
          ],
          Row(
            children: [
              for (int i = 0; i < poll.options.length; i++) ...[
                if (i > 0) SizedBox(width: 8.w),
                Expanded(child: _buildCountTile(poll, poll.options[i])),
              ],
              SizedBox(width: 8.w),
              Expanded(
                child: _buildRawCountTile(
                  label: 'Pending',
                  count: _notVotedCount,
                  bg: AttendanceTokens.segmentedTrack,
                  fg: AttendanceTokens.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 14.h),
          ClipRRect(
            borderRadius: BorderRadius.circular(AttendanceTokens.radiusPill),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8.h,
              backgroundColor: AttendanceTokens.divider,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AttendanceTokens.success),
            ),
          ),
          SizedBox(height: 10.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                respondedText,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w500,
                  color: _textMuted,
                ),
              ),
              if (closesText.isNotEmpty)
                Text(
                  closesText,
                  style: AttendanceTokens.textStyle(
                    size: 12,
                    weight: FontWeight.w500,
                    color: _textMuted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCountTile(AttendancePoll poll, AttendanceOption option) {
    final lower = option.label.toLowerCase().trim();
    final Color bg;
    final Color fg;
    if (lower == 'present') {
      bg = AttendanceTokens.successSoft;
      fg = AttendanceTokens.successText;
    } else if (lower == 'absent') {
      bg = AttendanceTokens.dangerSoft;
      fg = AttendanceTokens.dangerText;
    } else {
      bg = AttendanceTokens.primarySoft;
      fg = AttendanceTokens.primaryTextOnSoft;
    }
    return _buildRawCountTile(
      label: option.label,
      count: poll.countFor(option.id),
      bg: bg,
      fg: fg,
    );
  }

  Widget _buildRawCountTile({
    required String label,
    required int count,
    required Color bg,
    required Color fg,
  }) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 11,
              weight: FontWeight.w600,
              color: fg,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            '$count',
            style: AttendanceTokens.textStyle(
              size: 26,
              weight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembersCard(AttendancePoll? poll) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusSheetCard),
        border: Border.all(color: AttendanceTokens.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  appL10n.attendance_members,
                  style: AttendanceTokens.textStyle(
                    size: 14,
                    weight: FontWeight.w700,
                    color: _textDark,
                  ),
                ),
              ),
              _buildSearchBar(),
            ],
          ),
          if (poll != null) ...[
            SizedBox(height: 12.h),
            _buildFilterChips(poll),
          ],
          SizedBox(height: 12.h),
          ..._buildVoterList(poll),
        ],
      ),
    );
  }

  Widget _buildFilterChips(AttendancePoll poll) {
    final filters = <({String label, _VoterFilter filter})>[
      (
        label: 'Responded ${poll.totalVotes}',
        filter: const _VoterFilter(),
      ),
      for (final o in poll.options)
        (
          label: '${o.label} ${poll.countFor(o.id)}',
          filter: _VoterFilter(optionId: o.id),
        ),
      (
        label: 'Pending $_notVotedCount',
        filter: const _VoterFilter(notVoted: true),
      ),
    ];
    final selectedIndex = filters.indexWhere((f) => f.filter == _filter);

    return SegmentedPill(
      labels: filters.map((f) => f.label).toList(),
      selectedIndex: selectedIndex >= 0 ? selectedIndex : 0,
      height: 36,
      onSelected: (index) => _setFilter(filters[index].filter),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      width: 155.w,
      height: 36.h,
      decoration: BoxDecoration(
        color: AttendanceTokens.inputFill,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
        border: Border.all(color: AttendanceTokens.border, width: 1),
      ),
      padding: EdgeInsets.symmetric(horizontal: 10.w),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 16.sp, color: _textMuted),
          SizedBox(width: 6.w),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: AttendanceTokens.textStyle(
                size: 12,
                weight: FontWeight.w500,
                color: _textDark,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                hintText: appL10n.attendance_searchMember,
                hintStyle: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w400,
                  color: _textMuted,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildVoterList(AttendancePoll? poll) {
    if (_isLoading && _voters.isEmpty) {
      const dummyVoter = AttendanceVoter(
        userId: '0',
        name: 'Team Member Name',
        optionId: '1',
        optionLabel: 'Present',
        workMode: 'fixed_location',
      );
      return [
        Skeletonizer(
          enabled: true,
          child: Column(
            children: [
              for (int i = 0; i < 4; i++) ...[
                _buildVoterCard(dummyVoter, poll),
                if (i < 3)
                  const Divider(height: 1, color: AttendanceTokens.divider),
              ],
            ],
          ),
        ),
      ];
    }
    if (_voters.isEmpty) {
      final String emptyTitle;
      final String emptyHelper;
      if (_error != null) {
        emptyTitle = 'Unable to load members';
        emptyHelper = _error!;
      } else if (_searchController.text.isNotEmpty) {
        emptyTitle = appL10n.attendance_noMembersMatch;
        emptyHelper = 'Try a different member name.';
      } else if (_filter.notVoted) {
        emptyTitle = appL10n.attendance_everyoneResponded;
        emptyHelper = 'All group members have marked their attendance.';
      } else if (_filter.optionId != null) {
        final optLabel =
            poll?.optionById(_filter.optionId)?.label ?? 'this option';
        emptyTitle = 'No one marked ${optLabel.toLowerCase()} yet';
        emptyHelper = 'Responses will appear here as members mark attendance.';
      } else {
        emptyTitle = appL10n.attendance_noResponses;
        emptyHelper = 'Responses will appear here as members mark attendance.';
      }
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 28.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52.w,
                height: 52.w,
                decoration: const BoxDecoration(
                  color: AttendanceTokens.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.groups_outlined,
                  size: 24.sp,
                  color: _accent,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                emptyTitle,
                textAlign: TextAlign.center,
                style: AttendanceTokens.textStyle(
                  size: 14,
                  weight: FontWeight.w600,
                  color: _textDark,
                ),
              ),
              SizedBox(height: 4.h),
              Text(
                emptyHelper,
                textAlign: TextAlign.center,
                style: AttendanceTokens.textStyle(
                  size: 12,
                  weight: FontWeight.w400,
                  color: _textMuted,
                ),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (int i = 0; i < _voters.length; i++) ...[
        _buildVoterCard(_voters[i], poll),
        if (i < _voters.length - 1)
          const Divider(height: 1, color: AttendanceTokens.divider),
      ],
      if (_hasNext)
        Center(
          child: _isLoadingMore
              ? const Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(color: _accent),
                )
              : TextButton(
                  onPressed: _loadMore,
                  child: Text(appL10n.attendance_loadMore),
                ),
        ),
    ];
  }

  String _locationSubtitle(AttendanceVoter voter) {
    final parts = <String>[];
    if (voter.votedAt != null) {
      final dt = voter.votedAt!.toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.isNegative || diff.inMinutes < 1) {
        parts.add(appL10n.common_justNow);
      } else if (diff.inMinutes < 60) {
        parts.add(appL10n.common_minutesAgo(diff.inMinutes));
      } else if (diff.inHours < 24) {
        parts.add(appL10n.common_hoursAgo(diff.inHours));
      } else {
        parts.add(appDayLabel(dt));
      }
    }
    final accuracy = voter.location?.accuracy;
    if (accuracy != null) {
      parts.add(accuracy < 1000
          ? appL10n.attendance_withinMeters(accuracy.round())
          : appL10n.attendance_withinKm((accuracy / 1000).toStringAsFixed(1)));
    }
    return parts.join(" • ");
  }

  Widget _buildVoterCard(AttendanceVoter voter, AttendancePoll? poll) {
    final option = poll?.optionById(voter.optionId);
    final label = voter.optionLabel ?? option?.label ?? 'Pending';
    final location = voter.location;

    final lower = label.toLowerCase().trim();
    final StatusChip statusChip;
    if (!voter.hasVoted) {
      statusChip = StatusChip.closed(label: 'Pending');
    } else if (lower == 'present') {
      statusChip = StatusChip(
        label: label,
        tone: StatusChipTone.custom,
        foregroundColor: AttendanceTokens.successText,
        backgroundColor: AttendanceTokens.successSoft,
      );
    } else if (lower == 'absent') {
      statusChip = StatusChip(
        label: label,
        tone: StatusChipTone.custom,
        foregroundColor: AttendanceTokens.dangerText,
        backgroundColor: AttendanceTokens.dangerSoft,
      );
    } else {
      statusChip = StatusChip.scheduled(label: label);
    }

    final subParts = <String>[
      if (voter.hasVoted && voter.time.isNotEmpty) 'Marked ${voter.time}',
      if (!voter.hasVoted) 'Not responded yet',
      if (voter.workMode == 'field_location')
        'Field (${voter.fieldLocations.isNotEmpty ? voter.fieldLocations.length : 1} punch-ins)'
      else if (voter.workMode == 'fixed_location')
        'Fixed (Office)',
    ];

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 10.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildAvatar(voter),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Obx(() {
                      ContactNameResolver.instance.version.value;
                      return Text(
                        ContactNameResolver.instance.resolve(
                          phone: voter.phone,
                          dbName: voter.name,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AttendanceTokens.textStyle(
                          size: 14,
                          weight: FontWeight.w600,
                          color: _textDark,
                        ),
                      );
                    }),
                    SizedBox(height: 2.h),
                    Text(
                      subParts.join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AttendanceTokens.textStyle(
                        size: 12,
                        weight: FontWeight.w400,
                        color: _textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 8.w),
              statusChip,
            ],
          ),
          if (voter.hasVoted) ...[
            SizedBox(height: 10.h),
            if (voter.workMode == 'field_location' &&
                voter.fieldLocations.isNotEmpty) ...[
              for (int idx = 0; idx < voter.fieldLocations.length; idx++) ...[
                _buildFieldPunchRow(voter, voter.fieldLocations[idx], idx + 1),
                if (idx < voter.fieldLocations.length - 1)
                  SizedBox(height: 8.h),
              ],
            ] else ...[
              _buildInfoRow(
                icon: Icons.location_on_outlined,
                title: location == null
                    ? appL10n.attendance_noLocation
                    : (location.name ??
                        "${location.lat?.toStringAsFixed(5)}, ${location.lng?.toStringAsFixed(5)}"),
                subtitle: location != null ? _locationSubtitle(voter) : null,
                onView: location?.hasCoordinates == true
                    ? () => _openMap(location!)
                    : null,
              ),
              if (voter.photoFullUrl != null) ...[
                SizedBox(height: 8.h),
                _buildInfoRow(
                  icon: Icons.photo_camera_outlined,
                  title: appL10n.attendance_photoProof,
                  onView: () => _previewPhoto(voter),
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildFieldPunchRow(
      AttendanceVoter voter, AttendanceLocation loc, int index) {
    final timeStr = loc.capturedAt != null
        ? appDateFormat("hh:mm a").format(loc.capturedAt!)
        : "";
    final title = loc.name ??
        (loc.hasCoordinates
            ? "${loc.lat?.toStringAsFixed(5)}, ${loc.lng?.toStringAsFixed(5)}"
            : appL10n.attendance_noLocation);
    final photoUrl = loc.photoFullUrl ?? voter.photoFullUrl;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_rounded, size: 15.sp, color: _accent),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  'Punch #$index${timeStr.isNotEmpty ? ' • $timeStr' : ''} — $title',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: _textDark,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Row(
            children: [
              if (loc.hasCoordinates)
                TextButton.icon(
                  onPressed: () => _openMap(loc),
                  icon: Icon(Icons.map_outlined, size: 14.sp),
                  label: Text(
                    context.l10n.attendance_viewMap,
                    style: TextStyle(fontSize: 11.5.sp),
                  ),
                  style: TextButton.styleFrom(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              if (photoUrl != null)
                TextButton.icon(
                  onPressed: () => _previewPhotoUrl(
                    '${voter.name} • Punch #$index',
                    photoUrl,
                    time: timeStr.isNotEmpty ? timeStr : voter.time,
                  ),
                  icon: Icon(Icons.camera_alt_outlined, size: 14.sp),
                  label: Text(
                    context.l10n.attendance_viewPhoto,
                    style: TextStyle(fontSize: 11.5.sp),
                  ),
                  style: TextButton.styleFrom(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onView,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          Icon(icon, color: _textMuted, size: 18.sp),
          SizedBox(width: 8.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: onView != null
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF94A3B8),
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 10.5.sp, color: _textMuted),
                  ),
                ],
              ],
            ),
          ),
          if (onView != null)
            GestureDetector(
              onTap: onView,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 5.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EEFE),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Text(
                  appL10n.attendance_view,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w700,
                    color: _accent,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openMap(AttendanceLocation location) async {
    final uri = Uri.parse(
      "https://www.google.com/maps/search/?api=1&query=${location.lat},${location.lng}",
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      _showError(appL10n.attendance_openMapFailed, e.toString());
    }
  }

  Widget _buildAvatar(AttendanceVoter voter) {
    // Voter rows without a picture fall back to the group member list.
    final avatar = voter.profileImageUrl ??
        attendanceMediaUrl(widget.memberImages[voter.userId]);
    final hasNetworkAvatar = avatar != null && avatar.startsWith("http");

    return CircleAvatar(
      radius: 18.r,
      backgroundColor: AttendanceTokens.primarySoft,
      backgroundImage:
          hasNetworkAvatar ? CachedNetworkImageProvider(avatar) : null,
      onBackgroundImageError: hasNetworkAvatar ? (_, __) {} : null,
      child: hasNetworkAvatar
          ? null
          : Text(
              voter.name.isNotEmpty ? voter.name[0].toUpperCase() : "M",
              style: AttendanceTokens.textStyle(
                size: 13,
                weight: FontWeight.w700,
                color: _accent,
              ),
            ),
    );
  }

  void _previewPhoto(AttendanceVoter voter) {
    _previewPhotoUrl(
      appL10n.attendance_photoProofOf(voter.name),
      voter.photoFullUrl,
      time: voter.time,
    );
  }

  void _previewPhotoUrl(String title, String? photo, {String time = ''}) {
    if (photo == null) return;

    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.all(16.w),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20.r),
          ),
          padding: EdgeInsets.all(12.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(Icons.camera_alt_rounded, color: _accent, size: 18.sp),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: _textDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(dialogContext),
                    child: const Icon(Icons.close_rounded, color: _textMuted),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              ClipRRect(
                borderRadius: BorderRadius.circular(14.r),
                child: CachedNetworkImage(
                  imageUrl: photo,
                  fit: BoxFit.cover,
                  height: 320.h,
                  width: double.infinity,
                  placeholder: (_, __) => SizedBox(
                    height: 320.h,
                    child: const Center(
                      child: CircularProgressIndicator(color: _accent),
                    ),
                  ),
                  errorWidget: (_, __, ___) => SizedBox(
                    height: 200.h,
                    child: const Center(
                      child: Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
              if (time.isNotEmpty) ...[
                SizedBox(height: 10.h),
                Text(
                  appL10n.attendance_capturedAtVerified(time),
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: const Color(0xFF16A34A),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDownloadButton(AttendancePoll? poll) {
    return Container(
      decoration: const BoxDecoration(
        color: AttendanceTokens.surface,
        border: Border(
          top: BorderSide(color: AttendanceTokens.divider, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 18.h),
          child: SizedBox(
            width: double.infinity,
            height: 52.h,
            child: ElevatedButton(
              onPressed: _isExporting ? null : () => _exportReport(poll),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor: const Color(0xFFE2E0EC),
                disabledForegroundColor: const Color(0xFF7B778F),
                foregroundColor: AttendanceTokens.surface,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusButton),
                ),
              ),
              child: _isExporting
                  ? SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AttendanceTokens.surface,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.file_download_outlined,
                            color: AttendanceTokens.surface, size: 20.sp),
                        SizedBox(width: 8.w),
                        Flexible(
                          child: AutoFitText(
                            appL10n.attendance_downloadReport,
                            style: AttendanceTokens.textStyle(
                              size: 15,
                              weight: FontWeight.w700,
                              color: AttendanceTokens.surface,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
