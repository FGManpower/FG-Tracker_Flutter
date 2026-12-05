import 'dart:io';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import '../controller/attendance_controller.dart';
import '../models/attendance_poll_model.dart';
import '../views/view_attendance_sheet.dart';
import '../views/attendance_plans_screen.dart';
import '../views/attendance_camera_screen.dart';

class AttendanceChatCard extends StatefulWidget {
  final int pollId;

  /// Poll summary embedded in the chat message (may be stale or missing);
  /// the live copy comes from [AttendanceController].
  final AttendancePoll? initialPoll;

  /// Group admin flag; reactive because group members load asynchronously.
  final RxBool? isAdmin;

  /// Group members, used for the "X Members" count.
  final RxList<dynamic>? groupMembers;
  final String senderName;
  final String groupName;
  final String? messageTime;

  /// Called after the admin deletes the poll, so the chat can update the
  /// message even if the socket event is not echoed back.
  final void Function(int pollId)? onDeleted;

  const AttendanceChatCard({
    super.key,
    required this.pollId,
    this.initialPoll,
    this.isAdmin,
    this.groupMembers,
    this.senderName = "",
    this.groupName = "",
    this.messageTime,
    this.onDeleted,
  });

  @override
  State<AttendanceChatCard> createState() => _AttendanceChatCardState();
}

class _AttendanceChatCardState extends State<AttendanceChatCard> {
  static const _accent = Color(0xFF5A3EFE);
  static const _textDark = Color(0xFF0F172A);
  static const _textMuted = Color(0xFF64748B);
  static const _border = Color(0xFFE2E8F0);
  static const _error = Color(0xFFEF4444);

  final AttendanceController _controller = AttendanceController.instance;

  String? _selectedOptionId;
  String _workMode = 'fixed_location';
  File? _attendancePhoto;
  bool _isSubmitting = false;
  bool _isChangingVote = false;

