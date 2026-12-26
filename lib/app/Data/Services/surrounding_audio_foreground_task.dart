import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'dart:async';
import 'dart:math';
@pragma('vm:entry-point')
void surroundingAudioTaskCallback() {
  FlutterForegroundTask.setTaskHandler(
    _SurroundingAudioTaskHandler(),
  );
}

class _SurroundingAudioTaskHandler extends TaskHandler {
  String? _sessionId;
  String? _sessionToken;
  bool _stopRequested = false;
  DateTime _lastContact = DateTime.now();

  @override
  Future<void> onStart(
      DateTime timestamp,
      TaskStarter starter,
      ) async {
    _lastContact = DateTime.now();

    if (starter == TaskStarter.system) {
      await FlutterForegroundTask.stopService();
      return;
    }

    _sendEvent('service_started');
  }

  @override
  void onReceiveData(Object data) {
    if (data is! Map) return;

    if (data['feature'] != 'surrounding_audio') return;

    final sessionId = data['sessionId'];
    final sessionToken = data['sessionToken'];

    if (sessionId is! String || sessionId.isEmpty) return;
    if (sessionToken is! String || sessionToken.isEmpty) return;

    if (data['event'] == 'bind_session') {
      if (_stopRequested) return;

      if (_sessionId != null &&
          (_sessionId != sessionId ||
              _sessionToken != sessionToken)) {
        return;
      }

      _sessionId = sessionId;
      _sessionToken = sessionToken;
      _lastContact = DateTime.now();

      _sendEvent('session_bound');
      return;
    }

    if (_sessionId != sessionId ||
        _sessionToken != sessionToken) {
      return;
    }

    if (data['event'] == 'verify_session') {
      _lastContact = DateTime.now();

      _sendEvent('session_verified');
    }
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    if (DateTime.now().difference(_lastContact) >
        const Duration(seconds: 15)) {
      unawaited(FlutterForegroundTask.stopService());
      return;
    }

    if (_stopRequested) {
      _sendEvent('stop_requested');
      return;
    }

    _sendEvent('heartbeat');
  }

  @override
  Future<void> onDestroy(
      DateTime timestamp,
      bool isTimeout,
      ) async {
    _sendEvent('service_destroyed');
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'surrounding_audio_stop') {
      _requestStop();
    }
  }

  @override
  void onNotificationDismissed() {
    _requestStop();
  }

  void _requestStop() {
    _stopRequested = true;
    _sendEvent('stop_requested');
  }

  void _sendEvent(String event) {
    FlutterForegroundTask.sendDataToMain({
      'feature': 'surrounding_audio',
      'event': event,
      'sessionId': _sessionId,
      'sessionToken': _sessionToken,
    });
  }
}
class SurroundingAudioForegroundService {
  static const int serviceId = 71002;

  static const String channelId =
      'fgtracker_surrounding_audio_v1';
  static String? _sessionId;
  static String? _sessionToken;
  static DateTime? _lastHeartbeat;

  static bool _starting = false;
  static bool _stopping = false;
  static bool _bound = false;
  static bool _destroyed = false;
  static bool _handlingStop = false;

  static Future<void> _queue = Future<void>.value();
  static Timer? _monitorTimer;
  static Completer<bool>? _verification;

  static Future<bool> Function(String sessionId)? _onStopRequested;
  static bool get isSupported => Platform.isAndroid;

  static const List<NotificationButton> _buttons = [
    NotificationButton(
      id: 'surrounding_audio_stop',
      text: 'Stop Sharing',
    ),
  ];

