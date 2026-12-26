import 'dart:async';

import '../Services/Socket/surrounding_audio_events.dart';
import '../Services/Socket/surrounding_audio_socket_service.dart';

class SurroundingAudioRepository {
  final SurroundingAudioSocketService socketService;

  SurroundingAudioRepository({
    required this.socketService,
  });

  bool get isConnected => socketService.isConnected;

  // INITIALIZE SOCKET

  Future<void> initialize() async {
    await socketService.waitUntilConnected();
  }

  // COMMON ACKNOWLEDGEMENT HANDLER

  Future<dynamic> _emitWithAck(
      String event,
      Map<String, dynamic> payload, {
        Duration timeout = const Duration(seconds: 15),
      }) async {
    await socketService.waitUntilConnected();

    final completer = Completer<dynamic>();
    final currentSocket = socketService.socket;

    bool finished = false;

    void onDisconnect(dynamic _) {
      if (!finished && !completer.isCompleted) {
        completer.completeError(
          StateError(
            'Surrounding Audio socket disconnected',
          ),
        );
      }
    }

    currentSocket.on('disconnect', onDisconnect);

    try {
      if (!socketService.isConnected) {
        throw StateError(
          'Surrounding Audio socket is not connected',
        );
      }

      currentSocket.emitWithAck(
        event,
        payload,
        ack: (dynamic response) {
          if (!finished && !completer.isCompleted) {
            completer.complete(response);
          }
        },
      );

      return await completer.future.timeout(
        timeout,
        onTimeout: () {
          throw TimeoutException(
            'Surrounding Audio request timed out: $event',
            timeout,
          );
        },
      );
    } finally {
      finished = true;

      currentSocket.off(
        'disconnect',
        onDisconnect,
      );
    }
  }

  // COMMON ACK VALIDATION

  Map<String, dynamic> _validateAck(
      dynamic response,
      String event,
      ) {
    if (response is! Map) {
      throw StateError(
        'Invalid response received for $event',
      );
    }

    final data = Map<String, dynamic>.from(response);

    if (data['success'] != true) {
      throw StateError(
        data['message']?.toString() ??
            'Surrounding Audio request failed',
      );
    }

    return data;
  }

  // COMMON VALIDATION

  void _validateSessionId(String sessionId) {
    if (sessionId.trim().isEmpty) {
      throw ArgumentError('Invalid sessionId');
    }
  }

  void _validateGroupId(int groupId) {
    if (groupId <= 0) {
      throw ArgumentError('Invalid groupId');
    }
  }

  void _validateChildId(int childId) {
    if (childId <= 0) {
      throw ArgumentError('Invalid childId');
    }
  }

  void _validateSharingId(String sharingId) {
    if (sharingId.trim().isEmpty) {
      throw ArgumentError('Invalid sharingId');
    }
  }

  void _validateParticipants(
      Map<String, dynamic> data,
      ) {
    final parentId = data['parentId'];
    final childId = data['childId'];

    if (parentId is! int ||
        parentId <= 0 ||
        childId is! int ||
        childId <= 0 ||
        parentId == childId) {
      throw StateError(
        'Invalid session participants',
      );
    }
  }

  // CHILD: START SHARING AVAILABILITY
  //
  // Availability registration only.
  // This method does not access the microphone.

  Future<Map<String, dynamic>> startSharing({
    required int groupId,
  }) async {
    _validateGroupId(groupId);

    final response = await _emitWithAck(
      SurroundingAudioEvents.sharingStart,
      {
        'groupId': groupId,
      },
    );

    final data = _validateAck(
      response,
      SurroundingAudioEvents.sharingStart,
    );

    if (data['groupId'] != groupId) {
      throw StateError('Group ID mismatch');
    }

    if (data['enabled'] != true) {
      throw StateError('Sharing was not enabled');
    }

    final sharingId = data['sharingId'];

    if (sharingId is! String ||
        sharingId.trim().isEmpty) {
      throw StateError('Invalid sharingId');
    }

    _validateParticipants(data);

    return data;
  }

  // PARENT: GET CHILD SHARING STATUS

