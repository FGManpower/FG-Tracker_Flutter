import 'package:flutter/material.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:fgtracker/app/Core/util/rt_log.dart';
import 'package:fgtracker/theme/attendance_tokens.dart';

import '../../../Data/Repositories/attendance_repo.dart';
import '../../../Data/Repositories/attendance_subscription_repo.dart';
import '../../../modules/Attendance/controller/attendance_controller.dart';
import '../../../modules/Attendance/models/attendance_subscription_models.dart';
import '../../../modules/Attendance/views/attendance_assign_member_screen.dart';
import '../../../modules/Attendance/views/attendance_history_screen.dart';
import '../../../modules/Attendance/views/attendance_order_summary_screen.dart';
import '../../../modules/Attendance/views/attendance_plan_details_screen.dart';
import '../../../modules/Attendance/views/attendance_safe_zone_picker_screen.dart';
import '../../../modules/Attendance/views/attendance_trial_details_screen.dart';
import '../../../modules/Attendance/widgets/attendance_feedback_dialog.dart';
import '../../../modules/Attendance/widgets/components/day_chip.dart';
import '../../../modules/Attendance/widgets/components/picker_tile.dart';
import '../../../modules/Attendance/widgets/components/segmented_pill.dart';
import '../../../modules/Attendance/widgets/components/setting_toggle_row.dart';

Future<void> showAttendanceSheet({
  BuildContext? context,
  required int groupId,
  List<dynamic>? groupMembers,
  void Function(Map<String, dynamic> data)? onCreated,
}) async {
  final ctx = context ?? Get.context!;
  AttendanceSubscriptionStatusModel? status;

  showDialog(
    context: ctx,
    barrierDismissible: false,
    builder: (_) => const Center(
      child: CircularProgressIndicator(),
    ),
  );

  try {
    status = await AttendanceSubscriptionRepo.getSubscriptionStatus(
      groupId,
    );
  } catch (_) {
    // Backend still enforces the subscription gate.
  } finally {
    if (ctx.mounted &&
        Navigator.of(ctx, rootNavigator: true).canPop()) {
      Navigator.of(ctx, rootNavigator: true).pop();
    }
  }

  if (!ctx.mounted) return;

  if (status != null && !status.canCreateAttendance) {
    final activated = await Navigator.of(ctx).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendanceTrialDetailsScreen(
          groupId: groupId,
          groupMembers: groupMembers,
          initialStatus: status,
        ),
      ),
    );

    if (activated != true || !ctx.mounted) return;
  }

  return showModalBottomSheet(
    context: ctx,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (_) => AttendanceSheet(
      groupId: groupId,
      groupMembers: groupMembers,
      onCreated: onCreated,
      subscriptionStatus: status,
    ),
  );
}

class AttendanceOptionItem {
  final int index;
  final TextEditingController controller;

  AttendanceOptionItem({
    required this.index,
    required String text,
  }) : controller = TextEditingController(text: text);
}

class AttendanceSheet extends StatefulWidget {
  final int groupId;
  final List<dynamic>? groupMembers;
  final AttendanceSubscriptionStatusModel? subscriptionStatus;

  /// Receives the create response so the chat can show the attendance card
  /// immediately.
  final void Function(Map<String, dynamic> data)? onCreated;

  const AttendanceSheet({
    super.key,
    required this.groupId,
    this.groupMembers,
    this.onCreated,
    this.subscriptionStatus,
  });

  @override
  State<AttendanceSheet> createState() => _AttendanceSheetState();
}

class _AttendanceSheetState extends State<AttendanceSheet> {
  late final TextEditingController _questionController;
  final RxInt _questionLength = 28.obs;

  static const int _maxQuestionLength = 100;
  static const int _maxOptions = 6;

  final Rx<DateTime> _selectedDate =
      DateUtils.dateOnly(DateTime.now()).obs;

  final RxBool _isScheduleMode = false.obs;
  final RxBool _isCustomPreset = false.obs;
  final Rx<DateTime> _startDate =
      DateUtils.dateOnly(DateTime.now()).obs;
  final Rx<DateTime> _endDate =
      DateUtils.dateOnly(DateTime.now().add(const Duration(days: 6))).obs;
  final Rx<TimeOfDay> _startTime =
      const TimeOfDay(hour: 9, minute: 30).obs;
  final Rx<TimeOfDay> _endTime =
      const TimeOfDay(hour: 18, minute: 30).obs;
  final RxList<int> _activeDays = <int>[0, 1, 2, 3, 4, 5, 6].obs;

  final RxBool _safeZoneEnabled = false.obs;
  final RxBool _fetchingSafeZoneLoc = false.obs;
  final RxnDouble _safeZoneLat = RxnDouble();
  final RxnDouble _safeZoneLng = RxnDouble();
  final RxnString _safeZoneName = RxnString();
  final RxInt _safeZoneRadiusMeters = 250.obs;

  final RxList<AttendanceOptionItem> _options = <AttendanceOptionItem>[
    AttendanceOptionItem(index: 1, text: "Present"),
    AttendanceOptionItem(index: 2, text: "Absent"),
  ].obs;

  final RxInt _selectedOptionIndex = 0.obs;
  final RxBool _allowVoteChange = true.obs;

  final RxnString _questionError = RxnString();
  final RxnString _optionsError = RxnString();
  final RxBool _isSubmitting = false.obs;

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();

    _startTime.value = TimeOfDay(
      hour: now.hour,
      minute: now.minute,
    );

    final oneHourLater = now.add(const Duration(hours: 1));

    if (oneHourLater.day == now.day) {
      _endTime.value = TimeOfDay(
        hour: oneHourLater.hour,
        minute: oneHourLater.minute,
      );
    } else {
      _endTime.value = const TimeOfDay(
        hour: 23,
        minute: 59,
      );
    }

    _questionController = TextEditingController(
      text: "Will you be available today?",
    );

    _questionLength.value = _questionController.text.length;

    _questionController.addListener(() {
      _questionLength.value = _questionController.text.length;

      if (_questionError.value != null &&
          _questionController.text.trim().length >= 3) {
        _questionError.value = null;
      }
    });

