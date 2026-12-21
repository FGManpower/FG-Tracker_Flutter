import 'dart:developer';

import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_child_webrtc_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';

class SafeKidsChildDashboardController extends GetxController {
  SafeKidsChildDashboardController();

  final RxBool automaticCamera = true.obs;
  final RxBool dashboardActivity = true.obs;
  final RxBool surroundingSound = true.obs;

  final RxBool socketConnected = false.obs;
  final RxBool cameraActive = false.obs;
  final RxBool cameraInitializing = false.obs;
  final RxBool cameraSwitching = false.obs;

  final RxString cameraState = "OFF".obs;
  final RxString sessionStatus = "IDLE".obs;
  final RxString cameraMessage = "Camera is not active".obs;

  final RxnString currentSessionId = RxnString();

  // GetX-managed — resolved in onInit(), not constructor-injected
  late final SafeKidCameraSocketService socketService;
  late final SafeKidChildWebRtcService webRtcService;  // ⚠ exact class name from safe_kid_child_webrtc_service.dart



  RTCVideoRenderer get localRenderer => webRtcService.localRenderer;

  bool get isCameraSharing => cameraActive.value && cameraState.value != "OFF";

  @override
  void onInit() {
    super.onInit();

    socketService = Get.find<SafeKidCameraSocketService>();
    webRtcService = Get.find<SafeKidChildWebRtcService>();

    socketService.initialize();

    _registerConnectionListeners();
    _registerSocketListeners();

    socketService.connect();
    _initWebRtc();
  }

  Future<void> _initWebRtc() async {     // ← add
    try {
      await webRtcService.initialize();
    } catch (error) {
      log("[CAM] WebRTC init failed: $error");
    }
  }

  void _registerConnectionListeners() {
    socketService.onConnect(() {
      socketConnected.value = true;
    });

    socketService.onDisconnect((reason) {
      socketConnected.value = false;
      cameraMessage.value = "Socket disconnected";
    });

    socketService.onError((error) {
      socketConnected.value = false;
      cameraMessage.value = "Socket connection error";
    });
  }

  void _registerSocketListeners() {
    socketService.onEvent(
      "cameraSessionRequested",
      (data) async {
        await _handleCameraRequest(data);
      },
    );

    socketService.onEvent(
      "cameraSwitchRequest",
      (data) async {
        await _handleCameraSwitch(data);
      },
    );

    socketService.onEvent(
      "cameraAnswer",
      (data) async {
        await _handleCameraAnswer(data);
      },
    );

    socketService.onEvent(
      "cameraIceCandidate",
      (data) async {
        await _handleRemoteIceCandidate(data);
      },
    );

    socketService.onEvent(
      "cameraSessionEnded",
      (data) async {
        await _handleSessionEnded(data);
      },
    );
  }

//   final RxnString currentSessionId = RxnString();
//
// // true when the child manually allowed THIS session via dialog
// // (needed because automaticCamera may be OFF in that case)
//   bool _sessionConsented = false;

  Future<void> _handleCameraRequest(
    Map<String, dynamic> data,
  ) async {
    final sessionId = data["sessionId"]?.toString();

    if (sessionId == null || sessionId.isEmpty) {
      return;
    }

    currentSessionId.value = sessionId;

    if (!automaticCamera.value) {
      socketService.emit(
        "cameraSessionReject",
        {
          "sessionId": sessionId,
          "reason": "child_camera_disabled",
        },
      );
      cameraMessage.value =
      "Camera request rejected because camera sharing is disabled";
      return;
    }

    // Camera already ON from the Child Dashboard → consent already given.
    // Skip the dialog and attach the parent's session immediately.
    if (isCameraSharing) {
      cameraMessage.value = "Camera already on — accepting parent request";

      await _startCameraSession(
        sessionId: sessionId,
        frontCamera: cameraState.value != "BACK",
      );
      return;
    }

    final accepted = await _showCameraRequestDialog();   // ← only when camera is OFF

    if (!accepted) {
      socketService.emit(
        "cameraSessionReject",
        {
          "sessionId": sessionId,
          "reason": "child_rejected",
        },
      );
      return;
    }

    await _startCameraSession(
      sessionId: sessionId,
      frontCamera: true,
    );
  }

  Future<void> _startCameraSession({
    required String sessionId,
    required bool frontCamera,
  }) async {
    try {
      cameraInitializing.value = true;
      cameraMessage.value = "Starting camera";

      await webRtcService.startCamera(
        frontCamera: frontCamera,
        onIceCandidate: (candidate) {
          socketService.sendIceCandidate(
            sessionId: sessionId,
            candidate: candidate.toMap(),
          );
        },
        onPeerState: (state) {
          if (state.toString().contains("Connected")) {
            sessionStatus.value = "ACTIVE";
          }

          if (state.toString().contains("Disconnected") ||
              state.toString().contains("Failed")) {
            cameraMessage.value = "Camera connection interrupted";
          }
        },
      );

      cameraActive.value = true;
      cameraState.value = frontCamera ? "FRONT" : "BACK";
      sessionStatus.value = "CONNECTING";
      cameraMessage.value = "Camera is visible to parent";

      socketService.emit(
        "cameraSessionAccept",
        {
          "sessionId": sessionId,
          "cameraState": cameraState.value,
        },
      );

      final offer = await webRtcService.createOffer();

      socketService.sendOffer(
        sessionId: sessionId,
        offer: offer,
      );
    } catch (error) {
      cameraActive.value = false;
      cameraState.value = "OFF";
      sessionStatus.value = "REJECTED";
      cameraMessage.value = "Unable to access camera";

      socketService.emit(
        "cameraSessionReject",
        {
          "sessionId": sessionId,
          "reason": "camera_permission_denied",
        },
      );
    } finally {
      cameraInitializing.value = false;
    }
  }

