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
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  try {
    status = await AttendanceSubscriptionRepo.getSubscriptionStatus(groupId);
  } catch (_) {
    // If status check fails, allow sheet to open; backend still enforces gate.
  } finally {
    if (ctx.mounted && Navigator.of(ctx, rootNavigator: true).canPop()) {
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

  /// Receives the create response (attendanceId, messageId, ...) so the chat
  /// can show the attendance card immediately.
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

  /// Attendance is always for today: the date is fixed (not editable) and is
  /// re-read on submit, so a sheet left open past midnight uses the new day.
  final Rx<DateTime> _selectedDate = DateUtils.dateOnly(DateTime.now()).obs;

  // Multi-day / Monthly Schedule fields
  final RxBool _isScheduleMode = false.obs;
  final Rx<DateTime> _startDate = DateUtils.dateOnly(DateTime.now()).obs;
  final Rx<DateTime> _endDate =
      DateUtils.dateOnly(DateTime.now().add(const Duration(days: 6))).obs;
  final Rx<TimeOfDay> _startTime =
      const TimeOfDay(hour: 9, minute: 30).obs;
  final Rx<TimeOfDay> _endTime =
      const TimeOfDay(hour: 18, minute: 30).obs;
  final RxList<int> _activeDays = <int>[0, 1, 2, 3, 4, 5, 6].obs;

  // Safe Zone Geofence Add-On fields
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

  /// Option that requires a live photo (-1 = none). Defaults to "Present".
  final RxInt _selectedOptionIndex = 0.obs;
  final RxBool _allowVoteChange = true.obs;

  void _toggleOption(int index) {
    if (_selectedOptionIndex.value == index) {
      _selectedOptionIndex.value = -1;
    } else {
      _selectedOptionIndex.value = index;
    }
  }

  // Validation States
  final RxnString _questionError = RxnString();
  final RxnString _optionsError = RxnString();
  final RxBool _isSubmitting = false.obs;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startTime.value = TimeOfDay(hour: now.hour, minute: now.minute);
    final oneHourLater = now.add(const Duration(hours: 1));
    if (oneHourLater.day == now.day) {
      _endTime.value =
          TimeOfDay(hour: oneHourLater.hour, minute: oneHourLater.minute);
    } else {
      _endTime.value = const TimeOfDay(hour: 23, minute: 59);
    }

    _questionController =
        TextEditingController(text: "Will you be available today?");
    _questionLength.value = _questionController.text.length;

    _questionController.addListener(() {
      _questionLength.value = _questionController.text.length;
      if (_questionError.value != null &&
          _questionController.text.trim().length >= 3) {
        _questionError.value = null;
      }
    });

    for (final opt in _options) {
      opt.controller.addListener(_onOptionChanged);
    }
  }

  void _onOptionChanged() {
    if (_optionsError.value != null) {
      final allFilled =
      _options.every((o) => o.controller.text.trim().isNotEmpty);
      if (allFilled) {
        _optionsError.value = null;
      }
    }
  }

  @override
  void dispose() {
    _questionController.dispose();
    for (final opt in _options) {
      opt.controller.removeListener(_onOptionChanged);
      opt.controller.dispose();
    }
    super.dispose();
  }

  String get _formattedDate {
    return appDateFormat("dd MMM yyyy, EEE").format(_selectedDate.value);
  }

  void _addOption() {
    if (_options.length >= _maxOptions) {
      Get.snackbar(
        appL10n.attendance_limitReached,
        appL10n.attendance_maxOptions(_maxOptions),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFF1F5F9),
        colorText: const Color(0xFF0F172A),
      );
      return;
    }
    final newIdx = _options.length + 1;
    final opt = AttendanceOptionItem(index: newIdx, text: "");
    opt.controller.addListener(_onOptionChanged);
    _options.add(opt);
  }

  void _removeOption(int index) {
    if (_options.length > 2) {
      final removed = _options.removeAt(index);
      removed.controller.removeListener(_onOptionChanged);
      removed.controller.dispose();
      final photoIdx = _selectedOptionIndex.value;
      if (photoIdx == index) {
        _selectedOptionIndex.value = -1;
      } else if (photoIdx > index) {
        _selectedOptionIndex.value = photoIdx - 1;
      }
      _onOptionChanged();
    }
  }

  bool _validateForm() {
    bool isValid = true;

    // 1. Question validation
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

    // 2. Options validation
    if (_options.length < 2) {
      _optionsError.value = appL10n.attendance_minOptions(2);
      isValid = false;
    } else if (_options.any((o) => o.controller.text.trim().isEmpty)) {
      _optionsError.value = appL10n.attendance_optionLabelRequired;
      isValid = false;
    } else {
      final uniqueSet = <String>{};
      bool hasDuplicate = false;
      for (final opt in _options) {
        final text = opt.controller.text.trim().toLowerCase();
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
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.TOP,
      backgroundColor: const Color(0xFFEF4444),
      colorText: Colors.white,
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      borderRadius: 12.r,
    );
  }

  Future<void> _submit() async {
    rtLog("[ATTENDANCE_DEBUG] submit tapped (groupId=${widget.groupId})");
    if (_isSubmitting.value) return;

    final isValid = _validateForm();
    rtLog("[ATTENDANCE_DEBUG] validation => $isValid "
        "q=${_questionError.value} opt=${_optionsError.value}");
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
      _showError(appL10n.attendance_failed, appL10n.attendance_invalidGroup);
      return;
    }

    final options = _options.map((o) => o.controller.text.trim()).toList();
    final photoIdx = _selectedOptionIndex.value;
    final photoOption =
        photoIdx >= 0 && photoIdx < options.length ? options[photoIdx] : null;
    _selectedDate.value = DateUtils.dateOnly(DateTime.now());
    final date = _selectedDate.value;
    String fmtTime(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    final startMins = _startTime.value.hour * 60 + _startTime.value.minute;
    final endMins = _endTime.value.hour * 60 + _endTime.value.minute;
    if (endMins <= startMins) {
      _showError('Invalid Time', 'End Time must be after Start Time.');
      return;
    }

    final now = DateTime.now();
    final startDt = DateTime(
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
      if (startDt.isAfter(now)) {
        _showError(
          'Invalid Start Time',
          'Start Time for today must be less than or equal to the current time.',
        );
        return;
      }
      if (endMins <= startMins) {
        _showError('Invalid Time', 'End Time must be after Start Time.');
        return;
      }
      if (!deadline.isAfter(now)) {
        _showError('Invalid End Time', 'End Time for today must be in the future.');
        return;
      }
    } else {
      if (_startDate.value.isBefore(date)) {
        _showError('Invalid Date', 'Start Date cannot be in the past.');
        return;
      }
      if (_endDate.value.isBefore(_startDate.value)) {
        _showError('Invalid Date', 'End Date must be on or after Start Date.');
        return;
      }
      if (endMins <= startMins) {
        _showError('Invalid Time', 'End Time must be after Start Time.');
        return;
      }
      if (DateUtils.isSameDay(_startDate.value, date) && !deadline.isAfter(now)) {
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
          (_safeZoneLat.value == null || _safeZoneLng.value == null)) {
        _isSubmitting.value = false;
        _showError(
          'Safe Zone Location Required',
          'Please fetch or set your Safe Zone location before creating.',
        );
        return;
      }

      if (_isScheduleMode.value) {
        String fmtDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

        final res = await AttendanceRepo.createSchedule(
          groupId: widget.groupId,
          title: 'Daily Attendance',
          description: _questionController.text.trim(),
          options: options
              .asMap()
              .entries
              .map((e) => {'label': e.value, 'order': e.key + 1})
              .toList(),
          photoRequiredOptionLabel: photoOption,
          allowVoteChange: _allowVoteChange.value,
          startDate: fmtDate(_startDate.value),
          endDate: fmtDate(_endDate.value),
          startTime: fmtTime(_startTime.value),
          endTime: fmtTime(_endTime.value),
          notifyBeforeMinutes: 30,
          activeDays: _activeDays.toList(),
          safeZoneEnabled: _safeZoneEnabled.value,
          safeZoneName: _safeZoneName.value,
          safeZoneLat: _safeZoneLat.value,
          safeZoneLng: _safeZoneLng.value,
          safeZoneRadiusMeters: _safeZoneRadiusMeters.value,
        );
        if (res['status'] != true) {
          throw res['message']?.toString() ?? 'Failed to create schedule';
        }
        final imm = res['data']?['immediatePoll'];
        if (imm is Map) {
          widget.onCreated?.call(Map<String, dynamic>.from(imm));
        }
        if (!mounted) return;
        Navigator.pop(context);
        Get.snackbar(
          'Schedule Created',
          'Attendance will auto-post 30 min before ${_startTime.value.format(context)} daily.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF5A3EFE),
          colorText: Colors.white,
          margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
          borderRadius: 12.r,
        );
        return;
      }

      rtLog("[ATTENDANCE_DEBUG] request sent: groupId=${widget.groupId} "
          "date=$date photoOption=$photoOption deadline=$deadline");
      final data = await AttendanceController.instance.createPoll(
        groupId: widget.groupId,
        title: "Attendance • ${DateFormat("dd MMM").format(date)}",
        description: _questionController.text.trim(),
        eventDate: date,
        eventTime: fmtTime(_startTime.value),
        startTime: fmtTime(_startTime.value),
        endTime: fmtTime(_endTime.value),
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
      rtLog("[ATTENDANCE_DEBUG] message added to chat (messageId=${data["messageId"]})");

      if (!mounted) return;
      Navigator.pop(context);
      rtLog("[ATTENDANCE_DEBUG] sheet closed");

      Get.snackbar(
        appL10n.attendance_created,
        appL10n.attendance_sentToGroup,
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF5A3EFE),
        colorText: Colors.white,
        margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        borderRadius: 12.r,
      );
    } catch (e, st) {
      rtLog("[ATTENDANCE_DEBUG] create failed: $e\n$st");
      _showError(appL10n.attendance_failed, e.toString());
    } finally {
      if (mounted) _isSubmitting.value = false;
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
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
          // ── White Top Header + Plan Banner ──
          Container(
            decoration: BoxDecoration(
              color: AttendanceTokens.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
              border: const Border(
                bottom: BorderSide(color: AttendanceTokens.divider, width: 1),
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
                      borderRadius:
                          BorderRadius.circular(AttendanceTokens.radiusPill),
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
                        label: 'Attendance history',
                        child: Tooltip(
                          message: 'Attendance history',
                          child: InkWell(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => AttendanceHistoryScreen(
                                    groupId: widget.groupId,
                                    isAdmin: true,
                                  ),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusPill),
                            child: Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: const BoxDecoration(
                                color: AttendanceTokens.primarySoft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.history_rounded,
                                color: AttendanceTokens.primary,
                                size: 20.sp,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Semantics(
                        button: true,
                        label: 'Close',
                        child: Tooltip(
                          message: 'Close',
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(
                                AttendanceTokens.radiusPill),
                            child: Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: const BoxDecoration(
                                color: AttendanceTokens.background,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.close_rounded,
                                color: AttendanceTokens.textPrimary,
                                size: 20.sp,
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
                        borderRadius:
                            BorderRadius.circular(AttendanceTokens.radiusInput),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.subscriptionStatus!.accessType == 'trial'
                                ? Icons.star_outline_rounded
                                : Icons.star_outline_rounded,
                            size: 18.sp,
                            color: AttendanceTokens.primaryTextOnSoft,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              widget.subscriptionStatus!.accessType == 'trial'
                                  ? '7-Day Free Trial · ${widget.subscriptionStatus!.daysRemaining}d left'
                                  : '${widget.subscriptionStatus!.planName ?? 'Active Plan'} · ${widget.subscriptionStatus!.seatsUsed}/${widget.subscriptionStatus!.purchasedSeats} seats · ${widget.subscriptionStatus!.daysRemaining}d left',
                              style: AttendanceTokens.textStyle(
                                size: 12.5,
                                weight: FontWeight.w600,
                                color: AttendanceTokens.primaryTextOnSoft,
                              ),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              minimumSize: Size(44.w, 32.h),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                                          .subscriptionStatus!.groupMemberCount,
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
                                          .subscriptionStatus!.subscriptionId,
                                      purchasedSeats: widget
                                          .subscriptionStatus!.purchasedSeats,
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
                SizedBox(height: 14.h),
              ],
            ),
          ),

          // ── Scrollable Body ──
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(AttendanceTokens.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildQuestionSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildPollSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildScheduleSection(),
                  SizedBox(height: AttendanceTokens.cardGap),
                  _buildSettingsCard(),
                  SizedBox(height: 8.h),
                ],
              ),
            ),
          ),

          // ── Sticky Footer ──
          Container(
            decoration: const BoxDecoration(
              color: AttendanceTokens.surface,
              border: Border(
                top: BorderSide(color: AttendanceTokens.divider, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AttendanceTokens.screenPadding,
                  12.h,
                  AttendanceTokens.screenPadding,
                  14.h,
                ),
                child: SizedBox(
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
                              AttendanceTokens.radiusButton),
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sheetCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(AttendanceTokens.cardPadding),
      decoration: BoxDecoration(
        color: AttendanceTokens.surface,
        borderRadius: BorderRadius.circular(AttendanceTokens.radiusSheetCard),
        border: Border.all(color: AttendanceTokens.border, width: 1),
      ),
      child: child,
    );
  }

  Widget _buildQuestionSection() {
    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  appL10n.attendance_questionLabel,
                  style: AttendanceTokens.textStyle(
                    size: 12,
                    weight: FontWeight.w600,
                    color: AttendanceTokens.textSecondary,
                  ),
                ),
              ),
              Obx(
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
            ],
          ),
          SizedBox(height: 6.h),
          Obx(() {
            final hasError = _questionError.value != null;
            return Container(
              constraints: BoxConstraints(minHeight: 46.h),
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 4.h),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: AttendanceTokens.inputFill,
                borderRadius: BorderRadius.circular(AttendanceTokens.radiusInput),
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
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) =>
                    null,
                style: AttendanceTokens.textStyle(
                  size: 15,
                  weight: FontWeight.w500,
                  color: AttendanceTokens.textPrimary,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 8.h),
                  hintText: appL10n.attendance_questionHint,
                  hintStyle: AttendanceTokens.textStyle(
                    size: 15,
                    weight: FontWeight.w400,
                    color: AttendanceTokens.textSecondary,
                  ),
                ),
              ),
            );
          }),
          Obx(() {
            if (_questionError.value == null) return const SizedBox.shrink();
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
          }),
          Obx(() {
            if (_isScheduleMode.value) return const SizedBox.shrink();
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
          }),
        ],
      ),
    );
  }

  Widget _buildPollSection() {
    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Answer options',
                  style: AttendanceTokens.textStyle(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AttendanceTokens.textPrimary,
                  ),
                ),
              ),
              Text(
                'Tap dot for selfie check',
                style: AttendanceTokens.textStyle(
                  size: 11.5,
                  weight: FontWeight.w500,
                  color: AttendanceTokens.textSecondary,
                ),
              ),
            ],
          ),
          SizedBox(height: 10.h),
          Obx(
            () => Column(
              children: _options.asMap().entries.map((entry) {
                final index = entry.key;
                final opt = entry.value;
                final hasError = _optionsError.value != null &&
                    opt.controller.text.trim().isEmpty;
                final isSelected = _selectedOptionIndex.value == index;
                final textLower = opt.controller.text.trim().toLowerCase();
                final isPresent = textLower == 'present' || index == 0;
                final isAbsent = textLower == 'absent' ||
                    (index == 1 && textLower != 'present');

                final Color rowBg = isPresent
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
                  margin: EdgeInsets.only(bottom: 8.h),
                  constraints: BoxConstraints(minHeight: 48.h),
                  padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: rowBg,
                    borderRadius:
                        BorderRadius.circular(AttendanceTokens.radiusInput),
                    border: Border.all(
                      color: rowBorder,
                      width: hasError ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        selected: isSelected,
                        label: 'Require selfie for option ${index + 1}',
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
                          controller: opt.controller,
                          style: AttendanceTokens.textStyle(
                            size: 14,
                            weight: FontWeight.w600,
                            color: AttendanceTokens.textPrimary,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 6.h),
                            hintText: appL10n.attendance_optionHint,
                            hintStyle: AttendanceTokens.textStyle(
                              size: 14,
                              weight: FontWeight.w400,
                              color: AttendanceTokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      if (isSelected) ...[
                        GestureDetector(
                          onTap: () => _toggleOption(index),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 8.w,
                              vertical: 4.h,
                            ),
                            decoration: BoxDecoration(
                              color: AttendanceTokens.successSoft,
                              borderRadius: BorderRadius.circular(
                                  AttendanceTokens.radiusPill),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.photo_camera_outlined,
                                  size: 12.sp,
                                  color: AttendanceTokens.successText,
                                ),
                                SizedBox(width: 4.w),
                                Text(
                                  'Selfie',
                                  style: AttendanceTokens.textStyle(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: AttendanceTokens.successText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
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
          Obx(() {
            if (_optionsError.value == null) return const SizedBox.shrink();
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
          }),
          SizedBox(height: 4.h),
          CustomPaint(
            painter: _DashedBorderPainter(
              color: AttendanceTokens.dashedBorder,
              radius: AttendanceTokens.radiusInput,
            ),
            child: InkWell(
              onTap: _addOption,
              borderRadius:
                  BorderRadius.circular(AttendanceTokens.radiusInput),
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
    return Obx(() {
      final isSched = _isScheduleMode.value;
      final today = DateUtils.dateOnly(DateTime.now());
      final int selectedPreset = !isSched
          ? 0
          : (_endDate.value.difference(_startDate.value).inDays >= 28 ? 2 : 1);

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
            Text(
              'Schedule',
              style: AttendanceTokens.textStyle(
                size: 14,
                weight: FontWeight.w700,
                color: AttendanceTokens.textPrimary,
              ),
            ),
            SizedBox(height: 10.h),
            SegmentedPill(
              labels: const ['Today', '7 days', '1 month'],
              selectedIndex: selectedPreset,
              onSelected: (index) {
                if (index == 0) {
                  _isScheduleMode.value = false;
                } else if (index == 1) {
                  _isScheduleMode.value = true;
                  _startDate.value = today;
                  _endDate.value = today.add(const Duration(days: 6));
                } else {
                  _isScheduleMode.value = true;
                  _startDate.value = today;
                  _endDate.value = today.add(const Duration(days: 29));
                }
              },
            ),
            SizedBox(height: 12.h),
            Row(
              children: [
                Expanded(
                  child: PickerTile(
                    label: 'Start time',
                    value: _startTime.value.format(context),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _startTime.value,
                      );
                      if (picked != null) _startTime.value = picked;
                    },
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: PickerTile(
                    label: 'End time',
                    value: _endTime.value.format(context),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _endTime.value,
                      );
                      if (picked != null) _endTime.value = picked;
                    },
                  ),
                ),
              ],
            ),
            if (isSched) ...[
              SizedBox(height: 10.h),
              Row(
                children: [
                  Expanded(
                    child: PickerTile(
                      label: 'Start date',
                      value: DateFormat('dd MMM yyyy').format(_startDate.value),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _startDate.value,
                          firstDate: today,
                          lastDate: today.add(const Duration(days: 365)),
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
                      value: DateFormat('dd MMM yyyy').format(_endDate.value),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _endDate.value.isBefore(_startDate.value)
                              ? _startDate.value
                              : _endDate.value,
                          firstDate: _startDate.value,
                          lastDate: today.add(const Duration(days: 365)),
                        );
                        if (picked != null) _endDate.value = picked;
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
                  final sel = _activeDays.contains(entry.key);
                  return DayChip(
                    label: entry.value.$1,
                    semanticLabel: entry.value.$2,
                    selected: sel,
                    onTap: () {
                      if (!sel) {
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
                  borderRadius:
                      BorderRadius.circular(AttendanceTokens.radiusInput),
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
    });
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
            '${fix.position.latitude.toStringAsFixed(5)}, ${fix.position.longitude.toStringAsFixed(5)}';
      }
    } finally {
      _fetchingSafeZoneLoc.value = false;
    }
  }

  Future<void> _unlockSafeZone() async {
    final status = widget.subscriptionStatus;
    if (status == null || !mounted) return;
    try {
      final plansRes = await AttendanceSubscriptionRepo.getPlans();
      final plans = plansRes.plans;
      if (!mounted) return;
      final match = plans.where((p) => p.id == status.planId && p.safeZoneAddonEnabled).toList();
      final fallback = plans.where((p) => p.safeZoneAddonEnabled).toList();
      final plan = match.isNotEmpty
          ? match.first
          : (fallback.isNotEmpty ? fallback.first : null);
      if (plan == null) {
        _showError('Safe Zone Unavailable', 'No Safe Zone add-on plan is currently available.');
        return;
      }
      final unlocked = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AttendanceOrderSummaryScreen(
            plan: plan,
            purchasedSeats: status.purchasedSeats > 0 ? status.purchasedSeats : 1,
            groupId: widget.groupId,
            subscriptionId: status.subscriptionId,
            orderPurpose: 'topup_safezone',
          ),
        ),
      );
      if (unlocked == true && mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _showError('Unable to Open Upgrade', e.toString());
      }
    }
  }

  Widget _buildSettingsCard() {
    final hasSafeZone = widget.subscriptionStatus?.hasSafeZone == true;
    final canTopupSafeZone = !hasSafeZone &&
        widget.subscriptionStatus?.hasActiveSubscription == true &&
        widget.subscriptionStatus?.accessType == 'subscription';
    const radii = [100, 250, 500, 1000, 2000];

    return _sheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Obx(() {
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
                      ? (v) {
                          _safeZoneEnabled.value = v;
                          if (v && _safeZoneLat.value == null) {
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
                      icon: Icon(Icons.add_moderator_outlined,
                          size: 16.sp, color: AttendanceTokens.primary),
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
                            color: AttendanceTokens.primary, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              AttendanceTokens.radiusInput),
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
                      borderRadius:
                          BorderRadius.circular(AttendanceTokens.radiusInput),
                      border:
                          Border.all(color: AttendanceTokens.border, width: 1.5),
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Selected Safe Zone',
                                style: AttendanceTokens.textStyle(
                                  size: 11,
                                  weight: FontWeight.w600,
                                  color: AttendanceTokens.textSecondary,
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
                                  color: AttendanceTokens.textPrimary,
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
                                AttendanceTokens.radiusPill),
                          ),
                          child: Text(
                            _safeZoneRadiusMeters.value >= 1000
                                ? '${_safeZoneRadiusMeters.value ~/ 1000} km'
                                : '${_safeZoneRadiusMeters.value}m',
                            style: AttendanceTokens.textStyle(
                              size: 11,
                              weight: FontWeight.w700,
                              color: AttendanceTokens.primaryTextOnSoft,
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
                          height: AttendanceTokens.minTouchTarget,
                          child: OutlinedButton.icon(
                            onPressed: _fetchingSafeZoneLoc.value
                                ? null
                                : _captureSafeZoneLocation,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AttendanceTokens.surface,
                              foregroundColor: AttendanceTokens.primary,
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              side: const BorderSide(
                                  color: AttendanceTokens.border, width: 1.5),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AttendanceTokens.radiusInput),
                              ),
                            ),
                            icon: _fetchingSafeZoneLoc.value
                                ? SizedBox(
                                    width: 14.w,
                                    height: 14.w,
                                    child: const CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AttendanceTokens.primary,
                                    ),
                                  )
                                : Icon(Icons.my_location_rounded, size: 16.sp),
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
                          height: AttendanceTokens.minTouchTarget,
                          child: ElevatedButton.icon(
                            onPressed: () async {
                              final res = await Navigator.of(context)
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
                              if (res != null) {
                                _safeZoneLat.value = res.lat;
                                _safeZoneLng.value = res.lng;
                                _safeZoneName.value = res.name;
                                _safeZoneRadiusMeters.value = res.radiusMeters;
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AttendanceTokens.primary,
                              foregroundColor: AttendanceTokens.surface,
                              padding: EdgeInsets.symmetric(horizontal: 8.w),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                    AttendanceTokens.radiusInput),
                              ),
                            ),
                            icon: Icon(Icons.map_outlined, size: 16.sp),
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
                      final i = entry.key;
                      final r = entry.value;
                      final sel = _safeZoneRadiusMeters.value == r;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: i < radii.length - 1 ? 6.w : 0),
                          child: GestureDetector(
                            onTap: () => _safeZoneRadiusMeters.value = r,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              height: 36.h,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: sel
                                    ? AttendanceTokens.primarySoft
                                    : AttendanceTokens.inputFill,
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: sel
                                      ? AttendanceTokens.primary
                                      : AttendanceTokens.border,
                                  width: sel ? 1.5 : 1.0,
                                ),
                              ),
                              child: Text(
                                r >= 1000 ? '${r ~/ 1000} km' : '${r}m',
                                style: AttendanceTokens.textStyle(
                                  size: 12,
                                  weight: sel ? FontWeight.w700 : FontWeight.w500,
                                  color: sel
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
          }),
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
              onChanged: (v) => _allowVoteChange.value = v,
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

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}
