import "dart:async";

import "package:fgtracker/app/Data/Repositories/SafeKidCamera_Repo.dart";
import "package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart";
import "package:fgtracker/app/Data/Services/safe_kid_webrtc_service.dart";
import "package:fgtracker/app/Model/safe_kid_camera_session_model.dart";
import "package:flutter_webrtc/flutter_webrtc.dart";
import "package:get/get.dart";
import 'parent_dashboard_controller.dart';
import 'package:flutter/foundation.dart';

class SafeKidCameraController extends GetxController {
  final int groupId;
  final int childId;

  SafeKidCameraController({
    required this.groupId,
    required this.childId,
  });

  final Rxn<SafeKidCameraSessionModel> session =
  Rxn<SafeKidCameraSessionModel>();

  final RxBool isInitializing = false.obs;
  final RxBool isWaitingForChild = false.obs;
  final RxBool isSwitching = false.obs;
  final RxBool isSocketConnected = false.obs;
  final RxBool isCameraLive = false.obs;

  final RxString connectionQuality = "Not connected".obs;

  final RxnString cameraError = RxnString();

  late final SafeKidCameraSocketService socketService;
  late final SafeKidWebRtcService webRtcService;

  // Clears a frozen frame if the peer stays disconnected.
  Timer? _stallTimer;

  // The same offer can be delivered twice; answer it only once.
  String? _lastOfferSdp;

  void _startStallTimer() {
    _stallTimer?.cancel();
    _stallTimer = Timer(const Duration(seconds: 6), () {
      if (session.value == null || session.value?.status == "ENDED") return;

      isCameraLive.value = false;
      isWaitingForChild.value = true;
      connectionQuality.value = "Paused on child's device";
      webRtcService.remoteRenderer.srcObject = null;
    });
  }

  // Offer / ICE events are processed one at a time, in arrival order.
  Future<void> _signalQueue = Future<void>.value();

  void _enqueueSignal(Future<void> Function() task) {
    _signalQueue = _signalQueue.then((_) => task()).catchError((Object error) {
      debugPrint('[SAFE KID] Signaling failed: $error');
    });
  }

  RTCVideoRenderer get renderer => webRtcService.remoteRenderer;

  bool get isRemoteStreamAvailable {
    return webRtcService.remoteRenderer.srcObject != null;
  }

  String get cameraLabel => session.value?.cameraLabel ?? "Camera Off";

  String get sessionStatus => session.value?.status ?? "IDLE";

  String get cameraState => session.value?.cameraState ?? "OFF";

  // Maps the technical reason codes the child app / socket layer sends into
  // what a parent should actually read. Anything not recognised falls back
  // to a safe, generic message instead of showing a raw backend string.
  String _friendlyRejectReason(String? reason) {
    switch (reason) {
      case 'child_camera_unavailable':
        return "Child's camera is off. Ask your child to enable camera "
            "access.";
      case 'permission_denied':
        return "Your child's device hasn't granted camera or notification "
            "permission yet.";
      case 'camera_start_failed':
      case 'foreground_service_unavailable':
        return "Couldn't start the camera on your child's device. Please "
            "try again.";
      case 'child_declined':
        return "Camera request was not accepted on your child's device.";
      default:
        return "Unable to start the camera session. Please try again.";
    }
  }

  @override
  void onInit() {
    super.onInit();
    socketService = Get.find<SafeKidCameraSocketService>();
    webRtcService = Get.find<SafeKidWebRtcService>();
    _registerSocketListeners();
    _connect();
  }

  Future<void> _connect() async {
    try {
      isInitializing.value = true;

      await webRtcService.initialize();
      socketService.connect();

      isInitializing.value = false;
    } catch (error) {
      isInitializing.value = false;
      cameraError.value =
      "Unable to reach the camera service. Check your connection and "
          "try again.";
    }
  }

