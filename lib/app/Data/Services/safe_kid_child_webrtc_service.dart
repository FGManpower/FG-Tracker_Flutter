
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

  final RTCVideoRenderer localRenderer =
  RTCVideoRenderer();

  final List<RTCIceCandidate> pendingCandidates =
  <RTCIceCandidate>[];

  bool remoteDescriptionSet = false;

  Future<void> initialize() async {
    await localRenderer.initialize();
  }

  Future<void> startCamera({
    required bool frontCamera,
    required ChildIceCandidateCallback
    onIceCandidate,
    required ChildPeerStateCallback onPeerState,
  }) async {
    await stopCamera();

    final facingMode =
    frontCamera ? "user" : "environment";

    localStream =
    await navigator.mediaDevices.getUserMedia({
      "audio": false,
      "video": {
        "facingMode": facingMode,
        "width": {
          "ideal": 1280,
        },
        "height": {
          "ideal": 720,
        },
        "frameRate": {
          "ideal": 30,
        },
      },
    });

    localRenderer.srcObject = localStream;

    peerConnection =
    await createPeerConnection({
      "sdpSemantics": "unified-plan",
      'iceServers': [
        {
          'urls': ['stun:stun.l.google.com:19302']
        },
        {
          'urls': Urls.rtcUrl,
          'username': Urls.rtcUserName,
          'credential': Urls.rtcCredential,
        }
      ],
      'iceTransportPolicy': 'all',
    });

    for (final track in localStream!.getTracks()) {
      await peerConnection!.addTrack(
        track,
        localStream!,
      );
    }

    peerConnection!.onIceCandidate = (
        RTCIceCandidate candidate,
        ) {
      onIceCandidate(candidate);
    };

    peerConnection!.onConnectionState = (
        RTCPeerConnectionState state,
        ) {
      onPeerState(state);
    };

    remoteDescriptionSet = false;
    pendingCandidates.clear();
  }

  Future<Map<String, dynamic>> createOffer() async {
    if (peerConnection == null) {
      throw Exception(
        "Child peer connection is not initialized",
      );
    }

    final offer =
    await peerConnection!.createOffer({
      "offerToReceiveAudio": false,
      "offerToReceiveVideo": false,
    });

    await peerConnection!.setLocalDescription(
      offer,
    );

    return offer.toMap();
  }

  Future<void> setRemoteAnswer({
    required String sdp,
    required String type,
  }) async {
    if (peerConnection == null) {
      return;
    }

    await peerConnection!.setRemoteDescription(
      RTCSessionDescription(sdp, type),
    );

    remoteDescriptionSet = true;

    await _flushPendingCandidates();
  }

  Future<void> addIceCandidate(
      RTCIceCandidate candidate,
      ) async {
    if (peerConnection == null ||
        !remoteDescriptionSet) {
      pendingCandidates.add(candidate);
      return;
    }

    await peerConnection!.addCandidate(
      candidate,
    );
  }

  Future<void> _flushPendingCandidates() async {
    if (peerConnection == null) {
      return;
    }

    for (final candidate
    in pendingCandidates) {
      await peerConnection!.addCandidate(
        candidate,
      );
    }

    pendingCandidates.clear();
  }

  Future<void> switchCamera() async {
    final tracks =
        localStream?.getVideoTracks() ?? [];

    if (tracks.isEmpty) {
      return;
    }

    await Helper.switchCamera(tracks.first);
  }

  Future<void> setCameraEnabled(
      bool enabled,
      ) async {
    final tracks =
        localStream?.getVideoTracks() ?? [];

    for (final track in tracks) {
      track.enabled = enabled;
    }
  }

  Future<void> stopCamera() async {
    for (final track
    in localStream?.getTracks() ?? []) {
      await track.stop();
    }

    await localStream?.dispose();
    localStream = null;

    localRenderer.srcObject = null;

    if (peerConnection != null) {
      await peerConnection!.close();
      peerConnection = null;
    }

    remoteDescriptionSet = false;
    pendingCandidates.clear();
  }

  Future<void> dispose() async {
    await stopCamera();
    await localRenderer.dispose();
  }
}