  Future<Map<String, dynamic>> getSharingStatus({
    required int groupId,
    required int childId,
  }) async {
    _validateGroupId(groupId);
    _validateChildId(childId);

    final response = await _emitWithAck(
      SurroundingAudioEvents.sharingStatus,
      {
        'groupId': groupId,
        'childId': childId,
      },
    );

    final data = _validateAck(
      response,
      SurroundingAudioEvents.sharingStatus,
    );

    if (data['sharing'] is! List) {
      throw StateError(
        'Invalid sharing response',
      );
    }

    return data;
  }

  // PARENT: REQUEST AUDIO SESSION

  Future<Map<String, dynamic>> requestSession({
    required int groupId,
    required int childId,
    String? sharingId,
  }) async {
    _validateGroupId(groupId);
    _validateChildId(childId);

    if (sharingId != null) {
      _validateSharingId(sharingId);
    }

    final payload = <String, dynamic>{
      'groupId': groupId,
      'childId': childId,
      if (sharingId != null)
        'sharingId': sharingId,
    };

    final response = await _emitWithAck(
      SurroundingAudioEvents.sessionRequest,
      payload,
    );

    final data = _validateAck(
      response,
      SurroundingAudioEvents.sessionRequest,
    );

    final sessionId = data['sessionId'];

    if (sessionId is! String ||
        sessionId.trim().isEmpty) {
      throw StateError('Invalid sessionId');
    }

    if (data['groupId'] != groupId) {
      throw StateError('Group ID mismatch');
    }

    if (data['childId'] != childId) {
      throw StateError('Child ID mismatch');
    }

    _validateParticipants(data);

    final status = data['status'];

    if (status != 'PENDING' &&
        status != 'ACCEPTED') {
      throw StateError(
        'Invalid audio session status',
      );
    }

    final responseSharingId = data['sharingId'];

    if (responseSharingId != null) {
      if (responseSharingId is! String ||
          responseSharingId.trim().isEmpty) {
        throw StateError(
          'Invalid response sharingId',
        );
      }

      if (sharingId != null &&
          responseSharingId != sharingId) {
        throw StateError(
          'Sharing ID mismatch',
        );
      }
    }

    if (sharingId != null &&
        status == 'ACCEPTED' &&
        responseSharingId != sharingId) {
      throw StateError(
        'Accepted device could not be verified',
      );
    }

    // Backend ACCEPTED is not local microphone consent.
    // Local approval is handled by the child manager.

    return data;
  }

  // CHILD: ACCEPT LOCALLY APPROVED SESSION

  Future<Map<String, dynamic>> acceptSession({
    required String sessionId,
    required bool locallyApproved,
  }) async {
    _validateSessionId(sessionId);

    if (!locallyApproved) {
      throw StateError(
        'Local session approval is required',
      );
    }

    final response = await _emitWithAck(
      SurroundingAudioEvents.sessionAccept,
      {
        'sessionId': sessionId,
      },
    );

    final data = _validateAck(
      response,
      SurroundingAudioEvents.sessionAccept,
    );

    if (data['sessionId'] != sessionId) {
      throw StateError(
        'Session ID mismatch',
      );
    }

    if (data['status'] != 'ACCEPTED') {
      throw StateError(
        'Session was not accepted',
      );
    }

    final groupId = data['groupId'];

    if (groupId is! int || groupId <= 0) {
      throw StateError('Invalid groupId');
    }

    _validateParticipants(data);

    return data;
  }

  // CHILD: REJECT SESSION

  Future<Map<String, dynamic>> rejectSession({
    required String sessionId,
  }) async {
    _validateSessionId(sessionId);

    final response = await _emitWithAck(
      SurroundingAudioEvents.sessionReject,
      {
        'sessionId': sessionId,
      },
    );

    return _validateAck(
      response,
      SurroundingAudioEvents.sessionReject,
    );
  }

  // PARENT / CHILD: STOP SESSION

  Future<Map<String, dynamic>> stopSession({
    required String sessionId,
  }) async {
    _validateSessionId(sessionId);

    final response = await _emitWithAck(
      SurroundingAudioEvents.sessionStop,
      {
        'sessionId': sessionId,
      },
    );

    return _validateAck(
      response,
      SurroundingAudioEvents.sessionStop,
    );
  }