  void _registerSocketListeners() {
    socketService.onConnect(() {
      isSocketConnected.value = true;
      connectionQuality.value = "Connected";
    });

    socketService.onDisconnect((reason) {
      isSocketConnected.value = false;
      isCameraLive.value = false;
      connectionQuality.value = "Disconnected";
    });

    socketService.onError((error) {
      isSocketConnected.value = false;
      connectionQuality.value = "Connection error";
      cameraError.value =
      "Unable to reach the camera service. Check your connection and "
          "try again.";
    });

    socketService.onEvent(
      "cameraSessionStatus",
          (data) {
        _updateSession(data);

        final status = data["status"]?.toString();

        if (status == "CONNECTING") {
          isWaitingForChild.value = true;
        }
      },
    );

    socketService.onEvent(
      "cameraSessionAccepted",
          (data) {
        _updateSession(data);

        isWaitingForChild.value = false;

        _enqueueSignal(_createPeerConnection);
      },
    );

    socketService.onEvent(
      "cameraSessionRejected",
          (data) {
        isWaitingForChild.value = false;
        isCameraLive.value = false;

        cameraError.value =
            _friendlyRejectReason(data["reason"]?.toString());
      },
    );

    socketService.onEvent(
      "cameraOffer",
          (data) {
        _enqueueSignal(() => _handleOffer(data));
      },
    );

    socketService.onEvent(
      "cameraAnswer",
          (data) {
        _enqueueSignal(() => _handleAnswer(data));
      },
    );

    socketService.onEvent(
      "cameraIceCandidate",
          (data) {
        _enqueueSignal(() => _handleIceCandidate(data));
      },
    );

    socketService.onEvent(
      "cameraStateChanged",
          (data) {
        _updateSession(data);

        final state = data["cameraState"]?.toString();

        if (state == "OFF") {
          isCameraLive.value = false;
          isWaitingForChild.value = session.value?.status != "ENDED";
          connectionQuality.value = "Paused on child's device";

          webRtcService.remoteRenderer.srcObject = null;
        }
      },
    );

    socketService.onEvent(
      "cameraSessionConnected",
          (data) {
        _updateSession(data);

        isCameraLive.value = true;
        isWaitingForChild.value = false;
        connectionQuality.value = "Excellent";
      },
    );

    socketService.onEvent(
      "cameraSessionEnded",
          (data) async {
        isCameraLive.value = false;
        isWaitingForChild.value = false;

        connectionQuality.value = "Session ended";

        await webRtcService.close();

        _updateSession({
          ...data,
          "status": "ENDED",
          "cameraState": "OFF",
        });
      },
    );

    socketService.onEvent(
      "cameraSessionError",
          (data) {
        cameraError.value =
        "Unable to start the camera session. Please try again.";

        isWaitingForChild.value = false;
      },
    );
  }

  Future<void> startCameraSession() async {
    final dashboard = Get.find<ParentDashboardController>();

    debugPrint(
      '[SAFE KID] Current selected ID: '
          '${dashboard.selectedChild?.userId}',
    );

    debugPrint(
      '[SAFE KID] Controller stored ID: $childId',
    );
    if (!isSocketConnected.value) {
      cameraError.value =
      "Unable to reach the camera service. Check your connection and "
          "try again.";
      return;
    }

    try {
      isInitializing.value = true;
      cameraError.value = null;

      final created = await SafeKidCameraRepository.createSession(
        groupId: groupId,
        childId: childId,
      );

      session.value = created;
      isWaitingForChild.value = true;
      isCameraLive.value = false;

      socketService.requestSession(
        created.sessionId,
      );
    } catch (error) {
      cameraError.value =
      "Couldn't start the camera session. Please try again.";
      isWaitingForChild.value = false;
    } finally {
      isInitializing.value = false;
    }
  }

  Future<void> stopCameraSession({
    String reason = "parent_stopped",
  }) async {
    final current = session.value;

    if (current == null) {
      return;
    }

    socketService.stopSession(
      sessionId: current.sessionId,
      reason: reason,
    );

    await webRtcService.close();

    isCameraLive.value = false;
    isWaitingForChild.value = false;
    connectionQuality.value = "Session ended";

    session.value = current.copyWith(
      status: "ENDED",
      cameraState: "OFF",
      endReason: reason,
    );
  }

  Future<void> toggleCameraSession() async {
    if (isCameraLive.value || isWaitingForChild.value) {
      await stopCameraSession();
    } else {
      await startCameraSession();
    }
  }

