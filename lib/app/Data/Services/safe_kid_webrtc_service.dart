import 'dart:developer';

import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

typedef IceCandidateCallback = void Function(
    RTCIceCandidate candidate,
    );

typedef RemoteTrackCallback = void Function(
    MediaStream stream,
    );

typedef PeerStateCallback = void Function(
    RTCPeerConnectionState state,
    );

class SafeKidWebRtcService {
  RTCPeerConnection? peerConnection;

  final RTCVideoRenderer remoteRenderer = RTCVideoRenderer();

  final List<RTCIceCandidate> pendingCandidates = <RTCIceCandidate>[];

  bool remoteDescriptionSet = false;

  bool _rendererInitialized = false;
  int _generation = 0;
  Future<void>? _creating;

  Future<void> initialize() async {
    if (_rendererInitialized) return;

    await remoteRenderer.initialize();
    _rendererInitialized = true;
  }

  Future<void> createParentPeer({
    required IceCandidateCallback onIceCandidate,
    required RemoteTrackCallback onRemoteTrack,
    required PeerStateCallback onPeerState,
  }) {
    final pending = _creating;
    if (pending != null) return pending;

    if (peerConnection != null && !remoteDescriptionSet) {
      return Future<void>.value();
    }

    late final Future<void> operation;
    operation = _createPeer(
      onIceCandidate: onIceCandidate,
      onRemoteTrack: onRemoteTrack,
      onPeerState: onPeerState,
    ).whenComplete(() {
      if (identical(_creating, operation)) _creating = null;
    });

    return _creating = operation;
  }

  Future<void> _createPeer({
    required IceCandidateCallback onIceCandidate,
    required RemoteTrackCallback onRemoteTrack,
    required PeerStateCallback onPeerState,
  }) async {
    final old = peerConnection;
    peerConnection = null;
    remoteDescriptionSet = false;
    remoteRenderer.srcObject = null;

    final generation = _generation;
    await old?.close();

    final pc = await createPeerConnection({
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
    });

    if (generation != _generation) {
      await pc.close();
      return;
    }

    pc.onTrack = (event) {
      if (generation == _generation && event.streams.isNotEmpty) {
        remoteRenderer.srcObject = event.streams.first;
        onRemoteTrack(event.streams.first);
      }
    };

    pc.onIceCandidate = (candidate) {
      if (generation == _generation) onIceCandidate(candidate);
    };

    pc.onConnectionState = (state) {
      if (generation == _generation) onPeerState(state);
    };

    peerConnection = pc;
  }

  Future<void> setRemoteOffer({
    required String sdp,
    required String type,
  }) async {
    final pc = peerConnection;

    if (pc == null) {
      throw Exception('Peer connection is not initialized');
    }

    await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
    remoteDescriptionSet = true;
    await flushPendingCandidates();
  }

  Future<Map<String, dynamic>> createAnswer() async {
    final pc = peerConnection;

    if (pc == null) {
      throw Exception('Peer connection is not initialized');
    }

    final answer = await pc.createAnswer({
      'offerToReceiveAudio': false,
      'offerToReceiveVideo': true,
    });

    await pc.setLocalDescription(answer);

    return Map<String, dynamic>.from(answer.toMap() as Map);
  }

  Future<void> setRemoteAnswer({
    required String sdp,
    required String type,
  }) async {
    final pc = peerConnection;
    if (pc == null) return;

    await pc.setRemoteDescription(RTCSessionDescription(sdp, type));
    remoteDescriptionSet = true;
    await flushPendingCandidates();
  }

  Future<void> addIceCandidate(RTCIceCandidate candidate) async {
    if (peerConnection == null || !remoteDescriptionSet) {
      pendingCandidates.add(candidate);
      return;
    }

    await _apply(candidate);
  }

  Future<void> flushPendingCandidates() async {
    if (peerConnection == null) return;

    // Copy first: new candidates can arrive while we await.
    final candidates = List<RTCIceCandidate>.from(pendingCandidates);
    pendingCandidates.clear();

    for (final candidate in candidates) {
      await _apply(candidate);
    }
  }

  Future<void> _apply(RTCIceCandidate candidate) async {
    try {
      await peerConnection?.addCandidate(candidate);
    } catch (error) {
      log('[WEBRTC] ICE candidate skipped: $error');
    }
  }

  Future<void> close() async {
    _generation++;
    _creating = null;

    final pc = peerConnection;
    peerConnection = null;
    remoteDescriptionSet = false;
    pendingCandidates.clear();

    if (_rendererInitialized) remoteRenderer.srcObject = null;

    await pc?.close();
  }

  Future<void> dispose() async {
    await close();

    if (_rendererInitialized) {
      _rendererInitialized = false;
      await remoteRenderer.dispose();
    }
  }
}