import 'dart:async';
import 'dart:developer';

import 'package:fgtracker/app/Data/Services/Socket/safe_kid_camera_socket_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_child_webrtc_service.dart';
import 'package:fgtracker/app/Data/Services/safe_kid_camera_manager.dart';
import 'package:fgtracker/app/modules/safe-kids/services/ShareUsageActivity.dart';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SafeKidsChildDashboardController extends GetxController {
  SafeKidsChildDashboardController();

  static const _kAutoCamera = SafeKidCameraManager.kAutoCamera;
  static const _kDashboardActivity = 'safekid_dashboard_activity';
  static const _kSurroundingSound = 'safekid_surrounding_sound';

  SharedPreferences? _prefs;
  bool _closing = false;

  final SafeKidCameraManager cameraManager = SafeKidCameraManager.register();

  RxBool get automaticCamera => cameraManager.automaticCamera;
  RxBool get cameraActive => cameraManager.cameraActive;
  RxBool get socketConnected => cameraManager.socketConnected;
  RxBool get cameraInitializing => cameraManager.cameraInitializing;
  RxBool get cameraSwitching => cameraManager.cameraSwitching;
  RxString get cameraState => cameraManager.cameraState;
  RxString get sessionStatus => cameraManager.sessionStatus;
  RxString get cameraMessage => cameraManager.cameraMessage;
  RxnString get currentSessionId => cameraManager.currentSessionId;

  final RxBool dashboardActivity = true.obs;
  final RxBool surroundingSound = true.obs;

  SafeKidCameraSocketService get socketService => cameraManager.socketService;
  SafeKidChildWebRtcService get webRtcService => cameraManager.webRtcService;
  RTCVideoRenderer get localRenderer => webRtcService.localRenderer;
  bool get isCameraSharing => cameraManager.isCameraSharing;

  @override
  void onInit() {
    super.onInit();
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      if (_closing) return;

      dashboardActivity.value = _prefs!.getBool(_kDashboardActivity) ?? true;
      surroundingSound.value = _prefs!.getBool(_kSurroundingSound) ?? true;

      await cameraManager.initialize();
      await Shareusageactivity().openUsagePermissionSettings();
    } catch (error) {
      log('[CAM] Bootstrap failed: $error');
    }
  }

  Future<void> toggleAutomaticCamera(bool value) async {
    if (_closing) return;

    automaticCamera.value = value;

    try {
      // Stop first: OFF must take effect immediately.
      if (!value) {
        await turnCameraOff(reason: 'child_disabled_camera');
      }

      final prefs = _prefs ?? await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoCamera, value);

      if (value) await turnCameraOn();
    } catch (error) {
      log('[CAM] Camera toggle failed: $error');
    }
  }

  void toggleDashboardActivity(bool value) {
    dashboardActivity.value = value;
    _prefs?.setBool(_kDashboardActivity, value);
  }

  void toggleSurroundingSound(bool value) {
    surroundingSound.value = value;
    _prefs?.setBool(_kSurroundingSound, value);
  }

  Future<void> turnCameraOff({
    String reason = 'child_disabled_camera',
  }) async {
    await cameraManager.stopSession(reason: reason);
    cameraMessage.value = 'Camera sharing disabled';
  }

  Future<void> turnCameraOn() async {
    if (_closing || cameraActive.value || cameraInitializing.value) return;

    await cameraManager.initialize();
    cameraMessage.value = 'Waiting for a new camera request';
  }

  Future<void> stopSharing() async {
    await cameraManager.stopSession(reason: 'child_stopped');
  }

  // Existing SOS placeholder.
  void sendSOSAlert() {
    // Existing SOS API integration.
  }

  @override
  void onClose() {
    // The camera session belongs to the global manager, not this screen.
    _closing = true;
    super.onClose();
  }
}