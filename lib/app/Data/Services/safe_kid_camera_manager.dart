import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fgtracker/app/Data/Services/NotificationServices.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_camera_foreground_task.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_child_webrtc_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/surrounding_audio_resource_coordinator.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/calling_controller.dart';
import 'package:fgtracker/app/modules/mediaStream/Controller/group_calling_controller.dart';

class SafeKidCameraManager extends GetxService {
  static SafeKidCameraManager get instance =>
      Get.find<SafeKidCameraManager>();

  static const String kAutoCamera = 'safekid_automatic_camera';

  static const Duration _connectTimeout = Duration(seconds: 30);
  static const Duration _reconnectGrace = Duration(seconds: 10);

  final RxBool isInitialized = false.obs;
  final RxBool cameraActive = false.obs;
  final RxBool automaticCamera = false.obs;
  final RxBool frontCamera = true.obs;

  final RxBool socketConnected = false.obs;
  final RxBool cameraInitializing = false.obs;
  final RxBool cameraSwitching = false.obs;

  final RxString cameraState = 'OFF'.obs;
  final RxString sessionStatus = 'IDLE'.obs;
  final RxString cameraMessage = 'Camera is not active'.obs;

  final RxnString currentSessionId = RxnString();

  final RxBool cameraNotificationVisible = false.obs;

  bool _closing = false;
  bool _listenersRegistered = false;
  bool _appInForeground = false;
  bool _checkingNotification = false;

  // Bumped on every release; async work from an older session is ignored.
  int _epoch = 0;

  Future<void>? _initializationFuture;
  Future<void>? _shutdownFuture;
  Future<void>? _sessionStopFuture;

  Timer? _notificationWatchdog;
  Timer? _connectionTimer;

  final Set<String> _handledSessions = <String>{};
  final List<RTCIceCandidate> _outgoingCandidates = <RTCIceCandidate>[];
  bool _offerSent = false;

  final SurroundingAudioResourceCoordinator _resourceCoordinator =
      SurroundingAudioResourceCoordinator.instance;

  final SafeKidChildWebRtcService webRtcService =
  SafeKidChildWebRtcService();

  final SafeKidCameraSocketService socketService =
  SafeKidCameraSocketService();

  bool get appInForeground => _appInForeground;

  bool get isCameraSharing =>
      cameraActive.value && cameraState.value != 'OFF';

  bool get canAcceptCameraRequest =>
      isInitialized.value &&
          _appInForeground &&
          automaticCamera.value &&
          socketConnected.value &&
          !_closing &&
          _sessionStopFuture == null &&
          !cameraInitializing.value &&
          !cameraActive.value &&
          currentSessionId.value == null &&
          !_inCall &&
          !_resourceCoordinator.isResourceOccupied;

  bool get _inCall =>
      (Get.isRegistered<CallingController>() &&
          Get.find<CallingController>().isCallLive) ||
          (Get.isRegistered<GroupCallingController>() &&
              Get.find<GroupCallingController>().isConnected);

  static SafeKidCameraManager register() {
    if (Get.isRegistered<SafeKidCameraManager>()) {
      return Get.find<SafeKidCameraManager>();
    }

    return Get.put(SafeKidCameraManager(), permanent: true);
  }

  void updateAppLifecycle(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _appInForeground = true;

      if (isInitialized.value &&
          !_closing &&
          !socketService.isConnected) {
        socketService.connect();
      }

      return;
    }

    if (state == AppLifecycleState.inactive) return;

    _appInForeground = false;

    final mustStop =
        state == AppLifecycleState.detached ||
            !SafeKidCameraForegroundService.isSupported;