  String? _statusError;
  String? _photoError;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _controller.watch(widget.pollId);
    _load();
  }

  @override
  void dispose() {
    _controller.unwatch(widget.pollId);
    super.dispose();
  }

  Future<void> _load({bool force = false}) async {
    if (_loadFailed) setState(() => _loadFailed = false);
    await _controller.ensureLoaded(widget.pollId, force: force);
    if (mounted &&
        _controller.polls[widget.pollId] == null &&
        widget.initialPoll == null) {
      setState(() => _loadFailed = true);
    }
  }

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value.toLocal();
    final str = value.toString().trim();
    if (str.isEmpty || str == "null" || str == "undefined") return null;
    final numVal = int.tryParse(str);
    if (numVal != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        numVal > 10000000000 ? numVal : numVal * 1000,
        isUtc: true,
      ).toLocal();
    }
    if (!str.endsWith('Z') && str.contains('-') && (str.contains(' ') || str.contains('T'))) {
      final isoStr = str.replaceFirst(' ', 'T');
      final withZ = isoStr.endsWith('Z') ? isoStr : '${isoStr}Z';
      final dt = DateTime.tryParse(withZ);
      if (dt != null) return dt.toLocal();
    }
    return DateTime.tryParse(str)?.toLocal();
  }

  String get _timeLabel {
    final parsed = _parseDateTime(widget.messageTime);
    return parsed != null ? appDateFormat("hh:mm a").format(parsed) : "";
  }

  /// userId → profile image, from the group's member list (fallback for
  /// voter rows that come without a picture).
  Map<String, String> _memberImages() {
    final map = <String, String>{};
    for (final m in widget.groupMembers ?? const []) {
      try {
        final id = (m as dynamic).userId?.toString();
        final image = (m as dynamic).profileImage?.toString();
        if (id != null && image != null && image.isNotEmpty && image != "null") {
          map[id] = image;
        }
      } catch (_) {}
    }
    return map;
  }

  Future<void> _openCamera(AttendancePoll poll) async {
    final result = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => AttendanceCameraScreen(
          groupName: widget.groupName,
          memberCount: widget.groupMembers?.length ?? 0,
        ),
      ),
    );

    if (result != null && result.isNotEmpty && mounted) {
      setState(() {
        _attendancePhoto = File(result);
        _photoError = null;
      });
      // The camera screen's "Submit" confirms the photo, so submit right away.
      _submitVote(poll);
    }
  }

  Future<void> _submitVote(AttendancePoll poll) async {
    if (_isSubmitting) return;
    setState(() {
      _statusError = null;
      _photoError = null;
    });

    final option = poll.optionById(_selectedOptionId);
    if (option == null) {
      setState(() => _statusError = appL10n.attendance_selectStatus);
    } else if (poll.requiresPhoto(option.id) && _attendancePhoto == null) {
      // Go straight to the camera; it submits after the photo is confirmed.
      _openCamera(poll);
      return;
    }
    if (_statusError != null || _photoError != null) {
      _showSnack(appL10n.attendance_validationError, _photoError ?? _statusError!,
          isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final hasLivePhoto =
          poll.requiresPhoto(option?.id) && _attendancePhoto != null;
      await _controller.vote(
        pollId: poll.id,
        optionId: option!.id,
        workMode: _workMode,
        photoPath: hasLivePhoto ? _attendancePhoto?.path : null,
        livenessPassed: hasLivePhoto ? true : null,
        livenessMethod: hasLivePhoto ? 'random_headturn_blink_v2' : null,
      );
      if (!mounted) return;
      setState(() {
        _isChangingVote = false;
        _selectedOptionId = null;
        _attendancePhoto = null;
      });
      _showSnack(appL10n.attendance_submitted, appL10n.attendance_markedAs(option.label));
    } catch (e) {
      final msg = e.toString();
      final lower = msg.toLowerCase();
      if (mounted &&
          (lower.contains('seat') ||
              lower.contains('assigned') ||
              lower.contains('expired'))) {
        showDialog<void>(
          context: context,
          builder: (dCtx) => AlertDialog(
            title: const Text('Attendance Access Required'),
            content: Text(msg),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Close'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dCtx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AttendancePlansScreen(),
                    ),
                  );
                },
                child: const Text('View Plans'),
              ),
            ],
          ),
        );
      } else {
        _showSnack(appL10n.attendance_failed, msg, isError: true);
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _removeVote(AttendancePoll poll) async {
    final ok = await _confirm(
      appL10n.attendance_removeResponseTitle,
      appL10n.attendance_removeResponseBody,
      appL10n.common_remove,
    );
    if (!ok) return;
    setState(() => _isSubmitting = true);
    try {
      await _controller.removeVote(poll.id);
    } catch (e) {
      _showSnack(appL10n.attendance_removeFailedShort, e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _closePoll(AttendancePoll poll) async {
    final ok = await _confirm(
      appL10n.attendance_closeConfirmTitle,
      appL10n.attendance_closeConfirmBody,
      appL10n.common_close,
    );
    if (!ok) return;
    try {
      await _controller.closePoll(poll.id);
    } catch (e) {
      _showSnack(appL10n.attendance_closeFailedShort, e.toString(), isError: true);
    }
  }

  // Attendance can't be deleted from the chat (product rule): the card only
  // offers "Close attendance". A poll deleted elsewhere still shows the
  // deleted state through AttendanceController.deletedPolls.

  Widget _buildDeletedCard() {
    return Container(
      margin: EdgeInsets.symmetric(vertical: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.block_rounded, size: 16.sp, color: _textMuted),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              appL10n.attendance_deletedText,
              style: TextStyle(
                fontSize: 12.5.sp,
                fontStyle: FontStyle.italic,
                color: _textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirm(String title, String message, String action) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(appL10n.common_cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action, style: const TextStyle(color: _error)),
          ),
        ],
      ),
    );
    return result == true;
  }

  void _showSnack(String title, String message, {bool isError = false}) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: isError ? _error : _accent,
      colorText: Colors.white,
      margin: EdgeInsets.all(16.w),
      borderRadius: 12.r,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Deleted (here or on another device): never fall back to the copy
      // the card was built with.
      if (_controller.deletedPolls.contains(widget.pollId)) {
        return _buildDeletedCard();
      }
      final poll = _controller.polls[widget.pollId] ?? widget.initialPoll;
      final isAdmin = widget.isAdmin?.value == true;
      final memberCount = widget.groupMembers?.length ?? 0;

      final Widget body;
      if (poll == null) {
        body = _loadFailed ? _buildLoadErrorCard() : _buildLoadingCard();
      } else if (isAdmin || poll.isClosed) {
        body = _buildSummaryCard(poll, memberCount, isAdmin: isAdmin);
      } else if (poll.myVote != null && !_isChangingVote && !_isSubmitting) {
        // Shown only once the server confirms; while submitting the form
        // stays visible with its spinner.
        body = _buildVotedCard(poll, memberCount);
      } else {
        body = _buildVoteForm(poll, memberCount);
      }

      return Container(
        margin: EdgeInsets.symmetric(vertical: 6.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.senderName.isNotEmpty) _buildSenderHeader(),
            body,
          ],
        ),
      );
    });
  }

  Widget _buildSenderHeader() {
    return Padding(
      padding: EdgeInsets.only(left: 4.w, bottom: 6.h),
      child: Row(
        children: [
          CircleAvatar(
            radius: 12.r,
            backgroundColor: const Color(0xFFEEF2FF),
            child: Text(
              widget.senderName[0].toUpperCase(),
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              widget.senderName,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              appL10n.attendance_admin,
              style: TextStyle(
                fontSize: 10.sp,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF6D28D9),
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration({Color color = Colors.white}) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(22.r),
      border: Border.all(color: _border),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _buildLoadErrorCard() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: _error, size: 20.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              appL10n.attendance_loadFailed,
              style: TextStyle(fontSize: 13.sp, color: _textDark),
            ),
          ),
          TextButton(
            onPressed: () => _load(force: true),
            child: Text(appL10n.common_retry),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      height: 120.h,
      decoration: _cardDecoration(),
      child: const Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: _accent),
      ),
    );
  }

  Widget _buildTitleRow(AttendancePoll poll, {Widget? trailing}) {
    final subtitle = [
      if (poll.longDate.isNotEmpty) poll.longDate,
      if (poll.formattedEventTime != null) poll.formattedEventTime!,
    ].join(" • ");

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42.w,
          height: 42.w,
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Icon(
            Icons.calendar_month_rounded,
            color: _accent,
            size: 22.sp,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                poll.title.isNotEmpty ? poll.title : appL10n.attendance_title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w800,
                  color: _textDark,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                SizedBox(height: 2.h),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.sp,
                    color: _textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildStatusBadge(String text, Color fg, Color bg, {IconData? icon}) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 9.w, vertical: 4.h),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.sp, color: fg),
            SizedBox(width: 3.w),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 11.5.sp,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletedBadge() => _buildStatusBadge(
        appL10n.attendance_statusCompleted,
        const Color(0xFF16A34A),
        const Color(0xFFE8F9EF),
      );

  Widget _buildMyVoteBadge(AttendancePoll poll) {
    final option = poll.optionById(poll.myVote?.optionId);
    if (option == null) return const SizedBox.shrink();
    final color = option.displayColor;
    return _buildStatusBadge(
      option.label,
      color,
      color.withValues(alpha: 0.12),
      icon: Icons.check_rounded,
    );
  }

  Widget _buildCountRows(AttendancePoll poll, int memberCount) {
    final denominator = memberCount > 0 ? memberCount : poll.totalVotes;
    return Column(
      children: [
        for (final option in poll.options) ...[
          _buildCountRow(
            option,
            poll.countFor(option.id),
            denominator,
          ),
          SizedBox(height: 10.h),
        ],
      ],
    );
  }

  Widget _buildCountRow(AttendanceOption option, int count, int denominator) {
    final ratio = denominator > 0 ? (count / denominator).clamp(0.0, 1.0) : 0.0;
    final color = option.displayColor;
    final label = option.label.toLowerCase();
    final icon = label == "absent"
        ? Icons.close_rounded
        : (label == "present" ? Icons.check_rounded : Icons.circle);

    return Row(
      children: [
        Container(
          width: 24.w,
          height: 24.w,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon,
              color: Colors.white, size: icon == Icons.circle ? 8.sp : 15.sp),
        ),
        SizedBox(width: 10.w),
        SizedBox(
          width: 64.w,
          child: Text(
            option.label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w700,
              color: _textDark,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8.h,
              backgroundColor: _border,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ),
        SizedBox(width: 12.w),
        Text(
          "$count",
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w800,
            color: _textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(AttendancePoll poll, int memberCount) {
    final members = memberCount > 0
        ? "${appL10n.common_membersCount(memberCount)} • "
        : "";
    return Row(
      children: [
        Icon(Icons.groups_rounded, color: _textMuted, size: 16.sp),
        SizedBox(width: 6.w),
        Expanded(
          child: Text(
            "$members${appL10n.attendance_respondedCount(poll.totalVotes)}",
            style: TextStyle(fontSize: 11.5.sp, color: _textMuted),
          ),
        ),
        if (_timeLabel.isNotEmpty)
          Text(
            _timeLabel,
            style: TextStyle(fontSize: 11.sp, color: const Color(0xFF94A3B8)),
          ),
      ],
    );
  }

  Widget _buildViewButton(AttendancePoll poll) {
    return SizedBox(
      width: double.infinity,
      height: 44.h,
      child: OutlinedButton(
        onPressed: () => ViewAttendanceSheet.show(
          context,
          poll.id,
          groupName: widget.groupName,
          memberCount: widget.groupMembers?.length ?? 0,
          isAdmin: widget.isAdmin?.value == true,
          memberImages: _memberImages(),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: const BorderSide(color: _accent, width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
          ),
        ),
        child: Text(
          appL10n.attendance_viewTitle,
          style: TextStyle(
            fontSize: 14.sp,
            fontWeight: FontWeight.w700,
            color: _accent,
          ),
        ),
      ),
    );
  }

  Widget _buildAdminMenu(AttendancePoll poll) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_vert_rounded, color: _textMuted, size: 20.sp),
      padding: EdgeInsets.zero,
      onSelected: (value) {
        if (value == "close") _closePoll(poll);
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: "close", child: Text(appL10n.attendance_closeAction)),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // ── SUMMARY CARD (admin, or any user once closed) ──
  // ════════════════════════════════════════════════════════
  Widget _buildSummaryCard(
    AttendancePoll poll,
    int memberCount, {
    required bool isAdmin,
  }) {
    final canViewVoters = isAdmin || poll.voterVisibility == "all";

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecoration(color: const Color(0xFFF7F8FE)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleRow(
            poll,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (poll.isClosed) _buildCompletedBadge(),
                if (!isAdmin && poll.myVote != null) ...[
                  SizedBox(width: 4.w),
                  _buildMyVoteBadge(poll),
                ],
                // The menu's only action is "Close", so it exists only while
                // the poll is open.
                if (isAdmin && poll.isOpen) _buildAdminMenu(poll),
              ],
            ),
          ),
          if (poll.description != null) ...[
            SizedBox(height: 10.h),
            Text(
              poll.description!,
              style: TextStyle(fontSize: 12.5.sp, color: _textMuted),
            ),
          ],
          SizedBox(height: 14.h),
          _buildCountRows(poll, memberCount),
          SizedBox(height: 4.h),
          _buildFooter(poll, memberCount),
          if (canViewVoters) ...[
            SizedBox(height: 14.h),
            _buildViewButton(poll),
          ],
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════════════
  // ── MEMBER: ALREADY VOTED ──
  // ════════════════════════════════════════════════════════
  Widget _buildVotedCard(AttendancePoll poll, int memberCount) {
    final photo = poll.myVote?.photoFullUrl;
    final canChange = poll.isOpen && poll.allowVoteChange;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleRow(poll, trailing: _buildMyVoteBadge(poll)),
          if (photo != null) ...[
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: photo.startsWith("http")
                  ? CachedNetworkImage(
                      imageUrl: photo,
                      height: 200.h,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    )
                  : Image.file(
                      File(photo),
                      height: 200.h,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
            ),
          ],
          SizedBox(height: 12.h),
          Row(
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 16.sp, color: const Color(0xFF16A34A)),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  appL10n.attendance_markedSuccess,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF16A34A),
                  ),
                ),
              ),
              if (photo != null)
                Flexible(
                  child: AutoFitText(
                    appL10n.attendance_photoVerified,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF16A34A),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildCountRows(poll, memberCount),
          SizedBox(height: 4.h),
          _buildFooter(poll, memberCount),
          if (canChange) ...[
            SizedBox(height: 8.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => setState(() {
                              _isChangingVote = true;
                              _selectedOptionId = poll.myVote?.optionId;
                              _workMode =
                                  poll.myVote?.workMode ?? 'fixed_location';
                              _attendancePhoto = null;
                            }),
                    child: AutoFitText(appL10n.attendance_changeResponse),
                  ),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: _isSubmitting ? null : () => _removeVote(poll),
                    child: AutoFitText(
                      appL10n.common_remove,
                      style: const TextStyle(color: _error),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (poll.myVote?.workMode == 'field_location' && poll.isOpen) ...[
            SizedBox(height: 6.h),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _isSubmitting ? null : () => _logExtraFieldLocation(poll),
                icon: Icon(Icons.camera_alt_outlined, size: 16.sp),
                label: Text(
                  'Punch In New Field Location (${poll.myVote!.fieldLocations.length} logged)',
                  style: TextStyle(fontSize: 11.5.sp, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
          if (poll.voterVisibility == "all") ...[
            SizedBox(height: 8.h),
            _buildViewButton(poll),
          ],
        ],
      ),
    );
  }

  Future<void> _logExtraFieldLocation(AttendancePoll poll) async {
    final myVote = poll.myVote;
    if (myVote == null || _isSubmitting) return;
    // Repeat photo attendance capture for every new field punch-in
    final photoPath = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => AttendanceCameraScreen(
          groupName: widget.groupName,
          memberCount: widget.groupMembers?.length ?? 0,
        ),
      ),
    );
    if (photoPath == null || photoPath.isEmpty || !mounted) return;

    setState(() => _isSubmitting = true);
    try {
      await _controller.vote(
        pollId: poll.id,
        optionId: myVote.optionId,
        workMode: 'field_location',
        addFieldLocation: true,
        photoPath: photoPath,
        livenessPassed: true,
        livenessMethod: 'random_headturn_blink_v2',
      );
      if (!mounted) return;
      _showSnack(
        'Field Punch-In Logged',
        'Photo & location recorded for your field visit.',
      );
    } catch (e) {
      if (mounted) _showSnack('Failed', e.toString(), isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildWorkModeSelector() {
    Widget chip(String value, String label, IconData icon) {
      final selected = _workMode == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _workMode = value),
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 9.h),
            decoration: BoxDecoration(
              color: selected
                  ? _accent.withValues(alpha: 0.1)
                  : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10.r),
              border: Border.all(
                color: selected ? _accent : _border,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 15.sp,
                    color: selected ? _accent : _textMuted),
                SizedBox(width: 5.w),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? _accent : _textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Work Location Mode',
          style: TextStyle(
            fontSize: 11.5.sp,
            fontWeight: FontWeight.w700,
            color: _textMuted,
          ),
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            chip('fixed_location', 'Fixed (Office)', Icons.business_rounded),
            SizedBox(width: 8.w),
            chip('field_location', 'Field (Multiple)', Icons.route_rounded),
          ],
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════════════
  // ── MEMBER: MARK ATTENDANCE FORM ──
  // ════════════════════════════════════════════════════════
  Widget _buildVoteForm(AttendancePoll poll, int memberCount) {
    final selected = poll.optionById(_selectedOptionId);
    final needsPhoto = poll.requiresPhoto(_selectedOptionId);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTitleRow(poll),
          SizedBox(height: 16.h),
          Text(
            appL10n.attendance_markYourAttendance,
            style: TextStyle(
              fontSize: 14.5.sp,
              fontWeight: FontWeight.w800,
              color: _textDark,
            ),
          ),
          SizedBox(height: 2.h),
          Text(
            poll.description ?? appL10n.attendance_selectStatus,
            style: TextStyle(fontSize: 12.sp, color: _textMuted),
          ),
          if (poll.deadlineAt != null) ...[
            SizedBox(height: 4.h),
            Text(
              appL10n.attendance_closesAt(
                  appDateFormat("dd MMM, hh:mm a").format(poll.deadlineAt!)),
              style: TextStyle(
                fontSize: 11.sp,
                color: const Color(0xFFF59E0B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_statusError != null) ...[
            SizedBox(height: 6.h),
            Text(
              _statusError!,
              style: TextStyle(
                fontSize: 11.5.sp,
                color: _error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          for (int i = 0; i < poll.options.length; i++) ...[
            _buildOptionTile(i + 1, poll.options[i], poll),
            SizedBox(height: 10.h),
          ],
          if (poll.safeZoneEnabled && poll.safeZoneRadiusMeters != null) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
              margin: EdgeInsets.only(bottom: 10.h),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10.r),
                border: Border.all(
                    color: _accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.radar_rounded, size: 15.sp, color: _accent),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      'Safe Zone: ${poll.safeZoneName ?? 'Designated Area'} (${poll.safeZoneRadiusMeters}m radius)',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.w600,
                        color: _accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          _buildWorkModeSelector(),
          SizedBox(height: 12.h),
          if (needsPhoto) ...[
            _buildPhotoTile(poll, selected!),
            if (_photoError != null) ...[
              SizedBox(height: 4.h),
              Text(
                _photoError!,
                style: TextStyle(
                  fontSize: 11.sp,
                  color: _error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            SizedBox(height: 10.h),
          ],
          SizedBox(
            width: double.infinity,
            height: 46.h,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : () => _submitVote(poll),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor: _accent.withValues(alpha: 0.6),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14.r),
                ),
              ),
              child: _isSubmitting
                  ? SizedBox(
                      width: 20.w,
                      height: 20.w,
                      child: const CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _isChangingVote
                          ? appL10n.attendance_update
                          : appL10n.attendance_submit,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
          if (_isChangingVote)
            Center(
              child: TextButton(
                onPressed: _isSubmitting
                    ? null
                    : () => setState(() {
                          _isChangingVote = false;
                          _attendancePhoto = null;
                          _statusError = null;
                          _photoError = null;
                        }),
                child: Text(appL10n.common_cancel),
              ),
            ),
          SizedBox(height: 6.h),
          _buildFooter(poll, memberCount),
        ],
      ),
    );
  }

  Widget _buildPhotoTile(AttendancePoll poll, AttendanceOption option) {
    return GestureDetector(
      onTap: () => _openCamera(poll),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: _photoError != null ? _error : _border,
            width: _photoError != null ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(Icons.camera_alt_rounded, color: _accent, size: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appL10n.attendance_photoTitle,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _attendancePhoto != null
                        ? appL10n.attendance_photoCapturedTapRetake
                        : appL10n.attendance_photoRequiredFor(option.label),
                    style: TextStyle(
                      fontSize: 11.5.sp,
                      color: _attendancePhoto != null
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFF59E0B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            if (_attendancePhoto != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: Image.file(
                  _attendancePhoto!,
                  width: 36.w,
                  height: 36.w,
                  fit: BoxFit.cover,
                ),
              ),
              SizedBox(width: 6.w),
            ],
            Icon(Icons.chevron_right_rounded, color: _textMuted, size: 22.sp),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionTile(int number, AttendanceOption option, AttendancePoll poll) {
    final isSelected = _selectedOptionId == option.id;

    return GestureDetector(
      onTap: _isSubmitting
          ? null
          : () {
              setState(() {
                _selectedOptionId = option.id;
                _statusError = null;
                if (!poll.requiresPhoto(option.id)) _photoError = null;
              });
              // Warm up GPS so submitting doesn't wait on it.
              _controller.prefetchLocation();
            },
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 11.h),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF6F8FE) : Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: isSelected ? _accent : _border,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 28.w,
              height: 28.w,
              decoration: BoxDecoration(
                color: isSelected ? _accent : const Color(0xFF818CF8),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                "$number",
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Text(
                option.label,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
            ),
            if (poll.requiresPhoto(option.id)) ...[
              Icon(Icons.camera_alt_outlined, size: 16.sp, color: _textMuted),
              SizedBox(width: 8.w),
            ],
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? _accent : const Color(0xFF94A3B8),
                  width: isSelected ? 2.0 : 1.5,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10.w,
                        height: 10.w,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _accent,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