  // CHILD: STOP SHARING

  Future<Map<String, dynamic>> stopSharing({
    required int groupId,
  }) async {
    _validateGroupId(groupId);

    final response = await _emitWithAck(
      SurroundingAudioEvents.sharingStop,
      {
        'groupId': groupId,
      },
    );

    if (response is! Map) {
      throw StateError(
        'Invalid sharing stop response',
      );
    }

    final data = Map<String, dynamic>.from(response);

    // Backend may stop sharing even when
    // authentication has expired.

    if (data['stopped'] == true &&
        data['enabled'] == false) {
      return data;
    }

    throw StateError(
      data['message']?.toString() ??
          'Unable to confirm sharing stopped',
    );
  }

  // COMMON WEBRTC SIGNAL HANDLER

  Future<Map<String, dynamic>> _sendSignal({
    required String event,
    required String sessionId,
    required Map<String, dynamic> signal,
  }) async {
    _validateSessionId(sessionId);

    if (!isConnected) {
      throw StateError(
        'Cannot send signal while disconnected',
      );
    }

    if (signal.isEmpty) {
      throw ArgumentError(
        'Invalid WebRTC signal',
      );
    }

    final response = await _emitWithAck(
      event,
      {
        'sessionId': sessionId,
        'signal': signal,
      },
    );

    return _validateAck(
      response,
      event,
    );
  }

  // CHILD: SEND WEBRTC OFFER
  //
  // Caller must verify current session consent
  // and active microphone notification.

  Future<Map<String, dynamic>> sendOffer({
    required String sessionId,
    required String sdp,
    required bool locallyApproved,
  }) async {
    _validateSessionId(sessionId);

    if (!locallyApproved) {
      throw StateError(
        'Local session approval is required',
      );
    }

    if (sdp.trim().isEmpty) {
      throw ArgumentError(
        'Invalid SDP offer',
      );
    }

    return _sendSignal(
      event: SurroundingAudioEvents.offer,
      sessionId: sessionId,
      signal: {
        'type': 'offer',
        'sdp': sdp,
      },
    );
  }

  // PARENT: SEND WEBRTC ANSWER

  Future<Map<String, dynamic>> sendAnswer({
    required String sessionId,
    required String sdp,
  }) async {
    _validateSessionId(sessionId);

    if (sdp.trim().isEmpty) {
      throw ArgumentError(
        'Invalid SDP answer',
      );
    }

    return _sendSignal(
      event: SurroundingAudioEvents.answer,
      sessionId: sessionId,
      signal: {
        'type': 'answer',
        'sdp': sdp,
      },
    );
  }

  // PARENT / CHILD: SEND ICE CANDIDATE

  Future<Map<String, dynamic>> sendIceCandidate({
    required String sessionId,
    required String candidate,
    required String? sdpMid,
    required int? sdpMLineIndex,
  }) async {
    _validateSessionId(sessionId);

    if (candidate.trim().isEmpty) {
      throw ArgumentError(
        'Invalid ICE candidate',
      );
    }

    if (sdpMLineIndex != null &&
        sdpMLineIndex < 0) {
      throw ArgumentError(
        'Invalid SDP media line index',
      );
    }

    if ((sdpMid == null || sdpMid.isEmpty) &&
        sdpMLineIndex == null) {
      throw ArgumentError(
        'ICE candidate media identifier is required',
      );
    }

    return _sendSignal(
      event: SurroundingAudioEvents.iceCandidate,
      sessionId: sessionId,
      signal: {
        'candidate': candidate,
        'sdpMid': sdpMid,
        'sdpMLineIndex': sdpMLineIndex,
      },
    );
  }

  // REGISTER SOCKET EVENT LISTENER

  void onEvent(
      String event,
      void Function(dynamic) callback,
      ) {
    socketService.initialize();

    socketService.socket.on(
      event,
      callback,
    );
  }

  // REMOVE SOCKET EVENT LISTENER

  void offEvent(
      String event,
      void Function(dynamic) callback,
      ) {
    if (!socketService.isInitialized) return;

    socketService.socket.off(
      event,
      callback,
    );
  }

  // DISPOSE SOCKET

  void dispose() {
    socketService.dispose();
  }
}