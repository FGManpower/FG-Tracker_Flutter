import 'dart:convert';

import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';

/// Media transport mode for 1-to-1 calling.
enum CallMediaEngineMode {
  p2pWebRtc,
  livekitSfu,
}

/// Compile-time toggle allowing instant rollback between P2P WebRTC and
/// LiveKit SFU media routing on Flutter clients without touching signaling.
const bool kPreferLivekit1to1Sfu =
    bool.fromEnvironment('ENABLE_LIVEKIT_1TO1', defaultValue: false);

/// Holds room credentials emitted by `/callSignaling` (`callCreated`, `newCall`,
/// `livekitCallAccepted`, `callAnswered`) or fetched from `/api/calls/livekit-token`.
class CallSfuRoomCredentials {
  const CallSfuRoomCredentials({
    required this.roomName,
    required this.wsUrl,
    required this.token,
  });

  final String roomName;
  final String wsUrl;
  final String token;

  bool get isComplete =>
      roomName.trim().isNotEmpty &&
      wsUrl.trim().isNotEmpty &&
      token.trim().isNotEmpty;

  static CallSfuRoomCredentials? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    Map<String, dynamic> map = Map<String, dynamic>.from(raw);
    if (map['callData'] is String && (map['callData'] as String).isNotEmpty) {
      try {
        final decoded = jsonDecode(map['callData'] as String);
        if (decoded is Map) {
          map = <String, dynamic>{...Map<String, dynamic>.from(decoded), ...map};
        }
      } catch (_) {}
    }

    final String room =
        (map['livekitRoom'] ?? map['livekit_room'] ?? map['roomName'] ?? map['room'] ?? '')
            .toString()
            .trim();
    final String wsUrl =
        (map['livekitWsUrl'] ?? map['livekit_ws_url'] ?? map['wsUrl'] ?? Urls.livekitWsUrl)
            .toString()
            .trim();
    final String token =
        (map['livekitToken'] ?? map['livekit_token'] ?? map['token'] ?? '')
            .toString()
            .trim();

    if (room.isEmpty && token.isEmpty) return null;
    return CallSfuRoomCredentials(
      roomName: room,
      wsUrl: wsUrl.isEmpty ? Urls.livekitWsUrl : wsUrl,
      token: token,
    );
  }
}

/// Abstract media engine contract allowing 1-to-1 calls and screen-sharing
/// to switch cleanly between `flutter_webrtc` P2P and LiveKit SFU rooms.
abstract class CallSfuBridge {
  Future<bool> connect({
    required CallSfuRoomCredentials credentials,
    required bool isVideo,
  });

  Future<void> setMicrophoneEnabled(bool enabled);

  Future<void> setCameraEnabled(bool enabled);

  Future<void> setScreenShareEnabled(bool enabled);

  Future<void> disconnect();
}

class CallMediaTransportState {
  CallMediaEngineMode mode = CallMediaEngineMode.p2pWebRtc;
  CallSfuRoomCredentials? credentials;
  CallSfuBridge? sfuBridge;

  bool get isSfuActive =>
      mode == CallMediaEngineMode.livekitSfu &&
      credentials?.isComplete == true &&
      sfuBridge != null;

  void capturePayload(dynamic data) {
    final CallSfuRoomCredentials? parsed = CallSfuRoomCredentials.tryParse(data);
    if (parsed == null) return;
    final String nextRoom =
        parsed.roomName.isNotEmpty ? parsed.roomName : (credentials?.roomName ?? '');
    final String nextUrl =
        parsed.wsUrl.isNotEmpty ? parsed.wsUrl : (credentials?.wsUrl ?? Urls.livekitWsUrl);
    final String nextToken =
        parsed.token.isNotEmpty ? parsed.token : (credentials?.token ?? '');

    credentials = CallSfuRoomCredentials(
      roomName: nextRoom,
      wsUrl: nextUrl,
      token: nextToken,
    );

    if (kPreferLivekit1to1Sfu && credentials!.isComplete && sfuBridge != null) {
      mode = CallMediaEngineMode.livekitSfu;
    }
  }

  Future<CallSfuRoomCredentials?> ensureTokenForCall(String callId) async {
    if (credentials?.isComplete == true) return credentials;
    final cleanId = callId.replaceFirst(RegExp(r'^call_'), '').trim();
    if (cleanId.isEmpty) return credentials;
    try {
      final response = await HttpUtil().Authpost(
        Urls.livekitToken,
        data: <String, dynamic>{'callId': cleanId},
      );
      if (response is Map) {
        final dynamic payload = response['data'] ?? response;
        final CallSfuRoomCredentials? fetched =
            CallSfuRoomCredentials.tryParse(payload);
        if (fetched != null) {
          credentials = fetched;
        }
      }
    } catch (_) {}
    return credentials;
  }

  Future<void> dispose() async {
    try {
      await sfuBridge?.disconnect();
    } catch (_) {}
    credentials = null;
    mode = CallMediaEngineMode.p2pWebRtc;
  }
}
