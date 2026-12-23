import 'dart:async';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/usage_history_repo.dart';
import 'package:fgtracker/app/Model/usage_history_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class UsageHistoryController extends GetxController
    with WidgetsBindingObserver {
  UsageHistoryController({
    int groupId = 0,
    int childId = 0,
    String? deviceId,
    this.enableLiveUpdates = false,
  })  : _groupId = groupId,
        _childId = childId,
        _deviceId = _normalizeDeviceId(deviceId);

  int _groupId;
  int _childId;
  String? _deviceId;
  final bool enableLiveUpdates;

  final loading = false.obs;
  final requestingRefresh = false.obs;
  final responseError = ''.obs;
  final refreshMessage = ''.obs;
  final liveConnected = false.obs;
  final isWeekly = false.obs;
  final selectedDate = _today().obs;
  final dayReport = Rxn<UsageDayReport>();
  final weekReport = Rxn<UsageWeekReport>();

  bool _followToday = true;
  int _requestId = 0;
  int _refreshRequestId = 0;
  io.Socket? _socket;
  Timer? _socketDebounce;

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String? _normalizeDeviceId(String? deviceId) {
    final trimmed = deviceId?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime _today() => _dayOnly(DateTime.now());

  static DateTime _fridayOf(DateTime d) {
    final day = _dayOnly(d);
    return DateTime(
      day.year,
      day.month,
      day.day - ((day.weekday - DateTime.friday + 7) % 7),
    );
  }

  static String _formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  bool get isToday => _dayOnly(selectedDate.value) == _today();

  bool get validTarget => _groupId > 0 && _childId > 0;

  int? get lastSyncedAt => isWeekly.value
      ? weekReport.value?.lastSyncedAt
      : dayReport.value?.lastSyncedAt;

  String get dateLabel {
    String short(DateTime d) => '${d.day} ${_months[d.month - 1]}';
    final d = _dayOnly(selectedDate.value);
    final today = _today();

    if (isWeekly.value) {
      final start = _fridayOf(d);
      final end = DateTime(start.year, start.month, start.day + 6);
      final prefix = start == _fridayOf(today) ? 'This Week' : 'Week';
      return '$prefix (${short(start)} - ${short(end)} ${end.year})';
    }

    final label = '${short(d)} ${d.year}';
    if (d == today) return 'Today, $label';
    if (d == DateTime(today.year, today.month, today.day - 1)) {
      return 'Yesterday, $label';
    }
    return label;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    if (enableLiveUpdates) {
      _connectSocket();
    }
    checkAndLoad();
  }

  @override
  void onClose() {
    ++_requestId;
    ++_refreshRequestId;
    WidgetsBinding.instance.removeObserver(this);
    _socketDebounce?.cancel();
    _socketDebounce = null;
    _disposeSocket();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (enableLiveUpdates && validTarget && _socket == null) {
        _connectSocket();
      }
      refresh();
    }
  }

  void selectChild({
    required int groupId,
    required int childId,
    String? deviceId,
  }) {
    final normalizedDeviceId = _normalizeDeviceId(deviceId);
    if (groupId == _groupId &&
        childId == _childId &&
        normalizedDeviceId == _deviceId) {
      return;
    }

    ++_requestId;
    ++_refreshRequestId;
    _groupId = groupId;
    _childId = childId;
    _deviceId = normalizedDeviceId;

    selectedDate.value = _today();
    _followToday = true;
    dayReport.value = null;
    weekReport.value = null;
    responseError.value = '';
    refreshMessage.value = '';
    requestingRefresh.value = false;

    _socketDebounce?.cancel();
    _socketDebounce = null;
    _disposeSocket();
    if (enableLiveUpdates) {
      _connectSocket();
    }
    checkAndLoad();
  }

  Future<void> refresh() {
    if (_followToday) {
      selectedDate.value = _today();
    }
    return checkAndLoad();
  }

  Future<void> checkAndLoad() async {
    final request = ++_requestId;
    if (!validTarget) {
      loading.value = false;
      dayReport.value = null;
      weekReport.value = null;
      responseError.value = 'Select a child and group first.';
      return;
    }

    final group = _groupId;
    final child = _childId;
    final device = _deviceId;
    final weekly = isWeekly.value;
    final selected = _dayOnly(selectedDate.value);

    loading.value = true;
    responseError.value = '';

    try {
      if (weekly) {
        final result = await UsageHistoryRepo.getWeekly(
          groupId: group,
          childId: child,
          weekStart: _formatDate(_fridayOf(selected)),
          deviceId: device,
        );
        if (!isClosed && request == _requestId) {
          weekReport.value = result;
        }
      } else {
        final result = await UsageHistoryRepo.getDaily(
          groupId: group,
          childId: child,
          date: _formatDate(selected),
          deviceId: device,
        );
        if (!isClosed && request == _requestId) {
          dayReport.value = result;
        }
      }
    } on FormatException catch (e) {
      if (!isClosed && request == _requestId) {
        responseError.value = e.message.isNotEmpty
            ? e.message
            : 'Unable to load usage. Please try again.';
      }
    } catch (_) {
      if (!isClosed && request == _requestId) {
        responseError.value = 'Unable to load usage. Please try again.';
      }
    } finally {
      if (!isClosed && request == _requestId) {
        loading.value = false;
      }
    }
  }

  Future<void> requestChildSync() async {
    if (!validTarget || requestingRefresh.value) return;

    final refreshRequest = ++_refreshRequestId;
    final group = _groupId;
    final child = _childId;
    final device = _deviceId;

    requestingRefresh.value = true;
    refreshMessage.value = '';

    try {
      await UsageHistoryRepo.requestRefresh(
        groupId: group,
        childId: child,
        deviceId: device,
      );
      if (!isClosed && refreshRequest == _refreshRequestId) {
        refreshMessage.value =
            'Refresh requested. The child device may take time to sync.';
        await checkAndLoad();
      }
    } on FormatException catch (e) {
      if (!isClosed && refreshRequest == _refreshRequestId) {
        refreshMessage.value = e.message.isNotEmpty
            ? e.message
            : 'Could not request a refresh. Please try again.';
      }
    } catch (_) {
      if (!isClosed && refreshRequest == _refreshRequestId) {
        refreshMessage.value = 'Could not request a refresh. Please try again.';
      }
    } finally {
      if (!isClosed && refreshRequest == _refreshRequestId) {
        requestingRefresh.value = false;
      }
    }
  }

  void setDaily() => _setMode(false);
  void setWeekly() => _setMode(true);

  void _setMode(bool weekly) {
    if (isWeekly.value == weekly) return;
    isWeekly.value = weekly;
    dayReport.value = null;
    weekReport.value = null;
    checkAndLoad();
  }

  void nextDay() => _shift(isWeekly.value ? 7 : 1);
  void prevDay() => _shift(isWeekly.value ? -7 : -1);

  void _shift(int days) {
    final d = _dayOnly(selectedDate.value);
    final today = _today();
    var next = DateTime(d.year, d.month, d.day + days);

    if (next.isAfter(today)) {
      if (isWeekly.value && _fridayOf(next) == _fridayOf(today)) {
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

  void _connectSocket() {
    _disposeSocket();
    if (!validTarget) return;

    String token = '';
    try {
      token = Global.storageServices.getaccesstoken()?.toString().trim() ?? '';
    } catch (_) {}
    if (token.isEmpty || token == 'null') return;

    final baseSocketUrl =
        ConstRes.socketUrl.toString().trim().replaceAll(RegExp(r'/+$'), '');
    if (baseSocketUrl.isEmpty) return;

    final group = _groupId;
    final child = _childId;
    final device = _deviceId;

    final socket = io.io(
      '$baseSocketUrl/kidsafe-usage',
      <String, dynamic>{
        'transports': ['websocket'],
        'autoConnect': false,
        'forceNew': true,
        'auth': {'token': token},
      },
    );
    _socket = socket;

    socket.onConnect((_) {
      if (isClosed || !identical(socket, _socket)) return;
      liveConnected.value = true;
      socket.emit('kidsafe:join', {'groupId': group});
    });

    socket.onDisconnect((_) {
      if (!isClosed && identical(socket, _socket)) {
        liveConnected.value = false;
      }
    });

    socket.onConnectError((_) {
      if (!isClosed && identical(socket, _socket)) {
        liveConnected.value = false;
      }
    });

    socket.on('kidsafe:usage_updated', (dynamic payload) {
      if (isClosed || !identical(socket, _socket) || payload is! Map) return;
      if (payload['childId']?.toString() != child.toString()) return;

      final changedGroupId = payload['groupId']?.toString();
      if (changedGroupId != null &&
          changedGroupId.isNotEmpty &&
          changedGroupId != group.toString()) {
        return;
      }

      final changedDeviceId =
          _normalizeDeviceId(payload['deviceId']?.toString());
      if (device != null &&
          changedDeviceId != null &&
          changedDeviceId != device) {
        return;
      }

      final changedDate = payload['date']?.toString();
      if (!isWeekly.value &&
          changedDate != null &&
          changedDate.isNotEmpty &&
          changedDate != _formatDate(selectedDate.value)) {
        return;
      }

      _socketDebounce?.cancel();
      _socketDebounce = Timer(const Duration(milliseconds: 400), () {
        if (!isClosed && identical(socket, _socket)) {
          checkAndLoad();
        }
      });
    });

    socket.connect();
  }

  void _disposeSocket() {
    final s = _socket;
    _socket = null;
    liveConnected.value = false;
    s?.dispose();
  }
}
