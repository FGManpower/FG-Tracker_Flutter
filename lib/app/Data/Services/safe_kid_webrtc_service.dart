
import "package:fgtracker/app/Core/constant/urls.dart";
import "package:flutter_webrtc/flutter_webrtc.dart";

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

  final RTCVideoRenderer remoteRenderer =
  RTCVideoRenderer();

  final List<RTCIceCandidate> pendingCandidates =
  <RTCIceCandidate>[];

  bool remoteDescriptionSet = false;

  Future<void> initialize() async {
    await remoteRenderer.initialize();
  }

  Future<void> createParentPeer({
    required IceCandidateCallback onIceCandidate,
    required RemoteTrackCallback onRemoteTrack,
    required PeerStateCallback onPeerState,
  }) async {
    await close();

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

    peerConnection!.onTrack = (event) {
      if (event.streams.isNotEmpty) {
        remoteRenderer.srcObject =
            event.streams.first;

        onRemoteTrack(event.streams.first);
      }
    };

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

  Future<void> setRemoteOffer({
    required String sdp,
    required String type,
  }) async {
    if (peerConnection == null) {
      throw Exception(
        "Peer connection is not initialized",
      );
    }

    await peerConnection!.setRemoteDescription(
      RTCSessionDescription(sdp, type),
    );

    remoteDescriptionSet = true;

    await flushPendingCandidates();
  }

  Future<Map<String, dynamic>> createAnswer() async {
    if (peerConnection == null) {
      throw Exception(
        "Peer connection is not initialized",
      );
    }

    final answer =
    await peerConnection!.createAnswer({
      "offerToReceiveAudio": false,
      "offerToReceiveVideo": true,
    });

    await peerConnection!.setLocalDescription(
      answer,
    );

    return answer.toMap();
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

    await flushPendingCandidates();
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

  Future<void> flushPendingCandidates() async {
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

  Future<void> close() async {
    remoteRenderer.srcObject = null;

    if (peerConnection != null) {
      await peerConnection!.close();
      peerConnection = null;
    }

    remoteDescriptionSet = false;
    pendingCandidates.clear();
  }

  Future<void> dispose() async {
    await close();
    await remoteRenderer.dispose();
  }
}