  Future<void> _handleCameraSwitch(
    Map<String, dynamic> data,
  ) async {
    final sessionId = data["sessionId"]?.toString();

    final requestedCamera = data["camera"]?.toString().toUpperCase();

    if (sessionId == null || requestedCamera == null) {
      return;
    }

    if (!cameraActive.value || !automaticCamera.value) {
      socketService.emit(
        "cameraStateChanged",
        {
          "sessionId": sessionId,
          "cameraState": "OFF",
          "reason": "child_camera_disabled",
        },
      );

      return;
    }

    try {
      cameraSwitching.value = true;

      if (requestedCamera != "FRONT" && requestedCamera != "BACK") {
        return;
      }

      await webRtcService.switchCamera();

      cameraState.value = requestedCamera;

      socketService.emit(
        "cameraStateChanged",
        {
          "sessionId": sessionId,
          "cameraState": requestedCamera,
        },
      );
    } finally {
      cameraSwitching.value = false;
    }
  }

  Future<void> _handleCameraAnswer(
    Map<String, dynamic> data,
  ) async {
    final answer = data["answer"];

    if (answer is! Map) {
      return;
    }

    await webRtcService.setRemoteAnswer(
      sdp: answer["sdp"].toString(),
      type: answer["type"].toString(),
    );

    sessionStatus.value = "ACTIVE";
  }

  Future<void> _handleRemoteIceCandidate(
    Map<String, dynamic> data,
  ) async {
    final rawCandidate = data["candidate"];

    if (rawCandidate is! Map) {
      return;
    }

    final candidate = RTCIceCandidate(
      rawCandidate["candidate"]?.toString(),
      rawCandidate["sdpMid"]?.toString(),
      int.tryParse(
        rawCandidate["sdpMLineIndex"]?.toString() ?? "",
      ),
    );

    await webRtcService.addIceCandidate(
      candidate,
    );
  }

  Future<void> _handleSessionEnded(
    Map<String, dynamic> data,
  ) async {
    final incomingSessionId = data["sessionId"]?.toString();

    if (currentSessionId.value != null &&
        incomingSessionId != null &&
        incomingSessionId != currentSessionId.value) {
      return;
    }

    await _stopLocalCamera(
      notifyBackend: false,
    );

    cameraMessage.value = "Camera session ended by parent";
  }

  Future<void> toggleAutomaticCamera(
    bool value,
  ) async {
    automaticCamera.value = value;

    if (!value && cameraActive.value) {
      await turnCameraOff(
        reason: "child_disabled_camera",
      );
    }
  }

  void toggleDashboardActivity(
    bool value,
  ) {
    dashboardActivity.value = value;
  }

  void toggleSurroundingSound(
    bool value,
  ) {
    surroundingSound.value = value;
  }

  Future<void> turnCameraOff({
    String reason = "child_disabled_camera",
  }) async {
    final sessionId = currentSessionId.value;

    if (sessionId == null) {
      return;
    }

    await webRtcService.setCameraEnabled(
      false,
    );

    cameraActive.value = false;
    cameraState.value = "OFF";
    sessionStatus.value = "PAUSED";
    cameraMessage.value = "Camera sharing is paused";

    socketService.emit(
      "cameraStateChanged",
      {
        "sessionId": sessionId,
        "cameraState": "OFF",
        "reason": reason,
      },
    );
  }

  Future<void> turnCameraOn() async {
    final sessionId = currentSessionId.value;

    if (sessionId == null || !automaticCamera.value) {
      return;
    }

    await webRtcService.setCameraEnabled(
      true,
    );

    cameraActive.value = true;
    cameraState.value = "FRONT";
    sessionStatus.value = "ACTIVE";
    cameraMessage.value = "Camera sharing is active";

    socketService.emit(
      "cameraStateChanged",
      {
        "sessionId": sessionId,
        "cameraState": cameraState.value,
      },
    );
  }

  Future<void> _stopLocalCamera({
    required bool notifyBackend,
  }) async {
    final sessionId = currentSessionId.value;

    if (notifyBackend && sessionId != null) {
      socketService.stopSession(
        sessionId: sessionId,
        reason: "child_stopped",
      );
    }

    await webRtcService.stopCamera();

    cameraActive.value = false;
    cameraState.value = "OFF";
    sessionStatus.value = "ENDED";
    currentSessionId.value = null;
  }

  Future<bool> _showCameraRequestDialog() async {
    final result = await Get.dialog<bool>(
      AlertDialog(
        title: const Text(
          "Camera Request",
        ),
        content: const Text(
          "Your parent wants to view your camera. "
          "Do you want to allow camera sharing?",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back(result: false);
            },
            child: const Text("Reject"),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back(result: true);
            },
            child: const Text("Allow"),
          ),
        ],
      ),
      barrierDismissible: false,
    );

    return result == true;
  }

  void sendSOSAlert() {
    // Add your SOS API/socket implementation here.
  }

  @override
  void onClose() {
    webRtcService.dispose();
    socketService.dispose();

    Get.delete<SafeKidCameraSocketService>(force: true);
    Get.delete<SafeKidChildWebRtcService>(force: true);

    super.onClose();
  }
}