    if (mustStop) {
      unawaited(stopSession(reason: 'app_backgrounded'));
    } else if (cameraActive.value) {
      unawaited(_refreshBackgroundNotification());
    }
  }

  Future<void> _refreshBackgroundNotification() async {
    try {
      if (!await SafeKidCameraForegroundService.isRunning()) {
        await stopSession(
          reason: 'foreground_service_unavailable',
        );
        return;
      }

      await SafeKidCameraForegroundService.start(
        title: 'Safe Kid Camera',
        text: 'Camera sharing is active with your parent',
      );
    } catch (_) {
      await stopSession(
        reason: 'foreground_service_unavailable',
      );
    }
  }

  Future<void> initialize() async {
    final pendingShutdown = _shutdownFuture;

    if (pendingShutdown != null) {
      await pendingShutdown;
    }

    if (isInitialized.value) return;

    final pending = _initializationFuture;

    if (pending != null) return pending;

    final operation = _initializeInternal();
    _initializationFuture = operation;

    try {
      await operation;
    } finally {
      _initializationFuture = null;
    }
  }

  Future<void> _initializeInternal() async {
    _closing = false;

    final lifecycle = WidgetsBinding.instance.lifecycleState;

    _appInForeground =
        lifecycle == null ||
            lifecycle == AppLifecycleState.resumed ||
            lifecycle == AppLifecycleState.inactive;

    try {
      final prefs = await SharedPreferences.getInstance();

      if (_closing) return;

      automaticCamera.value =
          prefs.getBool(kAutoCamera) ?? false;

      await hideCameraNotification();
      await webRtcService.initialize();

      if (_closing) return;

      socketService.initialize();

      _registerConnectionListeners();
      _registerGlobalSocketListeners();

      isInitialized.value = true;

      socketService.connect();

      debugPrint('[SafeKidCameraManager] Initialized');
    } catch (error) {
      isInitialized.value = false;
      socketConnected.value = false;

      socketService.dispose();

      _listenersRegistered = false;

      debugPrint(
        '[SafeKidCameraManager] Initialization failed: $error',
      );
    }
  }

  void _registerConnectionListeners() {
    if (_listenersRegistered) return;

    socketService.onConnect(() {
      if (!_closing) {
        socketConnected.value = true;
      }
    });

    void lost(String reason) {
      socketConnected.value = false;

      if (!_closing) {
        unawaited(
          stopSession(
            notifyBackend: false,
            reason: reason,
          ),
        );
      }
    }

    socketService.onDisconnect(
          (_) => lost('socket_disconnected'),
    );

    socketService.onError(
          (_) => lost('socket_error'),
    );

    _listenersRegistered = true;
  }

  void _listen(
      String event,
      void Function(Map<String, dynamic>) handler,
      ) {
    socketService.offEvent(event);

    socketService.onEvent(event, (data) {
      if (!_closing) handler(data);
    });
  }

  bool _isCurrent(Map<String, dynamic> data) {
    final id = data['sessionId']?.toString();

    return id != null &&
        id.isNotEmpty &&
        id == currentSessionId.value;
  }

  void _registerGlobalSocketListeners() {
    _listen('cameraSessionRequested', (data) {
      unawaited(_handleCameraRequest(data));
    });

    _listen('cameraSessionEnded', (data) {
      if (!_isCurrent(data)) return;

      unawaited(
        stopSession(
          notifyBackend: false,
          reason: 'parent_stopped',
        ),
      );
    });

    _listen('cameraAnswer', (data) {
      if (_isCurrent(data)) {
        unawaited(_handleAnswer(data));
      }
    });

    _listen('cameraIceCandidate', (data) {
      if (_isCurrent(data)) {
        unawaited(_handleIceCandidate(data));
      }
    });

    for (final event in [
      'cameraSwitchRequest',
      'cameraSwitchRequested',
    ]) {
      _listen(event, (data) {
        if (_isCurrent(data)) {
          unawaited(_handleSwitch(data));
        }
      });
    }
  }

  void _reject(String sessionId, String reason) {
    if (socketService.isConnected) {
      socketService.rejectSession(
        sessionId: sessionId,
        reason: reason,
      );
    }
  }

  Future<void> _handleCameraRequest(
      Map<String, dynamic> data,
      ) async {
    final sessionId = data['sessionId']?.toString();

    if (sessionId == null || sessionId.isEmpty) return;

    if (!_handledSessions.add(sessionId)) return;

    if (!canAcceptCameraRequest) {
      _reject(sessionId, 'child_camera_unavailable');
      return;
    }

    final epoch = _epoch;

    bool stale() =>
        epoch != _epoch ||
            _closing ||
            currentSessionId.value != sessionId;

    currentSessionId.value = sessionId;
    cameraInitializing.value = true;
    sessionStatus.value = 'REQUESTED';
    cameraMessage.value = 'Camera request received';

    _offerSent = false;
    _outgoingCandidates.clear();

    Future<void> fail(String reason) async {
      if (stale()) return;

      _reject(sessionId, reason);

      await stopSession(
        notifyBackend: false,
        reason: reason,
      );
    }

    try {
      if (!await _ensurePermissions()) {
        return fail('permission_denied');
      }

      if (stale()) return;

      if (!_appInForeground ||
          !socketService.isConnected ||
          _inCall ||
          _resourceCoordinator.isResourceOccupied) {
        return fail('child_camera_unavailable');
      }

      await showCameraNotification();

      if (stale()) {
        if (currentSessionId.value == null) {
          await hideCameraNotification();
        }

        return;
      }

      frontCamera.value = true;

      final started = await webRtcService.startCamera(
        frontCamera: true,
        onIceCandidate: (candidate) {
          if (stale()) return;

          if (_offerSent) {
            _sendCandidate(sessionId, candidate);
          } else {
            _outgoingCandidates.add(candidate);
          }
        },
        onPeerState: (state) {
          if (!stale()) {
            _handlePeerState(state);
          }
        },
      );

      if (stale()) return;

      if (!started || !_appInForeground) {
        return fail('camera_start_failed');
      }

      cameraActive.value = true;
      cameraState.value = 'FRONT';
      sessionStatus.value = 'CONNECTING';
      cameraMessage.value = 'Camera sharing is active';

      startNotificationMonitoring();

      socketService.acceptSession(
        sessionId: sessionId,
        cameraState: 'FRONT',
      );

      final offer = await webRtcService.createOffer();

      if (stale()) return;

      socketService.sendOffer(
        sessionId: sessionId,
        offer: offer,
      );

      _offerSent = true;

      for (final candidate in _outgoingCandidates) {
        _sendCandidate(sessionId, candidate);
      }

      _outgoingCandidates.clear();

      if (!webRtcService.isConnected) {
        _startConnectionTimer(
          _connectTimeout,
          'connection_timeout',
        );
      }
    } catch (error) {
      debugPrint(
        '[SafeKidCameraManager] Request failed: $error',
      );

      if (!stale()) {
        await stopSession(
          reason: 'camera_request_failed',
        );
      }
    } finally {
      if (epoch == _epoch) {
        cameraInitializing.value = false;
      }
    }
  }

  Future<bool> _ensurePermissions() async {
    if (!Platform.isAndroid) return false;

    if (!(await Permission.notification.request()).isGranted) {
      return false;
    }

    if (!await _notificationsAllowed()) return false;

    if (!await SafeKidCameraForegroundService.ensurePermissions()) {
      return false;
    }

    return (await Permission.camera.request()).isGranted;
  }

  Future<bool> _notificationsAllowed() async {
    final android = FlutterLocalNotificationsPlugin()
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) return false;

    if (!(await android.areNotificationsEnabled() ?? false)) {
      return false;
    }

    final channels =
        await android.getNotificationChannels() ?? [];

    return !channels.any(
          (c) =>
      c.id ==
          firebaseNotificationServices.safeKidCameraChannelId &&
          c.importance == Importance.none,
    );
  }

  void _sendCandidate(
      String sessionId,
      RTCIceCandidate candidate,
      ) {
    socketService.sendIceCandidate(
      sessionId: sessionId,
      candidate: Map<String, dynamic>.from(
        candidate.toMap() as Map,
      ),
    );
  }

  Future<void> _handleAnswer(
      Map<String, dynamic> data,
      ) async {
    final answer = data['answer'];

    if (answer is! Map) return;

    final ok = await webRtcService.setRemoteAnswer(
      sdp: answer['sdp'].toString(),
      type: answer['type'].toString(),
    );

    if (ok) {
      debugPrint('[SafeKidCameraManager] Answer applied');
    }
  }

  Future<void> _handleIceCandidate(
      Map<String, dynamic> data,
      ) async {
    final value = data['candidate'];

    if (value is! Map) return;

    try {
      await webRtcService.addIceCandidate(
        RTCIceCandidate(
          value['candidate']?.toString(),
          value['sdpMid']?.toString(),
          int.tryParse(
            value['sdpMLineIndex']?.toString() ?? '',
          ),
        ),
      );
    } catch (error) {
      debugPrint(
        '[SafeKidCameraManager] ICE failed: $error',
      );
    }
  }

  Future<void> _handleSwitch(
      Map<String, dynamic> data,
      ) async {
    if (!cameraActive.value || cameraSwitching.value) {
      return;
    }

    final target =
    data['camera']?.toString().toUpperCase();

    if ((target != 'FRONT' && target != 'BACK') ||
        target == cameraState.value) {
      return;
    }

    final sessionId = currentSessionId.value!;

    cameraSwitching.value = true;

    try {
      await webRtcService.switchCamera();

      if (currentSessionId.value != sessionId) return;

      frontCamera.value = target == 'FRONT';
      cameraState.value = target!;

      socketService.sendCameraState(
        sessionId: sessionId,
        cameraState: target,
      );
    } catch (error) {
      debugPrint(
        '[SafeKidCameraManager] Switch failed: $error',
      );
    } finally {
      cameraSwitching.value = false;
    }
  }

  void _handlePeerState(RTCPeerConnectionState state) {
    switch (state) {
      case RTCPeerConnectionState.RTCPeerConnectionStateConnected:
        _connectionTimer?.cancel();
        sessionStatus.value = 'ACTIVE';
        break;

      case RTCPeerConnectionState.RTCPeerConnectionStateDisconnected:
        _startConnectionTimer(
          _reconnectGrace,
          'peer_disconnected',
        );
        break;

      case RTCPeerConnectionState.RTCPeerConnectionStateFailed:
      case RTCPeerConnectionState.RTCPeerConnectionStateClosed:
        unawaited(
          stopSession(reason: 'peer_failed'),
        );
        break;

      default:
        break;
    }
  }

  void _startConnectionTimer(
      Duration duration,
      String reason,
      ) {
    _connectionTimer?.cancel();

    _connectionTimer = Timer(duration, () {
      unawaited(stopSession(reason: reason));
    });
  }


  Future<bool> isCameraNotificationActive() =>
      SafeKidCameraForegroundService.isRunning();

  Future<void> showCameraNotification() async {
    await SafeKidCameraForegroundService.start(
      title: 'Safe Kid Camera',
      text: 'Camera sharing is active with your parent',
    );

    var visible = false;

    for (var i = 0; i < 10 && !visible; i++) {
      visible = await isCameraNotificationActive();

      if (!visible) {
        await Future<void>.delayed(
          const Duration(milliseconds: 100),
        );
      }
    }

    cameraNotificationVisible.value = visible;

    if (!visible) {
      throw StateError(
        'Camera sharing notification is unavailable',
      );
    }
  }

  void startNotificationMonitoring() {
    stopNotificationMonitoring();

    _notificationWatchdog = Timer.periodic(
      const Duration(seconds: 1),
          (_) async {
        if (_closing ||
            _checkingNotification ||
            !cameraActive.value) {
          return;
        }

        _checkingNotification = true;

        final sessionId = currentSessionId.value;

        try {
          final visible =
              await isCameraNotificationActive() &&
                  await _notificationsAllowed();

          if (_closing ||
              currentSessionId.value != sessionId) {
            return;
          }

          cameraNotificationVisible.value = visible;

          if (!visible ||
              !automaticCamera.value ||
              !socketConnected.value) {
            await stopSession(
              reason: 'camera_safety_condition_lost',
            );
          }
        } finally {
          _checkingNotification = false;
        }
      },
    );
  }

  void stopNotificationMonitoring() {
    _notificationWatchdog?.cancel();
    _notificationWatchdog = null;
  }

  Future<void> hideCameraNotification() async {
    stopNotificationMonitoring();

    try {
      await SafeKidCameraForegroundService.stop();

      cameraNotificationVisible.value =
      await SafeKidCameraForegroundService.isRunning();
    } catch (error) {
      debugPrint(
        '[SafeKidCameraManager] Notification cleanup error: $error',
      );
    }
  }

  Future<void> stopSession({
    bool notifyBackend = true,
    String reason = 'child_stopped',
  }) {
    final pending = _sessionStopFuture;

    if (pending != null) return pending;

    if (currentSessionId.value == null &&
        !cameraActive.value &&
        !cameraInitializing.value &&
        webRtcService.localStream == null &&
        webRtcService.peerConnection == null) {
      return Future<void>.value();
    }

    final done = Completer<void>();

    _sessionStopFuture = done.future;

    _releaseSession(
      notifyBackend: notifyBackend,
      reason: reason,
    ).catchError((Object error) {
      debugPrint(
        '[SafeKidCameraManager] Stop failed: $error',
      );
    }).whenComplete(() {
      _sessionStopFuture = null;
      done.complete();
    });

    return done.future;
  }

  Future<void> _releaseSession({
    required bool notifyBackend,
    required String reason,
  }) async {
    final sessionId = currentSessionId.value;

    // Invalidate immediately, before any await.
    _epoch++;

    currentSessionId.value = null;

    _connectionTimer?.cancel();

    stopNotificationMonitoring();

    _outgoingCandidates.clear();
    _offerSent = false;

    if (notifyBackend &&
        sessionId != null &&
        socketService.isConnected) {
      socketService.stopSession(
        sessionId: sessionId,
        reason: reason,
      );
    }

    await webRtcService.stopCamera();

    if (webRtcService.localStream != null ||
        webRtcService.peerConnection != null) {
      throw StateError(
        'Camera cleanup could not be confirmed',
      );
    }

    await hideCameraNotification();

    resetSessionState();

    sessionStatus.value = 'ENDED';
    cameraMessage.value = 'Camera sharing stopped';

    debugPrint(
      '[SafeKidCameraManager] Session stopped: $reason',
    );
  }

  void resetSessionState() {
    cameraActive.value = false;
    frontCamera.value = true;
    cameraInitializing.value = false;
    cameraSwitching.value = false;
    cameraState.value = 'OFF';
    sessionStatus.value = 'IDLE';
    cameraMessage.value = 'Camera is not active';
    currentSessionId.value = null;
  }

  Future<void> shutdown() {
    final pending = _shutdownFuture;

    if (pending != null) return pending;

    _closing = true;

    final done = Completer<void>();

    _shutdownFuture = done.future;

    _shutdownInternal().catchError((Object error) {
      debugPrint(
        '[SafeKidCameraManager] Shutdown failed: $error',
      );
    }).whenComplete(() {
      _shutdownFuture = null;
      done.complete();
    });

    return done.future;
  }

  Future<void> _shutdownInternal() async {
    try {
      await _initializationFuture;

      await stopSession(reason: 'manager_shutdown');

      await webRtcService.stopCamera();

      if (webRtcService.localStream != null ||
          webRtcService.peerConnection != null) {
        throw StateError(
          'Camera cleanup could not be confirmed',
        );
      }

      await hideCameraNotification();
    } finally {
      socketService.dispose();

      _listenersRegistered = false;
      _handledSessions.clear();

      resetSessionState();

      socketConnected.value = false;
      automaticCamera.value = false;
      isInitialized.value = false;
    }
  }
}