  Future<void> switchCamera() async {
    final current = session.value;

    if (current == null ||
        current.cameraState == "OFF" ||
        current.status == "ENDED") {
      return;
    }

    try {
      isSwitching.value = true;

      final nextCamera = current.cameraState == "BACK" ? "FRONT" : "BACK";

      socketService.switchCamera(
        sessionId: current.sessionId,
        camera: nextCamera,
      );
    } finally {
      isSwitching.value = false;
    }
  }

  Future<void> _createPeerConnection() async {
    await webRtcService.createParentPeer(
      onIceCandidate: (candidate) {
        final id = session.value?.sessionId;

        if (id == null) {
          return;
        }

        socketService.sendIceCandidate(
          sessionId: id,
          candidate: candidate.toMap(),
        );
      },
      onRemoteTrack: (_) {
        isCameraLive.value = true;
        isWaitingForChild.value = false;
        connectionQuality.value = "Streaming";

        _updateSession({
          "status": "ACTIVE",
        });
      },
      onPeerState: (state) {
        final stateText = state.toString();

        if (stateText.contains("Connected")) {
          _stallTimer?.cancel();
          isCameraLive.value = true;
          isWaitingForChild.value = false;
          connectionQuality.value = "Excellent";

          final id = session.value?.sessionId;

          if (id != null) {
            socketService.notifySessionConnected(id);
          }
        }

        if (stateText.contains("Failed") ||
            stateText.contains("Disconnected")) {
          connectionQuality.value = "Connection interrupted";
          _startStallTimer();
        }
      },
    );
  }

  Future<void> _handleOffer(
      Map<String, dynamic> data,
      ) async {
    try {
      final id = data["sessionId"]?.toString();

      if (id == null) {
        return;
      }

      if (session.value == null || session.value?.status == "ENDED") {
        return;
      }

      final offer = Map<String, dynamic>.from(
        data["offer"] as Map,
      );

      final sdp = offer["sdp"].toString();

      if (sdp == _lastOfferSdp) return;

      _lastOfferSdp = sdp;
      _stallTimer?.cancel();

      // A resumed child sends a new offer, so drop the old peer first.
      await webRtcService.close();
      await _createPeerConnection();

      await webRtcService.setRemoteOffer(
        sdp: offer["sdp"].toString(),
        type: offer["type"].toString(),
      );

      final answer = await webRtcService.createAnswer();

      socketService.sendAnswer(
        sessionId: id,
        answer: answer,
      );
    } catch (error) {
      _lastOfferSdp = null;
      cameraError.value = "Unable to establish the camera connection.";
    }
  }

  Future<void> _handleAnswer(
      Map<String, dynamic> data,
      ) async {
    final answer = Map<String, dynamic>.from(
      data["answer"] as Map,
    );

    await webRtcService.setRemoteAnswer(
      sdp: answer["sdp"].toString(),
      type: answer["type"].toString(),
    );
  }

  Future<void> _handleIceCandidate(
      Map<String, dynamic> data,
      ) async {
    final candidateData = Map<String, dynamic>.from(
      data["candidate"] as Map,
    );

    final candidate = RTCIceCandidate(
      candidateData["candidate"]?.toString(),
      candidateData["sdpMid"]?.toString(),
      _toInt(candidateData["sdpMLineIndex"]),
    );

    await webRtcService.addIceCandidate(
      candidate,
    );
  }

  void _updateSession(
      Map<String, dynamic> data,
      ) {
    final current = session.value;

    if (current == null) {
      return;
    }

    session.value = current.copyWith(
      status: data["status"]?.toString(),
      cameraState: data["cameraState"]?.toString(),
      endReason: data["reason"]?.toString(),
    );

    if (session.value?.status == "ACTIVE" &&
        session.value?.cameraState != "OFF") {
      isCameraLive.value = true;
    }
  }

  int? _toInt(dynamic value) {
    if (value == null) {
      return null;
    }

    return int.tryParse(value.toString());
  }

  @override
  void onClose() {
    _stallTimer?.cancel();
    webRtcService.dispose();
    socketService.dispose();
    Get.delete<SafeKidCameraSocketService>(force: true);
    Get.delete<SafeKidWebRtcService>(force: true);

    super.onClose();
  }
}