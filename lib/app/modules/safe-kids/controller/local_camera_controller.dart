import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart' hide navigator;
import 'package:flutter_webrtc/flutter_webrtc.dart';

class LocalCameraController extends GetxController {
  final RTCVideoRenderer renderer = RTCVideoRenderer();

  MediaStream? _localStream;
  bool _rendererInitialized = false;
  bool _isDisposed = false;

  final RxBool isCameraLive = false.obs;
  final RxBool isInitializing = false.obs;
  final RxBool isSwitching = false.obs;
  final RxBool isFrontCamera = false.obs;
  final RxnString cameraError = RxnString();

  Future<void> toggleCameraSession() async {
    if (isCameraLive.value) {
      await stopCamera();
    } else {
      await startCamera();
    }
  }

  Future<void> startCamera() async {
    if (isCameraLive.value ||
        isInitializing.value ||
        _isDisposed) {
      return;
    }

    isInitializing.value = true;
    cameraError.value = null;

    try {
      if (!_rendererInitialized) {
        await renderer.initialize();
        _rendererInitialized = true;
      }

      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': false,
        'video': {
          'facingMode': 'environment',
          'width': {'ideal': 1280},
          'height': {'ideal': 720},
          'frameRate': {'ideal': 30},
        },
      });

      if (_isDisposed) {
        for (final track in stream.getTracks()) {
          await track.stop();
        }

        await stream.dispose();
        return;
      }

      _localStream = stream;
      renderer.srcObject = stream;

      isFrontCamera.value = false;
      isCameraLive.value = true;
    } catch (e) {
      debugPrint('[LocalCamera] Start error: $e');

      if (!_isDisposed) {
        cameraError.value = e.toString();
        isCameraLive.value = false;
      }

      await _releaseStream();
    } finally {
      if (!_isDisposed) {
        isInitializing.value = false;
      }
    }
  }

  Future<void> stopCamera() async {
    if (_isDisposed) return;

    await _releaseStream();

    if (!_isDisposed) {
      isCameraLive.value = false;
      isFrontCamera.value = false;
      cameraError.value = null;
    }
  }

  Future<void> switchCamera() async {
    if (_isDisposed ||
        !isCameraLive.value ||
        isSwitching.value ||
        _localStream == null) {
      return;
    }

    final tracks = _localStream!.getVideoTracks();

    if (tracks.isEmpty) return;

    isSwitching.value = true;

    try {
      await Helper.switchCamera(tracks.first);

      if (!_isDisposed) {
        isFrontCamera.toggle();
      }
    } catch (e) {
      debugPrint('[LocalCamera] Switch error: $e');

      if (!_isDisposed) {
        Get.snackbar(
          'Camera Error',
          'Unable to switch camera.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } finally {
      if (!_isDisposed) {
        isSwitching.value = false;
      }
    }
  }

  Future<void> _releaseStream() async {
    try {
      renderer.srcObject = null;

      final stream = _localStream;
      _localStream = null;

      if (stream != null) {
        for (final track in stream.getTracks()) {
          await track.stop();
        }

        await stream.dispose();
      }
    } catch (e) {
      debugPrint('[LocalCamera] Release error: $e');
    }
  }

  Future<void> _disposeCamera() async {
    await _releaseStream();

    if (_rendererInitialized) {
      await renderer.dispose();
      _rendererInitialized = false;
    }
  }

  @override
  void onClose() {
    _isDisposed = true;
    unawaited(_disposeCamera());
    super.onClose();
  }
}