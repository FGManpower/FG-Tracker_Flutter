
import 'dart:developer';

import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

typedef ChildIceCandidateCallback = void Function(
    RTCIceCandidate candidate,
    );

typedef ChildPeerStateCallback = void Function(
    RTCPeerConnectionState state,
    );

class SafeKidChildWebRtcService {
  RTCPeerConnection? peerConnection;
  MediaStream? localStream;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();

  final List<RTCIceCandidate> pendingCandidates = <RTCIceCandidate>[];

  bool remoteDescriptionSet = false;
  bool _hasLocalOffer = false;
  bool _isSettingRemoteAnswer = false;
  bool _rendererInitialized = false;
  int _pcGeneration = 0;

  RTCPeerConnectionState? connectionState;
  bool get isConnected =>
      connectionState == RTCPeerConnectionState.RTCPeerConnectionStateConnected;

  Future<void> initialize() async {
    if (_rendererInitialized) return;
    await localRenderer.initialize();
    _rendererInitialized = true;
  }

  Future<bool> startCamera({
    required bool frontCamera,
    required ChildIceCandidateCallback onIceCandidate,
    required ChildPeerStateCallback onPeerState,
  }) async {
    await initialize();
    await stopCamera();
    final generation = _pcGeneration;

    final facingMode = frontCamera ? "user" : "environment";

    final stream = await navigator.mediaDevices.getUserMedia({
      "audio": false,
      "video": {
        "facingMode": facingMode,
        "width": {"ideal": 1280},
        "height": {"ideal": 720},
        "frameRate": {"ideal": 30},
      },
    });

    if (generation != _pcGeneration) {
      await _disposeStream(stream);
      return false;
    }

    localStream = stream;
    localRenderer.srcObject = localStream;

    final pc = await createPeerConnection({
      "sdpSemantics": "unified-plan",
      'iceServers': [
        {
          'urls': ['stun:stun.l.google.com:19302'],
        },
        {
          'urls': Urls.rtcUrl,
          'username': Urls.rtcUserName,
          'credential': Urls.rtcCredential,
        },
      ],
      'iceTransportPolicy': 'all',
    });

    if (generation != _pcGeneration) {
      await pc.close();
      await _cleanupLocalStream();
      return false;
    }

    peerConnection = pc;

    for (final track in localStream!.getTracks()) {
      await peerConnection!.addTrack(track, localStream!);
    }

    peerConnection!.onIceCandidate = (RTCIceCandidate candidate) {
      if (generation != _pcGeneration) return;
      onIceCandidate(candidate);
    };

    peerConnection!.onConnectionState = (RTCPeerConnectionState state) {
      if (generation != _pcGeneration) return;
      connectionState = state;
      onPeerState(state);
    };

    peerConnection!.onSignalingState = (RTCSignalingState state) {
      if (generation != _pcGeneration) return;
      log("[WEBRTC] signalingState: $state");
    };

    remoteDescriptionSet = false;
    _hasLocalOffer = false;
    _isSettingRemoteAnswer = false;
    connectionState = RTCPeerConnectionState.RTCPeerConnectionStateNew;
    pendingCandidates.clear();

    return true;
  }

  Future<Map<String, dynamic>> createOffer() async {
    final pc = peerConnection;
    final generation = _pcGeneration;

    if (pc == null) {
      throw Exception("Child peer connection is not initialized");
    }

    final offer = await pc.createOffer({
      "offerToReceiveAudio": false,
      "offerToReceiveVideo": false,
    });

    if (generation != _pcGeneration || peerConnection != pc) {
      throw Exception("Peer connection was reset during createOffer");
    }

    await pc.setLocalDescription(offer);

    if (generation != _pcGeneration || peerConnection != pc) {
      throw Exception("Peer connection was reset during setLocalDescription");
    }

    remoteDescriptionSet = false;
    _isSettingRemoteAnswer = false;
    _hasLocalOffer = true;

    return offer.toMap();
  }

  Future<bool> setRemoteAnswer({
    required String sdp,
    required String type,
  }) async {
    final pc = peerConnection;
    final generation = _pcGeneration;

    if (pc == null) {
      log("[WEBRTC] Ignoring answer: peerConnection is null");
      return false;
    }

    // Prevent duplicate, stale, or concurrent setRemoteDescription calls
    if (!_hasLocalOffer || remoteDescriptionSet || _isSettingRemoteAnswer) {
      log(
        "[WEBRTC] Ignoring answer: hasLocalOffer=$_hasLocalOffer, "
            "remoteDescriptionSet=$remoteDescriptionSet, "
            "inFlight=$_isSettingRemoteAnswer",
      );
      return false;
    }

    _isSettingRemoteAnswer = true;
    try {
      await pc.setRemoteDescription(RTCSessionDescription(sdp, type));

      if (generation != _pcGeneration || peerConnection != pc) {
        return false;
      }

      remoteDescriptionSet = true;
      _hasLocalOffer = false;

      await _flushPendingCandidates();
      return true;
    } catch (e) {
      log("[WEBRTC] Failed to set remote answer: $e");
      return false;
    } finally {
      if (generation == _pcGeneration) {
        _isSettingRemoteAnswer = false;
      }
    }
  }

  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    if (peerConnection == null || !remoteDescriptionSet) {
      pendingCandidates.add(candidate);
      return;
    }

    await peerConnection!.addCandidate(candidate);
  }

  Future<void> _flushPendingCandidates() async {
    final pc = peerConnection;
    if (pc == null) return;

    final candidates = List<RTCIceCandidate>.from(pendingCandidates);
    pendingCandidates.clear();

    for (final candidate in candidates) {
      await pc.addCandidate(candidate);
    }
  }

  Future<void> switchCamera() async {
    final tracks = localStream?.getVideoTracks() ?? [];
    if (tracks.isEmpty) return;
    await Helper.switchCamera(tracks.first);
  }

  Future<void> setCameraEnabled(bool enabled) async {
    final tracks = localStream?.getVideoTracks() ?? [];
    for (final track in tracks) {
      track.enabled = enabled;
    }
  }

  Future<void> _disposeStream(MediaStream stream) async {
    for (final track in stream.getTracks()) {
      await track.stop();
    }
    await stream.dispose();
  }

  Future<void> _cleanupLocalStream() async {
    if (localStream != null) {
      final stream = localStream!;
      localStream = null;
      await _disposeStream(stream);
    }
    localRenderer.srcObject = null;
  }

  Future<void> stopCamera() async {
    _pcGeneration++;
    await _cleanupLocalStream();

    if (peerConnection != null) {
      final pc = peerConnection!;
      peerConnection = null;
      await pc.close();
    }

    remoteDescriptionSet = false;
    _hasLocalOffer = false;
    _isSettingRemoteAnswer = false;
    connectionState = null;
    pendingCandidates.clear();
  }

  Future<void> dispose() async {
    await stopCamera();
    if (_rendererInitialized) {
      await localRenderer.dispose();
      _rendererInitialized = false;
    }
  }
}