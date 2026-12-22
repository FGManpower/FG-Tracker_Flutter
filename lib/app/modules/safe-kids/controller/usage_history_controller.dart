import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/usage_local_services.dart';

class UsageHistoryController extends GetxController
    with WidgetsBindingObserver {
  final UsageLocalService _service = UsageLocalService.instance;

  final loading = false.obs;
  final permissionNeeded = false.obs;
  final responseError = "".obs;

  final isWeekly = false.obs;
  final selectedDate = _today().obs;
  final dayReport = Rxn<UsageDayReport>();
  final weekReport = Rxn<UsageWeekReport>();

  bool _followToday = true;

  int _requestId = 0;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  bool get isToday => selectedDate.value == _today();

  String get dateLabel {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    String short(DateTime x) => '${x.day} ${months[x.month - 1]}';

    final d = selectedDate.value;
    if (isWeekly.value) {
      final start = _service.fridayOf(d);
      final end = DateTime(start.year, start.month, start.day + 6);
      final prefix = start == _service.fridayOf(_today()) ? 'This Week' : 'Week';
      return '$prefix (${short(start)} - ${short(end)} ${end.year})';
    }

    final full = '${short(d)} ${d.year}';
    if (isToday) return 'Today, $full';
    final t = _today();
    if (d == DateTime(t.year, t.month, t.day - 1)) return 'Yesterday, $full';
    return full;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    checkAndLoad();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() {
    if (_followToday) selectedDate.value = _today();
    return checkAndLoad();
  }

  Future<void> checkAndLoad() async {
    final id = ++_requestId;
    try {
      loading.value = true;
      responseError.value = "";

      final granted = await _service.hasPermission();
      if (id != _requestId) return;
      permissionNeeded.value = !granted;
      if (!granted) return;

      if (isWeekly.value) {
        final report = await _service.getWeekReport(selectedDate.value);
        if (id == _requestId) weekReport.value = report;
      } else {
        final report = await _service.getDayReport(selectedDate.value);
        if (id == _requestId) dayReport.value = report;
      }
    } catch (e) {
      if (id == _requestId) responseError.value = e.toString();
      debugPrint('[UsageHistory] load error: $e');
    } finally {
      if (id == _requestId) loading.value = false;
    }
  }

  Future<void> openUsageSettings() => _service.openUsageSettings();

  void setDaily() => _setMode(false);

  void setWeekly() => _setMode(true);

  void _setMode(bool weekly) {
    if (isWeekly.value == weekly) return;
    isWeekly.value = weekly;
    checkAndLoad();
  }

  void nextDay() => _shift(isWeekly.value ? 7 : 1);

  void prevDay() => _shift(isWeekly.value ? -7 : -1);

  void _shift(int days) {
    final d = selectedDate.value;
    var next = DateTime(d.year, d.month, d.day + days);
    final today = _today();

    if (next.isAfter(today)) {
      if (isWeekly.value &&
          _service.fridayOf(next) == _service.fridayOf(today)) {
        next = today;
      } else {
        return;
      }
    }

    selectedDate.value = next;
    _followToday = next == today;
    dayReport.value = null;
    weekReport.value = null;
    checkAndLoad();
  }
}