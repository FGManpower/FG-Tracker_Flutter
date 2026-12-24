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

  RTCVideoRenderer get renderer => webRtcService.remoteRenderer;

  bool get isRemoteStreamAvailable {
    return webRtcService.remoteRenderer.srcObject != null;
  }

  String get cameraLabel => session.value?.cameraLabel ?? "Camera Off";

  String get sessionStatus => session.value?.status ?? "IDLE";

  String get cameraState => session.value?.cameraState ?? "OFF";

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
      cameraError.value = error.toString();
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
      cameraError.value = error.toString();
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
      (data) async {
        _updateSession(data);

        isWaitingForChild.value = false;

        await _createPeerConnection();
      },
    );

    socketService.onEvent(
      "cameraSessionRejected",
      (data) {
        isWaitingForChild.value = false;
        isCameraLive.value = false;

        cameraError.value =
            data["reason"]?.toString() ?? "Child rejected camera access";
      },
    );

    socketService.onEvent(
      "cameraOffer",
      (data) async {
        await _handleOffer(data);
      },
    );

    socketService.onEvent(
      "cameraAnswer",
      (data) async {
        await _handleAnswer(data);
      },
    );

    socketService.onEvent(
      "cameraIceCandidate",
      (data) async {
        await _handleIceCandidate(data);
      },
    );

    socketService.onEvent(
      "cameraStateChanged",
      (data) {
        _updateSession(data);

        final state = data["cameraState"]?.toString();

        if (state == "OFF") {
          isCameraLive.value = false;
          connectionQuality.value = "Camera disabled by child";

          webRtcService.remoteRenderer.srcObject = null;
        }
      },
    );

    socketService.onEvent(
      "cameraSessionConnected",
      (data) {
        _updateSession(data);

        isCameraLive.value = true;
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
            data["message"]?.toString() ?? "Camera session error";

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
      cameraError.value = "Camera socket is not connected";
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
      cameraError.value = error.toString();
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
        connectionQuality.value = "Streaming";

        _updateSession({
          "status": "ACTIVE",
        });
      },
      onPeerState: (state) {
        final stateText = state.toString();

        if (stateText.contains("Connected")) {
          isCameraLive.value = true;
          connectionQuality.value = "Excellent";

          final id = session.value?.sessionId;

          if (id != null) {
            socketService.notifySessionConnected(id);
          }
        }

        if (stateText.contains("Failed") ||
            stateText.contains("Disconnected")) {
          connectionQuality.value = "Connection interrupted";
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

      if (session.value == null) {
        return;
      }

      await _createPeerConnection();

      final offer = Map<String, dynamic>.from(
        data["offer"] as Map,
      );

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
      cameraError.value = "Unable to establish WebRTC connection";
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
    webRtcService.dispose();
    socketService.dispose();
    Get.delete<SafeKidCameraSocketService>(force: true);
    Get.delete<SafeKidWebRtcService>(force: true);

    super.onClose();
  }
}
