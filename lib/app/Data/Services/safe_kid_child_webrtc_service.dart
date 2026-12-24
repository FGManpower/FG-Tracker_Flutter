import 'dart:async';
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
  static final Map<String, dynamic> iceConfiguration = {
    'sdpSemantics': 'unified-plan',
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
  };

  RTCPeerConnection? peerConnection;
  MediaStream? localStream;

  final RTCVideoRenderer localRenderer = RTCVideoRenderer();

  final List<RTCIceCandidate> pendingCandidates = <RTCIceCandidate>[];

  bool remoteDescriptionSet = false;
  bool _hasLocalOffer = false;
  bool _isSettingRemoteAnswer = false;
  bool _rendererInitialized = false;

  int _pcGeneration = 0;

  Future<void> _operationQueue = Future<void>.value();

  RTCPeerConnectionState? connectionState;

  bool get isConnected =>
      connectionState ==
          RTCPeerConnectionState.RTCPeerConnectionStateConnected;

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final result = _operationQueue.then((_) => operation());

    _operationQueue = result.then<void>(
          (_) {},
      onError: (Object error, StackTrace stack) {
        log('[WEBRTC] Operation failed: $error');
      },
    );

    return result;
  }

  Future<void> initialize() => _enqueue(_initializeInternal);

  Future<void> _initializeInternal() async {
    if (_rendererInitialized) return;

    await localRenderer.initialize();
    _rendererInitialized = true;
  }

  Future<void> switchCamera() {
    final generation = _pcGeneration;

    return _enqueue(() async {
      final stream = localStream;

      if (generation != _pcGeneration ||
          stream == null ||
          peerConnection == null) {
        throw StateError('Camera session is not active');
      }

      final tracks = stream.getVideoTracks();

      if (tracks.isEmpty || !tracks.first.enabled) {
        throw StateError('Camera video track is unavailable');
      }

      await Helper.switchCamera(tracks.first);

      if (generation != _pcGeneration || localStream != stream) {
        throw StateError('Camera session has ended');
      }
    });
  }

  Future<void> setCameraEnabled(bool enabled) async {
    if (!enabled) {
      await stopCamera();
      return;
    }

    throw StateError('A new consented camera session is required');
  }

  Future<Map<String, dynamic>> createOffer() async {
    final pc = peerConnection;
    final generation = _pcGeneration;

    if (pc == null) {
      throw StateError('Child peer connection is not initialized');
    }

    final offer = await pc.createOffer({
      'offerToReceiveAudio': false,
      'offerToReceiveVideo': false,
    });

    if (generation != _pcGeneration || peerConnection != pc) {
      throw StateError('Peer connection reset during createOffer');
    }

    remoteDescriptionSet = false;
    _isSettingRemoteAnswer = false;
    _hasLocalOffer = true;

    await pc.setLocalDescription(offer);

    if (generation != _pcGeneration || peerConnection != pc) {
      throw StateError('Peer connection reset during setLocalDescription');
    }

    return Map<String, dynamic>.from(offer.toMap() as Map);
  }

  Future<bool> setRemoteAnswer({
    required String sdp,
    required String type,
  }) async {
    final pc = peerConnection;
    final generation = _pcGeneration;

    if (pc == null) return false;

    if (!_hasLocalOffer || remoteDescriptionSet || _isSettingRemoteAnswer) {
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

      return generation == _pcGeneration && peerConnection == pc;
    } catch (error) {
      log('[WEBRTC] Remote answer failed: $error');
      return false;
    } finally {
      if (generation == _pcGeneration) {
        _isSettingRemoteAnswer = false;
      }
    }
  }

  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    final pc = peerConnection;

    if (pc == null) return;

    if (!remoteDescriptionSet) {
      pendingCandidates.add(candidate);
      return;
    }

    await pc.addCandidate(candidate);
  }

  Future<void> _flushPendingCandidates() async {
    final pc = peerConnection;
    final generation = _pcGeneration;

    if (pc == null) return;

    final candidates = List<RTCIceCandidate>.from(pendingCandidates);
    pendingCandidates.clear();

    for (final candidate in candidates) {
      if (generation != _pcGeneration || peerConnection != pc) return;
      await pc.addCandidate(candidate);
    }
  }

  // Call only after the child has explicitly consented.
  Future<bool> startCamera({
    required bool frontCamera,
    required ChildIceCandidateCallback onIceCandidate,
    required ChildPeerStateCallback onPeerState,
  }) {
    final generation = _pcGeneration;
    bool stale() => generation != _pcGeneration;

    return _enqueue(() async {
      if (stale()) return false;

      try {
        await _initializeInternal();
        await _stopCameraInternal();
        if (stale()) return false;

        final stream = await navigator.mediaDevices.getUserMedia({
          'audio': false,
          'video': {
            'facingMode': frontCamera ? 'user' : 'environment',
            'width': {'ideal': 640},
            'height': {'ideal': 480},
            'frameRate': {'ideal': 24},
          },
        });

        if (stale()) {
          await _disposeStream(stream);
          return false;
        }

        localStream = stream;
        localRenderer.srcObject = stream;

        final pc = await createPeerConnection(iceConfiguration);

        if (stale()) {
          await pc.close();
          await _stopCameraInternal();
          return false;
        }

        peerConnection = pc;

        pc.onIceCandidate = (candidate) {
          if (!stale() && candidate.candidate != null) {
            onIceCandidate(candidate);
          }
        };

        pc.onConnectionState = (state) {
          if (stale()) return;
          connectionState = state;
          onPeerState(state);
        };

        for (final track in stream.getVideoTracks()) {
          await pc.addTrack(track, stream);
        }

        if (stale()) {
          await _stopCameraInternal();
          return false;
        }

        return true;
      } catch (error) {
        log('[WEBRTC] Camera start failed: $error');
        await _stopCameraInternal();
        return false;
      }
    });
  }

  Future<void> _disposeStream(MediaStream stream) async {
    for (final track in stream.getTracks()) {
      try {
        track.enabled = false;
        await track.stop();
      } catch (error) {
        log('[WEBRTC] Track stop failed: $error');
      }
    }

    await stream.dispose();
  }

  Future<void> _cleanupLocalStream() async {
    final stream = localStream;
    localStream = null;

    if (_rendererInitialized) {
      localRenderer.srcObject = null;
    }

    if (stream != null) {
      await _disposeStream(stream);
    }
  }

  void _invalidate() {
    _pcGeneration++;

    for (final track in localStream?.getVideoTracks() ?? []) {
      track.enabled = false;
    }
  }

  Future<void> stopCamera() {
    _invalidate();
    return _enqueue(_stopCameraInternal);
  }

  Future<void> _stopCameraInternal() async {
    final pc = peerConnection;
    peerConnection = null;

    remoteDescriptionSet = false;
    _hasLocalOffer = false;
    _isSettingRemoteAnswer = false;
    connectionState = null;
    pendingCandidates.clear();

    try {
      await _cleanupLocalStream();
    } finally {
      if (pc != null) {
        await pc.close();
        await pc.dispose();
      }
    }

    log('[WEBRTC] Camera resources released');
  }

  Future<void> dispose() {
    _invalidate();

    return _enqueue(() async {
      await _stopCameraInternal();

      if (_rendererInitialized) {
        await localRenderer.dispose();
        _rendererInitialized = false;
      }

      log('[WEBRTC] Service disposed');
    });
  }
}