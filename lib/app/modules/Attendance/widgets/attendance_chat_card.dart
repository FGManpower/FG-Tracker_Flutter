import 'dart:io';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';
import '../controller/attendance_controller.dart';
import '../models/attendance_poll_model.dart';
import '../views/view_attendance_sheet.dart';
import '../views/attendance_plans_screen.dart';
import '../views/attendance_camera_screen.dart';
import 'components/attendance_card.dart';
import 'components/poll_option_bar.dart';
import 'components/status_chip.dart';
import 'attendance_feedback_dialog.dart';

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
  static const _accent = AttendanceTokens.primary;
  static const _textDark = AttendanceTokens.textPrimary;
  static const _textMuted = AttendanceTokens.textSecondary;
  static const _border = AttendanceTokens.border;
  static const _error = AttendanceTokens.danger;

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
    if (!str.endsWith('Z') &&
        str.contains('-') &&
        (str.contains(' ') || str.contains('T'))) {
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
      _showSnack(appL10n.attendance_submitted,
          appL10n.attendance_markedAs(option.label));
    } catch (e) {
      final msg = e.toString();
      final lower = msg.toLowerCase();
      if (mounted &&
          (lower.contains('seat') ||
              lower.contains('assigned') ||
              lower.contains('expired'))) {
        showDialog<void>(
          context: context,
          barrierColor: Colors.black.withValues(alpha: 0.45),
          builder: (dCtx) => _buildActionDialog(
            ctx: dCtx,
            title: 'Attendance Access Required',
            message: msg,
            cancelLabel: 'Close',
            confirmLabel: 'View Plans',
            icon: Icons.lock_outline_rounded,
            onConfirm: () {
              Navigator.pop(dCtx);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AttendancePlansScreen(),
                ),
              );
            },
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
      icon: Icons.delete_outline_rounded,
    );
    if (!ok) return;
    setState(() => _isSubmitting = true);
    try {
      await _controller.removeVote(poll.id);
    } catch (e) {
      _showSnack(appL10n.attendance_removeFailedShort, e.toString(),
          isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _closePoll(AttendancePoll poll) async {
    final ok = await _confirm(
      appL10n.attendance_closeConfirmTitle,
      appL10n.attendance_closeConfirmBody,
      appL10n.common_close,
      icon: Icons.event_busy_outlined,
    );
    if (!ok) return;
    try {
      await _controller.closePoll(poll.id);
    } catch (e) {
      _showSnack(appL10n.attendance_closeFailedShort, e.toString(),
          isError: true);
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
        color: AttendanceTokens.inputFill,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
        border: Border.all(color: AttendanceTokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.block_rounded, size: 16.sp, color: _textMuted),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              appL10n.attendance_deletedText,
              style: AttendanceTokens.textStyle(
                size: 12.5,
                weight: FontWeight.w400,
                color: _textMuted,
              ).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionDialog({
    required BuildContext ctx,
    required String title,
    required String message,
    required String cancelLabel,
    required String confirmLabel,
    required IconData icon,
    required VoidCallback onConfirm,
  }) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 28.w),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(22.w, 26.h, 22.w, 22.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72.w,
              height: 72.w,
              decoration: BoxDecoration(
                color: _accent.withValues(alpha: 0.45),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: Colors.white,
                size: 32.sp,
              ),
            ),
            SizedBox(height: 18.h),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AttendanceTokens.textStyle(
                size: 18,
                weight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            SizedBox(height: 10.h),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AttendanceTokens.textStyle(
                size: 13.5,
                weight: FontWeight.w400,
                color: Colors.black87,
                height: 1.4,
              ),
            ),
            SizedBox(height: 24.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(0, 44.h),
                      backgroundColor: Colors.white,
                      side: BorderSide(color: Colors.grey.shade300, width: 1),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50.r),
                      ),
                    ),
                    child: Text(
                      cancelLabel,
                      style: AttendanceTokens.textStyle(
                        size: 14,
                        weight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 14.w),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onConfirm,
                    style: ElevatedButton.styleFrom(
                      minimumSize: Size(0, 44.h),
                      backgroundColor: _accent,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(50.r),
                      ),
                    ),
                    child: Text(
                      confirmLabel,
                      style: AttendanceTokens.textStyle(
                        size: 14,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirm(
      String title,
      String message,
      String action, {
        IconData icon = Icons.event_busy_outlined,
      }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => _buildActionDialog(
        ctx: ctx,
        title: title,
        message: message,
        cancelLabel: appL10n.common_cancel,
        confirmLabel: action,
        icon: icon,
        onConfirm: () => Navigator.pop(ctx, true),
      ),
    );
    return result == true;
  }

  void _showSnack(String title, String message, {bool isError = false}) {
    if (isError) {
      AttendanceFeedbackDialog.showError(
        context: mounted ? context : null,
        title: title,
        message: message,
      );
    } else {
      AttendanceFeedbackDialog.showSuccess(
        context: mounted ? context : null,
        title: title,
        message: message,
      );
    }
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
            backgroundColor: AttendanceTokens.primarySoft,
            child: Text(
              widget.senderName[0].toUpperCase(),
              style: AttendanceTokens.textStyle(
                size: 10,
                weight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          Flexible(
            child: Text(
              widget.senderName,
              overflow: TextOverflow.ellipsis,
              style: AttendanceTokens.textStyle(
                size: 13,
                weight: FontWeight.w700,
                color: _accent,
              ),
            ),
          ),
          SizedBox(width: 6.w),
          StatusChip.scheduled(label: appL10n.attendance_admin),
        ],
      ),
    );
  }

  Widget _buildLoadErrorCard() {
    return AttendanceCard(
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: _error, size: 20.sp),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              appL10n.attendance_loadFailed,
              style: AttendanceTokens.textStyle(size: 13, color: _textDark),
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
    return Skeletonizer(
      enabled: true,
      child: AttendanceCard(
        header: Row(
          children: [
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: AttendanceTokens.primarySoft,
                borderRadius:
                    BorderRadius.circular(AttendanceTokens.radiusInput),
              ),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daily Attendance',
                    style: AttendanceTokens.textStyle(
                      size: 15,
                      weight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    '04 Dec 2026 · 09:00 AM',
                    style: AttendanceTokens.textStyle(
                      size: 12,
                      color: _textMuted,
                    ),
                  ),
                ],
              ),
            ),
            StatusChip.live(),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Will you be available today?',
              style: AttendanceTokens.textStyle(
                size: 15,
                weight: FontWeight.w600,
              ),
            ),
            SizedBox(height: 12.h),
            const PollOptionBar(
              label: 'Present',
              showResults: true,
              count: 8,
              ratio: 0.65,
            ),
            SizedBox(height: 10.h),
            const PollOptionBar(
              label: 'Absent',
              showResults: true,
              count: 2,
              ratio: 0.20,
            ),
            SizedBox(height: 12.h),
            Text(
              '10 of 12 responded',
              style: AttendanceTokens.textStyle(
                size: 12,
                color: _textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleRow(AttendancePoll poll, {Widget? trailing}) {
    final subtitle = [
      if (poll.longDate.isNotEmpty) poll.longDate,
      if (poll.formattedEventTime != null) poll.formattedEventTime!,
    ].join(' · ');

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40.w,
          height: 40.w,
          decoration: BoxDecoration(
            color: AttendanceTokens.primarySoft,
            borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
          ),
          child: Icon(
            Icons.event_available_outlined,
            color: _accent,
            size: 20.sp,
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                poll.title.isNotEmpty ? poll.title : appL10n.attendance_title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AttendanceTokens.textStyle(
                  size: 15,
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
        ),
        if (trailing != null) ...[
          SizedBox(width: 8.w),
          trailing,
        ],
      ],
    );
  }

  Color _optionFillColor(AttendanceOption option) {
    final l = option.label.toLowerCase().trim();
    if (l == 'present') return AttendanceTokens.successSoft;
    if (l == 'absent') return AttendanceTokens.dangerSoft;
    return AttendanceTokens.primarySoft;
  }

  Color _optionAccentColor(AttendanceOption option) {
    final l = option.label.toLowerCase().trim();
    if (l == 'present') return AttendanceTokens.success;
    if (l == 'absent') return AttendanceTokens.danger;
    return AttendanceTokens.primary;
  }

  Widget _buildMyVoteBadge(AttendancePoll poll) {
    final option = poll.optionById(poll.myVote?.optionId);
    if (option == null) return const SizedBox.shrink();
    final color = _optionAccentColor(option);
    return StatusChip(
      label: option.label,
      tone: StatusChipTone.custom,
      foregroundColor: color,
      backgroundColor: _optionFillColor(option),
      icon: Icons.check_rounded,
    );
  }

  Widget _buildCountRows(AttendancePoll poll, int memberCount) {
    final denominator = memberCount > 0 ? memberCount : poll.totalVotes;
    return Column(
      children: [
        for (int i = 0; i < poll.options.length; i++) ...[
          Builder(
            builder: (_) {
              final option = poll.options[i];
              final count = poll.countFor(option.id);
              final ratio = denominator > 0
                  ? (count / denominator).clamp(0.0, 1.0)
                  : 0.0;
              return PollOptionBar(
                label: option.label,
                isSelected: poll.myVote?.optionId == option.id,
                showResults: true,
                count: count,
                ratio: ratio,
                fillColor: _optionFillColor(option),
                accentColor: _optionAccentColor(option),
              );
            },
          ),
          if (i < poll.options.length - 1) SizedBox(height: 10.h),
        ],
      ],
    );
  }

  Widget _buildFooter(AttendancePoll poll, int memberCount) {
    final respondedLabel = memberCount > 0
        ? '${poll.totalVotes} of $memberCount responded'
        : appL10n.attendance_respondedCount(poll.totalVotes);
    return Row(
      children: [
        Expanded(
          child: Text(
            respondedLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 12,
              weight: FontWeight.w400,
              color: _textMuted,
            ),
          ),
        ),
        if (poll.safeZoneEnabled) ...[
          SizedBox(width: 8.w),
          Icon(
            Icons.location_on_outlined,
            size: 14.sp,
            color: _textMuted,
          ),
          SizedBox(width: 3.w),
          Text(
            'Safe zone',
            style: AttendanceTokens.textStyle(
              size: 12,
              weight: FontWeight.w500,
              color: _textMuted,
            ),
          ),
        ],
        if (_timeLabel.isNotEmpty) ...[
          SizedBox(width: 8.w),
          Text(
            _timeLabel,
            style: AttendanceTokens.textStyle(
              size: 11,
              weight: FontWeight.w400,
              color: _textMuted,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildViewButton(AttendancePoll poll) {
    return SizedBox(
      width: double.infinity,
      height: AttendanceTokens.minTouchTarget,
      child: ElevatedButton(
        onPressed: () => ViewAttendanceSheet.show(
          context,
          poll.id,
          groupName: widget.groupName,
          memberCount: widget.groupMembers?.length ?? 0,
          isAdmin: widget.isAdmin?.value == true,
          memberImages: _memberImages(),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: _accent,
          foregroundColor: AttendanceTokens.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AttendanceTokens.radiusButton),
          ),
        ),
        child: Text(
          appL10n.attendance_viewTitle,
          style: AttendanceTokens.textStyle(
            size: 14,
            weight: FontWeight.w700,
            color: AttendanceTokens.surface,
          ),
        ),
      ),
    );
  }

  Widget _buildAdminMenu(AttendancePoll poll) {
    return Semantics(
      button: true,
      label: 'Attendance options',
      child: SizedBox(
        width: 36.w,
        height: 36.w,
        child: PopupMenuButton<String>(
          tooltip: 'Attendance options',
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 4,
          icon: Icon(Icons.more_vert_rounded, color: _textMuted, size: 20.sp),
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14.r),
            side: const BorderSide(color: AttendanceTokens.border, width: 1),
          ),
          onSelected: (value) {
            if (value == "close") _closePoll(poll);
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: "close",
              height: 42.h,
              child: Row(
                children: [
                  Icon(Icons.event_busy_outlined, color: _error, size: 18.sp),
                  SizedBox(width: 10.w),
                  Text(
                    appL10n.attendance_closeAction,
                    style: AttendanceTokens.textStyle(
                      size: 13.5,
                      weight: FontWeight.w600,
                      color: _textDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

    return AttendanceCard(
      header: _buildTitleRow(
        poll,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            poll.isOpen ? StatusChip.live() : StatusChip.closed(),
            if (!isAdmin && poll.myVote != null) ...[
              SizedBox(width: 6.w),
              _buildMyVoteBadge(poll),
            ],
            if (isAdmin && poll.isOpen) _buildAdminMenu(poll),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (poll.description != null) ...[
            Text(
              poll.description!,
              style: AttendanceTokens.textStyle(
                size: 15,
                weight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            SizedBox(height: 12.h),
          ],
          _buildCountRows(poll, memberCount),
          SizedBox(height: 12.h),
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

    return AttendanceCard(
      header: _buildTitleRow(
        poll,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            poll.isOpen ? StatusChip.live() : StatusChip.closed(),
            SizedBox(width: 6.w),
            _buildMyVoteBadge(poll),
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (poll.description != null) ...[
            Text(
              poll.description!,
              style: AttendanceTokens.textStyle(
                size: 15,
                weight: FontWeight.w600,
                color: _textDark,
              ),
            ),
            SizedBox(height: 10.h),
          ],
          if (photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
              child: photo.startsWith("http")
                  ? CachedNetworkImage(
                imageUrl: photo,
                height: 180.h,
                width: double.infinity,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              )
                  : Image.file(
                File(photo),
                height: 180.h,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
            SizedBox(height: 10.h),
          ],
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded,
                  size: 16.sp, color: AttendanceTokens.success),
              SizedBox(width: 6.w),
              Expanded(
                child: Text(
                  appL10n.attendance_markedSuccess,
                  style: AttendanceTokens.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AttendanceTokens.successText,
                  ),
                ),
              ),
              if (photo != null)
                Flexible(
                  child: AutoFitText(
                    appL10n.attendance_photoVerified,
                    textAlign: TextAlign.end,
                    style: AttendanceTokens.textStyle(
                      size: 11,
                      weight: FontWeight.w600,
                      color: AttendanceTokens.successText,
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildCountRows(poll, memberCount),
          SizedBox(height: 12.h),
          _buildFooter(poll, memberCount),
          if (canChange) ...[
            SizedBox(height: 6.h),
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
                    child: AutoFitText(
                      appL10n.attendance_changeResponse,
                      style: AttendanceTokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: _accent,
                      ),
                    ),
                  ),
                ),
                Flexible(
                  child: TextButton(
                    onPressed: _isSubmitting ? null : () => _removeVote(poll),
                    child: AutoFitText(
                      appL10n.common_remove,
                      style: AttendanceTokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: _error,
                      ),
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
              height: AttendanceTokens.minTouchTarget,
              child: OutlinedButton.icon(
                onPressed:
                _isSubmitting ? null : () => _logExtraFieldLocation(poll),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _accent,
                  side: const BorderSide(color: _border, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                    BorderRadius.circular(AttendanceTokens.radiusButton),
                  ),
                ),
                icon: Icon(Icons.photo_camera_outlined, size: 16.sp),
                label: Text(
                  'Punch In New Field Location (${poll.myVote!.fieldLocations.length} logged)',
                  style: AttendanceTokens.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                    color: _accent,
                  ),
                ),
              ),
            ),
          ],
          if (poll.voterVisibility == "all") ...[
            SizedBox(height: 10.h),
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
            constraints: BoxConstraints(minHeight: 40.h),
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: selected
                  ? AttendanceTokens.primarySoft
                  : AttendanceTokens.inputFill,
              borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
              border: Border.all(
                color: selected ? _accent : _border,
                width: selected ? 1.5 : 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 15.sp,
                    color: selected
                        ? AttendanceTokens.primaryTextOnSoft
                        : _textMuted),
                SizedBox(width: 5.w),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AttendanceTokens.textStyle(
                      size: 12,
                      weight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? AttendanceTokens.primaryTextOnSoft
                          : _textDark,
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
          style: AttendanceTokens.textStyle(
            size: 12,
            weight: FontWeight.w600,
            color: _textMuted,
          ),
        ),
        SizedBox(height: 6.h),
        Row(
          children: [
            chip('fixed_location', 'Fixed (Office)', Icons.business_outlined),
            SizedBox(width: 8.w),
            chip('field_location', 'Field (Multiple)', Icons.route_outlined),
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

    return AttendanceCard(
      header: _buildTitleRow(
        poll,
        trailing: poll.isOpen ? StatusChip.live() : StatusChip.closed(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            poll.description ?? appL10n.attendance_markYourAttendance,
            style: AttendanceTokens.textStyle(
              size: 15,
              weight: FontWeight.w600,
              color: _textDark,
            ),
          ),
          if (poll.deadlineAt != null) ...[
            SizedBox(height: 4.h),
            Text(
              appL10n.attendance_closesAt(
                  appDateFormat("dd MMM, hh:mm a").format(poll.deadlineAt!)),
              style: AttendanceTokens.textStyle(
                size: 11.5,
                weight: FontWeight.w600,
                color: AttendanceTokens.warning,
              ),
            ),
          ],
          if (_statusError != null) ...[
            SizedBox(height: 6.h),
            Text(
              _statusError!,
              style: AttendanceTokens.textStyle(
                size: 12,
                weight: FontWeight.w600,
                color: _error,
              ),
            ),
          ],
          SizedBox(height: 12.h),
          for (int i = 0; i < poll.options.length; i++) ...[
            _buildOptionTile(poll.options[i], poll),
            if (i < poll.options.length - 1) SizedBox(height: 10.h),
          ],
          if (poll.safeZoneEnabled && poll.safeZoneRadiusMeters != null) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: AttendanceTokens.primarySoft,
                borderRadius:
                BorderRadius.circular(AttendanceTokens.radiusInput),
              ),
              child: Row(
                children: [
                  Icon(Icons.location_on_outlined,
                      size: 16.sp, color: AttendanceTokens.primaryTextOnSoft),
                  SizedBox(width: 6.w),
                  Expanded(
                    child: Text(
                      'Safe Zone: ${poll.safeZoneName ?? 'Designated Area'} (${poll.safeZoneRadiusMeters}m radius)',
                      style: AttendanceTokens.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.primaryTextOnSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 12.h),
          _buildWorkModeSelector(),
          SizedBox(height: 12.h),
          if (needsPhoto) ...[
            _buildPhotoTile(poll, selected!),
            if (_photoError != null) ...[
              SizedBox(height: 4.h),
              Text(
                _photoError!,
                style: AttendanceTokens.textStyle(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: _error,
                ),
              ),
            ],
            SizedBox(height: 12.h),
          ],
          SizedBox(
            width: double.infinity,
            height: AttendanceTokens.minTouchTarget,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : () => _submitVote(poll),
              style: ElevatedButton.styleFrom(
                backgroundColor: _accent,
                disabledBackgroundColor: const Color(0xFFE2E0EC),
                disabledForegroundColor: const Color(0xFF7B778F),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius.circular(AttendanceTokens.radiusButton),
                ),
              ),
              child: _isSubmitting
                  ? SizedBox(
                width: 20.w,
                height: 20.w,
                child: const CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AttendanceTokens.surface,
                ),
              )
                  : Text(
                _isChangingVote
                    ? appL10n.attendance_update
                    : appL10n.attendance_submit,
                style: AttendanceTokens.textStyle(
                  size: 14,
                  weight: FontWeight.w700,
                  color: AttendanceTokens.surface,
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
                child: Text(
                  appL10n.common_cancel,
                  style: AttendanceTokens.textStyle(
                    size: 13,
                    weight: FontWeight.w600,
                    color: _textMuted,
                  ),
                ),
              ),
            ),
          SizedBox(height: 12.h),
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
          color: AttendanceTokens.inputFill,
          borderRadius: BorderRadius.circular(AttendanceTokens.radiusTile),
          border: Border.all(
            color: _photoError != null ? _error : _border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38.w,
              height: 38.w,
              decoration: BoxDecoration(
                color: AttendanceTokens.primarySoft,
                borderRadius:
                BorderRadius.circular(AttendanceTokens.radiusInput),
              ),
              child: Icon(Icons.photo_camera_outlined,
                  color: _accent, size: 20.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appL10n.attendance_photoTitle,
                    style: AttendanceTokens.textStyle(
                      size: 13.5,
                      weight: FontWeight.w700,
                      color: _textDark,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    _attendancePhoto != null
                        ? appL10n.attendance_photoCapturedTapRetake
                        : appL10n.attendance_photoRequiredFor(option.label),
                    style: AttendanceTokens.textStyle(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: _attendancePhoto != null
                          ? AttendanceTokens.successText
                          : AttendanceTokens.warning,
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

  Widget _buildOptionTile(AttendanceOption option, AttendancePoll poll) {
    final isSelected = _selectedOptionId == option.id;

    return PollOptionBar(
      label: option.label,
      isSelected: isSelected,
      showResults: false,
      requiresPhoto: poll.requiresPhoto(option.id),
      accentColor: _optionAccentColor(option),
      fillColor: _optionFillColor(option),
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
    );
  }
}