    for (final option in _options) {
      option.controller.addListener(_onOptionChanged);
    }
  }

  void _toggleOption(int index) {
    if (_selectedOptionIndex.value == index) {
      _selectedOptionIndex.value = -1;
    } else {
      _selectedOptionIndex.value = index;
    }
  }

  void _resetForm() {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);

    _questionController.text = 'Will you be available today?';
    _questionError.value = null;
    _optionsError.value = null;

    for (final option in _options) {
      option.controller.removeListener(_onOptionChanged);
      option.controller.dispose();
    }
    final defaults = [
      AttendanceOptionItem(index: 1, text: 'Present'),
      AttendanceOptionItem(index: 2, text: 'Absent'),
    ];
    for (final option in defaults) {
      option.controller.addListener(_onOptionChanged);
    }
    _options.assignAll(defaults);
    _selectedOptionIndex.value = 0;

    _isScheduleMode.value = false;
    _isCustomPreset.value = false;
    _startDate.value = today;
    _endDate.value = today.add(const Duration(days: 6));
    _startTime.value = TimeOfDay(hour: now.hour, minute: now.minute);
    final oneHourLater = now.add(const Duration(hours: 1));
    _endTime.value = oneHourLater.day == now.day
        ? TimeOfDay(hour: oneHourLater.hour, minute: oneHourLater.minute)
        : const TimeOfDay(hour: 23, minute: 59);
    _activeDays.assignAll(const [0, 1, 2, 3, 4, 5, 6]);

    _safeZoneEnabled.value = false;
    _allowVoteChange.value = true;
  }

  String _formatOpenDuration() {
    final startMin = _startTime.value.hour * 60 + _startTime.value.minute;
    final endMin = _endTime.value.hour * 60 + _endTime.value.minute;
    final diff = endMin - startMin;
    if (diff <= 0) return 'Invalid time range';
    final hours = diff ~/ 60;
    final mins = diff % 60;
    if (hours > 0 && mins > 0) {
      return 'Open for $hours ${hours == 1 ? 'hr' : 'hrs'} $mins min';
    }
    if (hours > 0) {
      return 'Open for $hours ${hours == 1 ? 'hour' : 'hours'}';
    }
    return 'Open for $mins min';
  }

  String _bottomSummaryText(BuildContext context) {
    final timeRange =
        '${_startTime.value.format(context)} – ${_endTime.value.format(context)}';
    final count = _options.length;
    final optLabel = '$count ${count == 1 ? 'option' : 'options'}';
    if (!_isScheduleMode.value) {
      return 'Today · $timeRange · $optLabel';
    }
    final dateRange =
        '${DateFormat('dd MMM').format(_startDate.value)} – ${DateFormat('dd MMM').format(_endDate.value)}';
    return '$dateRange · $timeRange · $optLabel';
  }

  void _onOptionChanged() {
    if (_optionsError.value != null) {
      final allFilled = _options.every(
            (option) => option.controller.text.trim().isNotEmpty,
      );

      if (allFilled) {
        _optionsError.value = null;
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();

    for (final option in _options) {
      option.controller.removeListener(_onOptionChanged);
      option.controller.dispose();
    }

    super.dispose();
  }

  String get _formattedDate {
    return appDateFormat("dd MMM yyyy, EEE")
        .format(_selectedDate.value);
  }

  void _addOption() {
    if (_options.length >= _maxOptions) {
      AttendanceFeedbackDialog.showWarning(
        context: context,
        title: appL10n.attendance_limitReached,
        message: appL10n.attendance_maxOptions(_maxOptions),
      );
      return;
    }

    final newIndex = _options.length + 1;
    final option = AttendanceOptionItem(index: newIndex, text: "");

    option.controller.addListener(_onOptionChanged);
    _options.add(option);
  }

  void _removeOption(int index) {
    if (_options.length > 2) {
      final removed = _options.removeAt(index);

      removed.controller.removeListener(_onOptionChanged);
      removed.controller.dispose();

      final photoIndex = _selectedOptionIndex.value;

      if (photoIndex == index) {
        _selectedOptionIndex.value = -1;
      } else if (photoIndex > index) {
        _selectedOptionIndex.value = photoIndex - 1;
      }

      _onOptionChanged();
    }
  }

  bool _validateForm() {
    bool isValid = true;

    final question = _questionController.text.trim();

    if (question.isEmpty) {
      _questionError.value = appL10n.attendance_questionRequired;
      isValid = false;
    } else if (question.length < 3) {
      _questionError.value = appL10n.attendance_questionTooShort(3);
      isValid = false;
    } else {
      _questionError.value = null;
    }

    if (_options.length < 2) {
      _optionsError.value = appL10n.attendance_minOptions(2);
      isValid = false;
    } else if (_options.any(
          (option) => option.controller.text.trim().isEmpty,
    )) {
      _optionsError.value = appL10n.attendance_optionLabelRequired;
      isValid = false;
    } else {
      final uniqueSet = <String>{};
      bool hasDuplicate = false;

      for (final option in _options) {
        final text = option.controller.text.trim().toLowerCase();

        if (uniqueSet.contains(text)) {
          hasDuplicate = true;
          break;
        }

        uniqueSet.add(text);
      }

      if (hasDuplicate) {
        _optionsError.value = appL10n.attendance_optionsUnique;
        isValid = false;
      } else {
        _optionsError.value = null;
      }
    }

    return isValid;
  }

  void _showError(String title, String message) {
    AttendanceFeedbackDialog.showError(
      context: mounted ? context : null,
      title: title,
      message: message,
    );
  }

  void _openAttendanceHistory() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttendanceHistoryScreen(
          groupId: widget.groupId,
          isAdmin: true,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    rtLog(
      "[ATTENDANCE_DEBUG] submit tapped (groupId=${widget.groupId})",
    );

    if (_isSubmitting.value) return;

    final isValid = _validateForm();

    rtLog(
      "[ATTENDANCE_DEBUG] validation => $isValid "
          "q=${_questionError.value} opt=${_optionsError.value}",
    );

    if (!isValid) {
      _showError(
        appL10n.attendance_validationError,
        _questionError.value ??
            _optionsError.value ??
            appL10n.attendance_fixErrors,
      );
      return;
    }

    if (widget.groupId <= 0) {
      _showError(
        appL10n.attendance_failed,
        appL10n.attendance_invalidGroup,
      );
      return;
    }

    final options = _options
        .map((option) => option.controller.text.trim())
        .toList();

    final photoIndex = _selectedOptionIndex.value;

    final photoOption = photoIndex >= 0 && photoIndex < options.length
        ? options[photoIndex]
        : null;

    _selectedDate.value = DateUtils.dateOnly(DateTime.now());

    final date = _selectedDate.value;

    String formatTime(TimeOfDay time) {
      return '${time.hour.toString().padLeft(2, '0')}:'
          '${time.minute.toString().padLeft(2, '0')}';
    }

    final startMinutes =
        _startTime.value.hour * 60 + _startTime.value.minute;

    final endMinutes =
        _endTime.value.hour * 60 + _endTime.value.minute;

    if (endMinutes <= startMinutes) {
      _showError(
        'Invalid Time',
        'End Time must be after Start Time.',
      );
      return;
    }

    final now = DateTime.now();

    final startDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      _startTime.value.hour,
      _startTime.value.minute,
    );

    final deadline = DateTime(
      date.year,
      date.month,
      date.day,
      _endTime.value.hour,
      _endTime.value.minute,
    );

    if (!_isScheduleMode.value) {
      if (startDateTime.isAfter(now)) {
        _showError(
          'Invalid Start Time',
          'Start Time for today must be less than or equal to the current time.',
        );
        return;
      }

      if (endMinutes <= startMinutes) {
        _showError(
          'Invalid Time',
          'End Time must be after Start Time.',
        );
        return;
      }

      if (!deadline.isAfter(now)) {
        _showError(
          'Invalid End Time',
          'End Time for today must be in the future.',
        );
        return;
      }
    } else {
      if (_startDate.value.isBefore(date)) {
        _showError(
          'Invalid Date',
          'Start Date cannot be in the past.',
        );
        return;
      }

      if (_endDate.value.isBefore(_startDate.value)) {
        _showError(
          'Invalid Date',
          'End Date must be on or after Start Date.',
        );
        return;
      }

      if (endMinutes <= startMinutes) {
        _showError(
          'Invalid Time',
          'End Time must be after Start Time.',
        );
        return;
      }

      if (DateUtils.isSameDay(_startDate.value, date) &&
          !deadline.isAfter(now)) {
        _showError(
          'Invalid End Time',
          'End Time for today must be in the future.',
        );
        return;
      }
    }

    _isSubmitting.value = true;
    FocusScope.of(context).unfocus();

    try {
      if (_safeZoneEnabled.value &&
          (_safeZoneLat.value == null ||
              _safeZoneLng.value == null)) {
        _isSubmitting.value = false;

        _showError(
          'Safe Zone Location Required',
          'Please fetch or set your Safe Zone location before creating.',
        );
        return;
      }

      if (_isScheduleMode.value) {
        String formatDate(DateTime value) {
          return DateFormat('yyyy-MM-dd').format(value);
        }

        final result = await AttendanceRepo.createSchedule(
          groupId: widget.groupId,
          title: 'Daily Attendance',
          description: _questionController.text.trim(),
          options: options
              .asMap()
              .entries
              .map(
                (entry) => {
              'label': entry.value,
              'order': entry.key + 1,
            },
          )
              .toList(),
          photoRequiredOptionLabel: photoOption,
          allowVoteChange: _allowVoteChange.value,
          startDate: formatDate(_startDate.value),
          endDate: formatDate(_endDate.value),
          startTime: formatTime(_startTime.value),
          endTime: formatTime(_endTime.value),
          notifyBeforeMinutes: 30,
          activeDays: _activeDays.toList(),
          safeZoneEnabled: _safeZoneEnabled.value,
          safeZoneName: _safeZoneName.value,
          safeZoneLat: _safeZoneLat.value,
          safeZoneLng: _safeZoneLng.value,
          safeZoneRadiusMeters: _safeZoneRadiusMeters.value,
        );

        if (result['status'] != true) {
          throw result['message']?.toString() ??
              'Failed to create schedule';
        }

        final immediatePoll = result['data']?['immediatePoll'];

        if (immediatePoll is Map) {
          widget.onCreated?.call(
            Map<String, dynamic>.from(immediatePoll),
          );
        }

        if (!mounted) return;

        final startFormatted = _startTime.value.format(context);
        Navigator.pop(context);

        AttendanceFeedbackDialog.showSuccess(
          title: 'Schedule Created',
          message:
              'Attendance will auto-post 30 min before $startFormatted daily.',
        );
        return;
      }

      rtLog(
        "[ATTENDANCE_DEBUG] request sent: groupId=${widget.groupId} "
            "date=$date photoOption=$photoOption deadline=$deadline",
      );

      final data = await AttendanceController.instance.createPoll(
        groupId: widget.groupId,
        title: "Attendance • ${DateFormat("dd MMM").format(date)}",
        description: _questionController.text.trim(),
        eventDate: date,
        eventTime: formatTime(_startTime.value),
        startTime: formatTime(_startTime.value),
        endTime: formatTime(_endTime.value),
        options: options,
        photoRequiredOptionLabel: photoOption,
        allowVoteChange: _allowVoteChange.value,
        deadlineAt: deadline,
        safeZoneEnabled: _safeZoneEnabled.value,
        safeZoneName: _safeZoneName.value,
        safeZoneLat: _safeZoneLat.value,
        safeZoneLng: _safeZoneLng.value,
        safeZoneRadiusMeters: _safeZoneRadiusMeters.value,
      );

      rtLog("[ATTENDANCE_DEBUG] response received: $data");

      widget.onCreated?.call(data);

      rtLog(
        "[ATTENDANCE_DEBUG] message added to chat "
            "(messageId=${data["messageId"]})",
      );

      if (!mounted) return;

      Navigator.pop(context);
      rtLog("[ATTENDANCE_DEBUG] sheet closed");

      AttendanceFeedbackDialog.showSuccess(
        title: appL10n.attendance_created,
        message: appL10n.attendance_sentToGroup,
      );
    } catch (error, stackTrace) {
      rtLog(
        "[ATTENDANCE_DEBUG] create failed: $error\n$stackTrace",
      );

      _showError(
        appL10n.attendance_failed,
        error.toString(),
      );
    } finally {
      if (mounted) {
        _isSubmitting.value = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: AttendanceTokens.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24.r),
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF17142B).withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: BoxDecoration(
              color: AttendanceTokens.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(24.r),
              ),
              border: const Border(
                bottom: BorderSide(
                  color: AttendanceTokens.divider,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(height: 10.h),

                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AttendanceTokens.dragHandle,
                      borderRadius: BorderRadius.circular(
                        AttendanceTokens.radiusPill,
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: AttendanceTokens.screenPadding,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'New attendance',
                              style: AttendanceTokens.textStyle(
                                size: 20,
                                weight: FontWeight.w700,
                                color: AttendanceTokens.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              appL10n.attendance_createSubtitle,
                              style: AttendanceTokens.textStyle(
                                size: 13,
                                weight: FontWeight.w400,
                                color: AttendanceTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Semantics(
                        button: true,
                        label: 'Reset attendance form',
                        child: Tooltip(
                          message: 'Reset',
                          child: InkWell(
                            onTap: _resetForm,
                            borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusPill,
                            ),
                            child: Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: const BoxDecoration(
                                color: AttendanceTokens.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.replay_rounded,
                                color: AttendanceTokens.primary,
                                size: 18.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Semantics(
                        button: true,
                        label: 'Close attendance sheet',
                        child: Tooltip(
                          message: 'Close',
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusPill,
                            ),
                            child: Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: const BoxDecoration(
                                color: AttendanceTokens.background,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                color: AttendanceTokens.textPrimary,
                                size: 19.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (widget.subscriptionStatus != null &&
                    (widget.subscriptionStatus!.accessType == 'trial' ||
                        widget.subscriptionStatus!.accessType ==
                            'subscription'))
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      AttendanceTokens.screenPadding,
                      12.h,
                      AttendanceTokens.screenPadding,
                      0,
                    ),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: AttendanceTokens.primarySoft,
                        borderRadius: BorderRadius.circular(
                          AttendanceTokens.radiusInput,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.star_outline_rounded,
                            size: 18.sp,
                            color: AttendanceTokens.primaryTextOnSoft,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              widget.subscriptionStatus!.accessType == 'trial'
                                  ? '7-Day Free Trial • '
                                  '${widget.subscriptionStatus!.daysRemaining}d left'
                                  : '${widget.subscriptionStatus!.planName ?? 'Active Plan'} • '
                                  '${widget.subscriptionStatus!.seatsUsed}/'
                                  '${widget.subscriptionStatus!.purchasedSeats} seats • '
                                  '${widget.subscriptionStatus!.daysRemaining}d left',
                              style: AttendanceTokens.textStyle(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: AttendanceTokens.primaryTextOnSoft,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: 8.w,
                              ),
                              minimumSize: Size(44.w, 32.h),
                              tapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () {
                              if (widget.subscriptionStatus!.accessType ==
                                  'trial') {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AttendancePlanDetailsScreen(
                                          groupId: widget.groupId,
                                          initialSeats: widget
                                              .subscriptionStatus!
                                              .groupMemberCount,
                                        ),
                                  ),
                                );
                              } else {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AttendanceAssignMemberScreen(
                                          groupId: widget.groupId,
                                          subscriptionId: widget
                                              .subscriptionStatus!
                                              .subscriptionId,
                                          purchasedSeats: widget
                                              .subscriptionStatus!
                                              .purchasedSeats,
                                          groupMembers: widget.groupMembers,
                                          initialAssignedIds: widget
                                              .subscriptionStatus!
                                              .assignedMemberIds,
                                        ),
                                  ),
                                );
                              }
                            },
                            child: Text(
                              widget.subscriptionStatus!.accessType == 'trial'
                                  ? 'Upgrade'
                                  : 'Manage',
                              style: AttendanceTokens.textStyle(
                                size: 13,
                                weight: FontWeight.w700,
                                color: AttendanceTokens.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // New compact history entry inside the sheet
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    AttendanceTokens.screenPadding,
                    10.h,
                    AttendanceTokens.screenPadding,
                    0,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _openAttendanceHistory,
                      borderRadius: BorderRadius.circular(
                        AttendanceTokens.radiusInput,
                      ),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          color: AttendanceTokens.surface,
                          borderRadius: BorderRadius.circular(
                            AttendanceTokens.radiusInput,
                          ),
                          border: Border.all(
                            color: AttendanceTokens.border,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38.w,
                              height: 38.w,
                              decoration: BoxDecoration(
                                color: AttendanceTokens.primarySoft,
                                borderRadius: BorderRadius.circular(11.r),
                              ),
                              child: Icon(
                                Icons.history_rounded,
                                size: 20.sp,
                                color: AttendanceTokens.primary,
                              ),
                            ),
                            SizedBox(width: 10.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Attendance History',
                                    style: AttendanceTokens.textStyle(
                                      size: 13.5,
                                      weight: FontWeight.w700,
                                      color: AttendanceTokens.textPrimary,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    'View previous attendance records',
                                    style: AttendanceTokens.textStyle(
                                      size: 11.5,
                                      weight: FontWeight.w400,
                                      color: AttendanceTokens.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 15.sp,
                              color: AttendanceTokens.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 14.h),
              ],
            ),
          ),

          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                AttendanceTokens.screenPadding,
                16.h,
                AttendanceTokens.screenPadding,
                20.h,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuestionSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildScheduleSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildPollSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildSettingsCard(),
                ],
              ),
            ),
          ),

          Container(
            decoration: const BoxDecoration(
              color: AttendanceTokens.surface,
              border: Border(
                top: BorderSide(
                  color: AttendanceTokens.divider,
                  width: 1,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AttendanceTokens.screenPadding,
                  12.h,
                  AttendanceTokens.screenPadding,
                  16.h,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Obx(
                      () => Text(
                        _bottomSummaryText(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AttendanceTokens.textStyle(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: AttendanceTokens.textSecondary,
                        ),
                      ),
                    ),
                    SizedBox(height: 10.h),
                    SizedBox(
                      width: double.infinity,
                      height: 52.h,
                      child: Obx(
                        () => ElevatedButton(
                          onPressed: _isSubmitting.value ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AttendanceTokens.primary,
                            disabledBackgroundColor:
                                AttendanceTokens.primary.withValues(alpha: 0.6),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusButton,
                              ),
                            ),
                          ),
                          child: _isSubmitting.value
                              ? SizedBox(
                                  width: 22.w,
                                  height: 22.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: AttendanceTokens.surface,
                                  ),
                                )
                              : Text(
                                  _isScheduleMode.value
                                      ? 'Create schedule'
                                      : appL10n.attendance_createTitle,
                                  style: AttendanceTokens.textStyle(
                                    size: 16,
                                    weight: FontWeight.w700,
                                    color: AttendanceTokens.surface,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader({
    required int step,
    required String title,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Container(
          width: 22.w,
          height: 22.w,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AttendanceTokens.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$step',
            style: AttendanceTokens.textStyle(
              size: 11.5,
              weight: FontWeight.w700,
              color: AttendanceTokens.surface,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AttendanceTokens.textStyle(
              size: 14.5,
              weight: FontWeight.w700,
              color: AttendanceTokens.textPrimary,
            ),
          ),
        ),
        if (trailing != null) ...[
          SizedBox(width: 8.w),
          trailing,
        ],
      ],
    );
  }

  Widget _sheetCard({
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(
          AttendanceTokens.radiusSheetCard,
        ),
        border: Border.all(
          color: AttendanceTokens.border,
          width: 1,
        ),
      ),
      child: child,
    );
  }

  Widget _buildQuestionSection() {
    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            step: 1,
            title: appL10n.attendance_questionLabel,
            trailing: Obx(
              () => Text(
                '${_questionLength.value}/$_maxQuestionLength',
                style: AttendanceTokens.textStyle(
                  size: 11,
                  weight: FontWeight.w500,
                  color: _questionLength.value >= _maxQuestionLength
                      ? AttendanceTokens.danger
                      : AttendanceTokens.textSecondary,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Obx(
                () {
              final hasError = _questionError.value != null;

              return Container(
                constraints: BoxConstraints(minHeight: 46.h),
                padding: EdgeInsets.symmetric(
                  horizontal: 12.w,
                  vertical: 4.h,
                ),
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: AttendanceTokens.inputFill,
                  borderRadius: BorderRadius.circular(
                    AttendanceTokens.radiusInput,
                  ),
                  border: Border.all(
                    color: hasError
                        ? AttendanceTokens.danger
                        : AttendanceTokens.border,
                    width: 1.5,
                  ),
                ),
                child: TextField(
                  controller: _questionController,
                  maxLength: _maxQuestionLength,
                  buildCounter: (
                      _,
                      {
                        required currentLength,
                        required isFocused,
                        maxLength,
                      }
                      ) => null,
                  style: AttendanceTokens.textStyle(
                    size: 15,
                    weight: FontWeight.w500,
                    color: AttendanceTokens.textPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 8.h,
                    ),
                    hintText: appL10n.attendance_questionHint,
                    hintStyle: AttendanceTokens.textStyle(
                      size: 15,
                      weight: FontWeight.w400,
                      color: AttendanceTokens.textSecondary,
                    ),
                  ),
                ),
              );
            },
          ),
          Obx(
                () {
              if (_questionError.value == null) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: EdgeInsets.only(top: 6.h),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: AttendanceTokens.danger,
                      size: 14.sp,
                    ),
                    SizedBox(width: 4.w),
                    Expanded(
                      child: Text(
                        _questionError.value!,
                        style: AttendanceTokens.textStyle(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: AttendanceTokens.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Obx(
                () {
              if (_isScheduleMode.value) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: EdgeInsets.only(top: 10.h),
                child: Semantics(
                  label: appL10n.attendance_dateTodaySemantics,
                  readOnly: true,
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14.sp,
                        color: AttendanceTokens.textSecondary,
                      ),
                      SizedBox(width: 6.w),
                      Text(
                        '${appL10n.attendance_dateToday}: $_formattedDate',
                        style: AttendanceTokens.textStyle(
                          size: 12,
                          weight: FontWeight.w500,
                          color: AttendanceTokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPollSection() {
    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            step: 3,
            title: 'Answer options',
            trailing: Text(
              'Tap "Selfie" to require a photo',
              style: AttendanceTokens.textStyle(
                size: 11,
                weight: FontWeight.w500,
                color: AttendanceTokens.textSecondary,
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Obx(
                () => Column(
              children: _options.asMap().entries.map((entry) {
                final index = entry.key;
                final option = entry.value;

                final hasError = _optionsError.value != null &&
                    option.controller.text.trim().isEmpty;

                final isSelected =
                    _selectedOptionIndex.value == index;

                final textLower =
                option.controller.text.trim().toLowerCase();

                final isPresent =
                    textLower == 'present' || index == 0;

                final isAbsent = textLower == 'absent' ||
                    (index == 1 && textLower != 'present');

                final Color rowBackground = isPresent
                    ? AttendanceTokens.presentBg
                    : (isAbsent
                    ? AttendanceTokens.absentBg
                    : AttendanceTokens.inputFill);

                final Color rowBorder = hasError
                    ? AttendanceTokens.danger
                    : (isPresent
                    ? AttendanceTokens.presentBorder
                    : (isAbsent
                    ? AttendanceTokens.absentBorder
                    : AttendanceTokens.border));

                final Color dotColor = isPresent
                    ? AttendanceTokens.success
                    : (isAbsent
                    ? AttendanceTokens.danger
                    : AttendanceTokens.primary);

                return Container(
                  margin: EdgeInsets.only(bottom: 10.h),
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 6.h,
                  ),
                  decoration: BoxDecoration(
                    color: rowBackground,
                    borderRadius: BorderRadius.circular(
                      AttendanceTokens.radiusInput,
                    ),
                    border: Border.all(
                      color: rowBorder,
                      width: hasError ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.drag_indicator_rounded,
                        size: 16.sp,
                        color: AttendanceTokens.textSecondary
                            .withValues(alpha: 0.45),
                      ),
                      SizedBox(width: 4.w),
                      Semantics(
                        button: true,
                        selected: isSelected,
                        label:
                        'Require selfie for option ${index + 1}',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _toggleOption(index),
                          child: Padding(
                            padding: EdgeInsets.all(4.w),
                            child: Container(
                              width: 12.w,
                              height: 12.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: dotColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: TextField(
                          controller: option.controller,
                          style: AttendanceTokens.textStyle(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AttendanceTokens.textPrimary,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              vertical: 6.h,
                            ),
                            hintText: appL10n.attendance_optionHint,
                            hintStyle: AttendanceTokens.textStyle(
                              size: 14,
                              weight: FontWeight.w400,
                              color: AttendanceTokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _toggleOption(index),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: AttendanceTokens.surface,
                            borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusPill,
                            ),
                            border: Border.all(
                              color: isSelected
                                  ? AttendanceTokens.success
                                      .withValues(alpha: 0.35)
                                  : AttendanceTokens.border,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6.w,
                                height: 6.w,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? AttendanceTokens.success
                                      : AttendanceTokens.textSecondary
                                          .withValues(alpha: 0.5),
                                ),
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                isSelected ? 'Selfie on' : 'Selfie off',
                                style: AttendanceTokens.textStyle(
                                  size: 10.5,
                                  weight: FontWeight.w600,
                                  color: isSelected
                                      ? AttendanceTokens.successText
                                      : AttendanceTokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_options.length > 2) ...[
                        SizedBox(width: 6.w),
                        Semantics(
                          button: true,
                          label: 'Remove option',
                          child: InkWell(
                            onTap: () => _removeOption(index),
                            borderRadius: BorderRadius.circular(8.r),
                            child: Padding(
                              padding: EdgeInsets.all(6.w),
                              child: Icon(
                                Icons.delete_outline_rounded,
                                color: AttendanceTokens.danger,
                                size: 18.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          Obx(
                () {
              if (_optionsError.value == null) {
                return const SizedBox.shrink();
              }

              return Padding(
                padding: EdgeInsets.only(bottom: 8.h),
                child: Row(
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      color: AttendanceTokens.danger,
                      size: 14.sp,
                    ),
                    SizedBox(width: 4.w),
                    Expanded(
                      child: Text(
                        _optionsError.value!,
                        style: AttendanceTokens.textStyle(
                          size: 11.5,
                          weight: FontWeight.w500,
                          color: AttendanceTokens.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: 4.h),
          CustomPaint(
            painter: _DashedBorderPainter(
              color: AttendanceTokens.dashedBorder,
              radius: AttendanceTokens.radiusInput,
            ),
            child: InkWell(
              onTap: _addOption,
              borderRadius: BorderRadius.circular(
                AttendanceTokens.radiusInput,
              ),
              child: Container(
                width: double.infinity,
                height: AttendanceTokens.minTouchTarget,
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.add_rounded,
                      color: AttendanceTokens.primary,
                      size: 18.sp,
                    ),
                    SizedBox(width: 6.w),
                    Text(
                      appL10n.attendance_addOption,
                      style: AttendanceTokens.textStyle(
                        size: 13.5,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleSection() {
    return Obx(
          () {
        final isSchedule = _isScheduleMode.value;
        final today = DateUtils.dateOnly(DateTime.now());

        final int selectedPreset = !isSchedule
            ? 0
            : _isCustomPreset.value
                ? 3
                : (_endDate.value.difference(_startDate.value).inDays >= 28
                    ? 2
                    : 1);

        const days = [
          MapEntry(1, ('M', 'Monday')),
          MapEntry(2, ('T', 'Tuesday')),
          MapEntry(3, ('W', 'Wednesday')),
          MapEntry(4, ('T', 'Thursday')),
          MapEntry(5, ('F', 'Friday')),
          MapEntry(6, ('S', 'Saturday')),
          MapEntry(0, ('S', 'Sunday')),
        ];

        return _sheetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(
                step: 2,
                title: 'Schedule',
              ),
              SizedBox(height: 12.h),
              SegmentedPill(
                labels: const ['Today', '7 days', '1 month', 'Custom'],
                selectedIndex: selectedPreset,
                selectedTextColor: AttendanceTokens.primary,
                onSelected: (index) {
                  if (index == 0) {
                    _isScheduleMode.value = false;
                    _isCustomPreset.value = false;
                  } else if (index == 1) {
                    _isScheduleMode.value = true;
                    _isCustomPreset.value = false;
                    _startDate.value = today;
                    _endDate.value =
                        today.add(const Duration(days: 6));
                  } else if (index == 2) {
                    _isScheduleMode.value = true;
                    _isCustomPreset.value = false;
                    _startDate.value = today;
                    _endDate.value =
                        today.add(const Duration(days: 29));
                  } else {
                    _isScheduleMode.value = true;
                    _isCustomPreset.value = true;
                  }
                },
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    child: PickerTile(
                      label: 'Start',
                      value: _startTime.value.format(context),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _startTime.value,
                        );

                        if (picked != null) {
                          _startTime.value = picked;
                        }
                      },
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16.sp,
                      color: AttendanceTokens.textSecondary,
                    ),
                  ),
                  Expanded(
                    child: PickerTile(
                      label: 'End',
                      value: _endTime.value.format(context),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: _endTime.value,
                        );

                        if (picked != null) {
                          _endTime.value = picked;
                        }
                      },
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12.h),
              Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 14.sp,
                    color: AttendanceTokens.primary,
                  ),
                  SizedBox(width: 5.w),
                  Text(
                    _formatOpenDuration(),
                    style: AttendanceTokens.textStyle(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: AttendanceTokens.primary,
                    ),
                  ),
                ],
              ),
              if (isSchedule) ...[
                SizedBox(height: 10.h),
                Row(
                  children: [
                    Expanded(
                      child: PickerTile(
                        label: 'Start date',
                        value: DateFormat('dd MMM yyyy')
                            .format(_startDate.value),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _startDate.value,
                            firstDate: today,
                            lastDate: today.add(
                              const Duration(days: 365),
                            ),
                          );

                          if (picked != null) {
                            _startDate.value = picked;

                            if (_endDate.value.isBefore(picked)) {
                              _endDate.value = picked;
                            }
                          }
                        },
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: PickerTile(
                        label: 'End date',
                        value: DateFormat('dd MMM yyyy')
                            .format(_endDate.value),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _endDate.value
                                .isBefore(_startDate.value)
                                ? _startDate.value
                                : _endDate.value,
                            firstDate: _startDate.value,
                            lastDate: today.add(
                              const Duration(days: 365),
                            ),
                          );

                          if (picked != null) {
                            _endDate.value = picked;
                          }
                        },
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Repeat on',
                      style: AttendanceTokens.textStyle(
                        size: 13,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.textPrimary,
                      ),
                    ),
                    Text(
                      '${_activeDays.length} days a week',
                      style: AttendanceTokens.textStyle(
                        size: 12,
                        weight: FontWeight.w500,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 10.h),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: days.map((entry) {
                    final selected =
                    _activeDays.contains(entry.key);

                    return DayChip(
                      label: entry.value.$1,
                      semanticLabel: entry.value.$2,
                      selected: selected,
                      onTap: () {
                        if (!selected) {
                          if (!_activeDays.contains(entry.key)) {
                            _activeDays.add(entry.key);
                            _activeDays.sort();
                          }
                        } else if (_activeDays.length > 1) {
                          _activeDays.remove(entry.key);
                        }
                      },
                    );
                  }).toList(),
                ),
                SizedBox(height: 12.h),
                Container(
                  padding: EdgeInsets.all(12.w),
                  decoration: BoxDecoration(
                    color: AttendanceTokens.background,
                    borderRadius: BorderRadius.circular(
                      AttendanceTokens.radiusInput,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16.sp,
                        color: AttendanceTokens.primaryTextOnSoft,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          'Auto-posts in group 30 min before Start Time every selected day (separate daily data).',
                          style: AttendanceTokens.textStyle(
                            size: 12,
                            weight: FontWeight.w500,
                            color: AttendanceTokens.textSecondary,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _captureSafeZoneLocation() async {
    _fetchingSafeZoneLoc.value = true;

    try {
      final fix = await AttendanceController.instance
          .prefetchLocation(forceRefresh: true);

      if (fix != null) {
        _safeZoneLat.value = fix.position.latitude;
        _safeZoneLng.value = fix.position.longitude;
        _safeZoneName.value = fix.placeName ??
            '${fix.position.latitude.toStringAsFixed(5)}, '
                '${fix.position.longitude.toStringAsFixed(5)}';
      }
    } finally {
      _fetchingSafeZoneLoc.value = false;
    }
  }

  Future<void> _unlockSafeZone() async {
    final status = widget.subscriptionStatus;

    if (status == null || !mounted) return;

    try {
      final plansResult = await AttendanceSubscriptionRepo.getPlans();
      final plans = plansResult.plans;

      if (!mounted) return;

      final matchingPlans = plans
          .where(
            (plan) =>
        plan.id == status.planId &&
            plan.safeZoneAddonEnabled,
      )
          .toList();

      final fallbackPlans = plans
          .where((plan) => plan.safeZoneAddonEnabled)
          .toList();

      final plan = matchingPlans.isNotEmpty
          ? matchingPlans.first
          : (fallbackPlans.isNotEmpty ? fallbackPlans.first : null);

      if (plan == null) {
        _showError(
          'Safe Zone Unavailable',
          'No Safe Zone add-on plan is currently available.',
        );
        return;
      }

      final unlocked = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AttendanceOrderSummaryScreen(
            plan: plan,
            purchasedSeats:
            status.purchasedSeats > 0 ? status.purchasedSeats : 1,
            groupId: widget.groupId,
            subscriptionId: status.subscriptionId,
            orderPurpose: 'topup_safezone',
          ),
        ),
      );

      if (unlocked == true && mounted) {
        Navigator.pop(context);
      }
    } catch (error) {
      if (mounted) {
        _showError(
          'Unable to Open Upgrade',
          error.toString(),
        );
      }
    }
  }

  Widget _buildSettingsCard() {
    final hasSafeZone =
        widget.subscriptionStatus?.hasSafeZone == true;

    final canTopupSafeZone = !hasSafeZone &&
        widget.subscriptionStatus?.hasActiveSubscription == true &&
        widget.subscriptionStatus?.accessType == 'subscription';

    const radii = [100, 250, 500, 1000, 2000];

    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            step: 4,
            title: 'Settings',
          ),
          SizedBox(height: 12.h),
          Obx(
                () {
              final enabled = _safeZoneEnabled.value;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SettingToggleRow(
                    icon: Icons.location_on_outlined,
                    iconColor: AttendanceTokens.success,
                    iconBgColor: AttendanceTokens.successSoft,
                    title: 'Safe Zone check',
                    subtitle: hasSafeZone
                        ? 'Present only inside the geofence'
                        : 'Optional add-on — upgrade plan to unlock',
                    value: hasSafeZone && enabled,
                    onChanged: hasSafeZone
                        ? (value) {
                      _safeZoneEnabled.value = value;

                      if (value &&
                          _safeZoneLat.value == null) {
                        _captureSafeZoneLocation();
                      }
                    }
                        : null,
                  ),

                  if (canTopupSafeZone) ...[
                    SizedBox(height: 10.h),
                    SizedBox(
                      width: double.infinity,
                      height: AttendanceTokens.minTouchTarget,
                      child: OutlinedButton.icon(
                        onPressed: _unlockSafeZone,
                        icon: Icon(
                          Icons.add_moderator_outlined,
                          size: 16.sp,
                          color: AttendanceTokens.primary,
                        ),
                        label: Text(
                          'Unlock Safe Zone Add-On',
                          style: AttendanceTokens.textStyle(
                            size: 13,
                            weight: FontWeight.w600,
                            color: AttendanceTokens.primary,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AttendanceTokens.primary,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusInput,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],

                  if (hasSafeZone && enabled) ...[
                    SizedBox(height: 12.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: AttendanceTokens.inputFill,
                        borderRadius: BorderRadius.circular(
                          AttendanceTokens.radiusInput,
                        ),
                        border: Border.all(
                          color: AttendanceTokens.border,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36.w,
                            height: 36.w,
                            decoration: BoxDecoration(
                              color: _safeZoneLat.value != null
                                  ? AttendanceTokens.successSoft
                                  : AttendanceTokens.primarySoft,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Icon(
                              Icons.place_outlined,
                              size: 18.sp,
                              color: _safeZoneLat.value != null
                                  ? AttendanceTokens.success
                                  : AttendanceTokens.primary,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Selected Safe Zone',
                                  style: AttendanceTokens.textStyle(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color:
                                    AttendanceTokens.textSecondary,
                                  ),
                                ),
                                SizedBox(height: 2.h),
                                Text(
                                  _safeZoneName.value ??
                                      'No location captured yet',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AttendanceTokens.textStyle(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color:
                                    AttendanceTokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AttendanceTokens.primarySoft,
                              borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusPill,
                              ),
                            ),
                            child: Text(
                              _safeZoneRadiusMeters.value >= 1000
                                  ? '${_safeZoneRadiusMeters.value ~/ 1000} km'
                                  : '${_safeZoneRadiusMeters.value}m',
                              style: AttendanceTokens.textStyle(
                                size: 11,
                                weight: FontWeight.w700,
                                color:
                                AttendanceTokens.primaryTextOnSoft,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height:
                            AttendanceTokens.minTouchTarget,
                            child: OutlinedButton.icon(
                              onPressed:
                              _fetchingSafeZoneLoc.value
                                  ? null
                                  : _captureSafeZoneLocation,
                              style: OutlinedButton.styleFrom(
                                backgroundColor:
                                AttendanceTokens.surface,
                                foregroundColor:
                                AttendanceTokens.primary,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                ),
                                side: const BorderSide(
                                  color: AttendanceTokens.border,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AttendanceTokens.radiusInput,
                                  ),
                                ),
                              ),
                              icon: _fetchingSafeZoneLoc.value
                                  ? SizedBox(
                                width: 14.w,
                                height: 14.w,
                                child:
                                const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color:
                                  AttendanceTokens.primary,
                                ),
                              )
                                  : Icon(
                                Icons.my_location_rounded,
                                size: 16.sp,
                              ),
                              label: Text(
                                _fetchingSafeZoneLoc.value
                                    ? 'Fetching...'
                                    : 'Use Current',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AttendanceTokens.textStyle(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: AttendanceTokens.primary,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 10.w),
                        Expanded(
                          child: SizedBox(
                            height:
                            AttendanceTokens.minTouchTarget,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                final result = await Navigator.of(context)
                                    .push<AttendanceSafeZonePickResult>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AttendanceSafeZonePickerScreen(
                                          initialLat: _safeZoneLat.value,
                                          initialLng: _safeZoneLng.value,
                                          initialName: _safeZoneName.value,
                                          initialRadiusMeters:
                                          _safeZoneRadiusMeters.value,
                                        ),
                                  ),
                                );

                                if (result != null) {
                                  _safeZoneLat.value = result.lat;
                                  _safeZoneLng.value = result.lng;
                                  _safeZoneName.value = result.name;
                                  _safeZoneRadiusMeters.value =
                                      result.radiusMeters;
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                AttendanceTokens.primary,
                                foregroundColor:
                                AttendanceTokens.surface,
                                padding: EdgeInsets.symmetric(
                                  horizontal: 8.w,
                                ),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AttendanceTokens.radiusInput,
                                  ),
                                ),
                              ),
                              icon: Icon(
                                Icons.map_outlined,
                                size: 16.sp,
                              ),
                              label: Text(
                                'Search on Map',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AttendanceTokens.textStyle(
                                  size: 12.5,
                                  weight: FontWeight.w600,
                                  color: AttendanceTokens.surface,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Text(
                      'Allowed Radius',
                      style: AttendanceTokens.textStyle(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AttendanceTokens.textSecondary,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      children: radii.asMap().entries.map((entry) {
                        final index = entry.key;
                        final radius = entry.value;

                        final selected =
                            _safeZoneRadiusMeters.value == radius;

                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              right: index < radii.length - 1
                                  ? 6.w
                                  : 0,
                            ),
                            child: GestureDetector(
                              onTap: () {
                                _safeZoneRadiusMeters.value = radius;
                              },
                              child: AnimatedContainer(
                                duration: const Duration(
                                  milliseconds: 150,
                                ),
                                height: 36.h,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AttendanceTokens.primarySoft
                                      : AttendanceTokens.inputFill,
                                  borderRadius:
                                  BorderRadius.circular(10.r),
                                  border: Border.all(
                                    color: selected
                                        ? AttendanceTokens.primary
                                        : AttendanceTokens.border,
                                    width: selected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Text(
                                  radius >= 1000
                                      ? '${radius ~/ 1000} km'
                                      : '${radius}m',
                                  style: AttendanceTokens.textStyle(
                                    size: 12,
                                    weight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: selected
                                        ? AttendanceTokens.primaryTextOnSoft
                                        : AttendanceTokens.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              );
            },
          ),

          Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: const Divider(
              height: 1,
              color: AttendanceTokens.divider,
            ),
          ),

          Obx(
                () => SettingToggleRow(
              icon: Icons.refresh_rounded,
              iconColor: AttendanceTokens.primary,
              iconBgColor: AttendanceTokens.primarySoft,
              title: appL10n.attendance_allowChange,
              subtitle: appL10n.attendance_allowChangeSubtitle,
              value: _allowVoteChange.value,
              onChanged: (value) {
                _allowVoteChange.value = value;
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  const _DashedBorderPainter({
    required this.color,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final roundedRectangle = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );

    final path = Path()..addRRect(roundedRectangle);

    const dashWidth = 6.0;
    const dashSpace = 4.0;

    for (final metric in path.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(
          0.0,
          metric.length,
        );

        canvas.drawPath(
          metric.extractPath(distance, next),
          paint,
        );

        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius;
  }
}