  static void init() {
    if (!isSupported) return;

    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: channelId,
        channelName: 'Surrounding Audio',
        channelDescription:
        'Active surrounding audio sharing notification',
        channelImportance: NotificationChannelImportance.HIGH,
        priority: NotificationPriority.HIGH,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(2000),
        autoRunOnBoot: false,
        autoRunOnMyPackageReplaced: false,
        allowWakeLock: true,
        allowWifiLock: false,
        allowAutoRestart: false,
      ),
    );
  }

  static void registerStopHandler(
      Future<bool> Function(String sessionId) handler,
      ) {
    _onStopRequested = handler;
  }

  static void unregisterStopHandler() {
    _onStopRequested = null;
  }

  static Future<bool> isRunning() async {
    if (!isSupported) return false;

    return await FlutterForegroundTask.isRunningService;
  }

  static Future<bool> areNotificationsReady() async {
    if (!isSupported) return false;

    final permission =
    await FlutterForegroundTask.checkNotificationPermission();

    return permission == NotificationPermission.granted;
  }

  static Future<bool> ownsRunningService() async {
    if (_sessionId == null || _destroyed) return false;

    return await isRunning();
  }

  static Future<bool> isSessionRunning({
    required String sessionId,
  }) async {
    final heartbeat = _lastHeartbeat;

    if (_sessionId != sessionId ||
        !_bound ||
        _destroyed ||
        _stopping ||
        heartbeat == null ||
        DateTime.now().difference(heartbeat) >
            const Duration(seconds: 10)) {
      return false;
    }

    return await isRunning() && _sessionId == sessionId && !_destroyed;
  }

  static Future<bool> startService({
    required String sessionId,
  }) {
    return _serialize(() async {
      if (!isSupported || sessionId.trim().isEmpty) return false;

      if (_sessionId != null) {
        return await isSessionRunning(sessionId: sessionId);
      }

      if (await isRunning() || !await areNotificationsReady()) return false;

      FlutterForegroundTask.initCommunicationPort();
      FlutterForegroundTask.addTaskDataCallback(_onTaskData);
      init();

      final random = Random.secure();

      _sessionId = sessionId;
      _sessionToken = List.generate(
        16,
            (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      _bound = false;
      _destroyed = false;
      _lastHeartbeat = null;
      _starting = true;

      try {
        final result = await FlutterForegroundTask.startService(
          serviceId: serviceId,
          serviceTypes: [ForegroundServiceTypes.microphone],
          notificationTitle: 'Surrounding Audio',
          notificationText: 'Preparing audio sharing',
          notificationButtons: _buttons,
          callback: surroundingAudioTaskCallback,
        );

        if (result is ServiceRequestFailure) {
          _reset();
          return false;
        }

        for (var attempt = 0;
        attempt < 25 && !_bound && !_destroyed;
        attempt++) {
          _send('bind_session');

          await Future<void>.delayed(
            const Duration(milliseconds: 200),
          );
        }

        if (!_bound || _destroyed) {
          await _stopInternal();
          return false;
        }

        _startMonitor();

        return true;
      } catch (_) {
        await _stopInternal();
        return false;
      } finally {
        _starting = false;
      }
    });
  }

  static Future<bool> markActive({
    required String sessionId,
  }) {
    return _serialize(() async {
      if (!await isSessionRunning(sessionId: sessionId) ||
          !await areNotificationsReady() ||
          !await _verifyOwnership()) {
        return false;
      }

      final result = await FlutterForegroundTask.updateService(
        notificationTitle: 'Live audio sharing active',
        notificationText:
        'Your microphone is sharing live audio with your parent.',
        notificationButtons: _buttons,
      );

      return result is ServiceRequestSuccess;
    });
  }

  static Future<bool> stopService({
    required String sessionId,
  }) {
    return _serialize(() async {
      if (!isSupported || _sessionId != sessionId) return true;

      return await _stopInternal();
    });
  }

  static Future<bool> _stopInternal() async {
    _stopping = true;

    try {
      if (!_destroyed && await isRunning()) {
        if (_bound && !await _verifyOwnership()) {
          if (!_destroyed && await isRunning()) return false;

          _reset();
          return true;
        }

        final result = await FlutterForegroundTask.stopService();

        if (result is ServiceRequestFailure && await isRunning()) {
          return false;
        }
      }

      _reset();

      return true;
    } catch (_) {
      return false;
    } finally {
      _stopping = false;
    }
  }

  static Future<T> _serialize<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());

    _queue = result.then<void>(
          (_) {},
      onError: (Object _, StackTrace __) {},
    );

    return result;
  }

  static Future<bool> _verifyOwnership() async {
    final completer = Completer<bool>();

    _verification = completer;

    _send('verify_session');

    final verified = await completer.future.timeout(
      const Duration(seconds: 2),
      onTimeout: () => false,
    );

    if (identical(_verification, completer)) {
      _verification = null;
    }

    return verified;
  }

  static void _send(String event) {
    final sessionId = _sessionId;
    final sessionToken = _sessionToken;

    if (sessionId == null || sessionToken == null) return;

    FlutterForegroundTask.sendDataToTask({
      'feature': 'surrounding_audio',
      'event': event,
      'sessionId': sessionId,
      'sessionToken': sessionToken,
    });
  }

  static void _onTaskData(Object data) {
    if (data is! Map ||
        data['feature'] != 'surrounding_audio' ||
        _sessionId == null ||
        data['sessionId'] != _sessionId ||
        data['sessionToken'] != _sessionToken) {
      return;
    }

    switch (data['event']) {
      case 'session_bound':
        _bound = true;
        _lastHeartbeat = DateTime.now();
        break;

      case 'session_verified':
        _lastHeartbeat = DateTime.now();
        _completeVerification(true);
        break;

      case 'heartbeat':
        _lastHeartbeat = DateTime.now();
        break;

      case 'stop_requested':
        unawaited(_requestStop());
        break;

      case 'service_destroyed':
        _destroyed = true;
        _completeVerification(false);

        if (_bound && !_starting && !_stopping) {
          unawaited(_requestStop());
        }
        break;
    }
  }

  static void _completeVerification(bool value) {
    final completer = _verification;

    if (completer != null && !completer.isCompleted) {
      completer.complete(value);
    }
  }

  static void _startMonitor() {
    _monitorTimer?.cancel();

    _monitorTimer = Timer.periodic(
      const Duration(seconds: 2),
          (_) async {
        final sessionId = _sessionId;

        if (sessionId == null || _stopping) return;

        _send('verify_session');

        if (!await isSessionRunning(sessionId: sessionId) &&
            _sessionId == sessionId &&
            !_stopping) {
          await _requestStop();
        }
      },
    );
  }

  static Future<void> _requestStop() async {
    final sessionId = _sessionId;
    final handler = _onStopRequested;

    if (sessionId == null || handler == null || _handlingStop) return;

    _handlingStop = true;

    try {
      await handler(sessionId);
    } catch (_) {
    } finally {
      _handlingStop = false;
    }
  }

  static void _reset() {
    _monitorTimer?.cancel();
    _monitorTimer = null;

    _completeVerification(false);
    _verification = null;

    FlutterForegroundTask.removeTaskDataCallback(_onTaskData);

    _sessionId = null;
    _sessionToken = null;
    _lastHeartbeat = null;
    _bound = false;
    _destroyed = false;
  }
}
class SurroundingAudioActiveIndicator extends StatelessWidget {
  final String duration;
  final VoidCallback onStop;
  final bool isStopping;

  const SurroundingAudioActiveIndicator({
    super.key,
    required this.duration,
    required this.onStop,
    this.isStopping = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.red.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: Colors.red.withValues(alpha: 0.25),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(
                      alpha: 0.12,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic,
                    color: Colors.red,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Live audio sharing active',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              duration,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your microphone is sharing live audio '
                  'with your parent.',
            ),
            const SizedBox(height: 6),
            const Text(
              'You can stop sharing at any time.',
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: isStopping ? null : onStop,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                  ),
                ),
                icon: isStopping
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                  ),
                )
                    : const Icon(
                  Icons.stop_circle_outlined,
                ),
                label: Text(
                  isStopping
                      ? 'Stopping...'
                      : 'Stop Sharing',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}