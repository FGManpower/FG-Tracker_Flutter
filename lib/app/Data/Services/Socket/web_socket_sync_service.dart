import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:fgtracker/app/Core/constant/const_res.dart';

/// Manages all Web-safe Socket.IO connections (/chat, /privateChat, /location observer)
/// using the linked Web Companion JWT and enforces instant remote revocation.
class WebSocketSyncService extends GetxService {
  static WebSocketSyncService get instance =>
      Get.isRegistered<WebSocketSyncService>()
          ? Get.find<WebSocketSyncService>()
          : Get.put(WebSocketSyncService());

  io.Socket? _chatSocket;
  io.Socket? _privateSocket;
  io.Socket? _locationSocket;
  io.Socket? _callSocket;
  io.Socket? _groupCallSocket;
  io.Socket? _walkieSocket;
  io.Socket? _statusSocket;

  final RxBool isChatConnected = false.obs;
  final RxBool isPrivateConnected = false.obs;
  final RxBool isLocationObserverConnected = false.obs;
  final RxBool isCallConnected = false.obs;
  final RxBool isWalkieConnected = false.obs;
  final RxBool isStatusConnected = false.obs;

  final StreamController<Map<String, dynamic>> _messageCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<void> _chatListUpdatedCtrl =
      StreamController<void>.broadcast();
  final StreamController<String> _sessionRevokedCtrl =
      StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _locationUpdateCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _safeEventCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _callEventCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _walkieEventCtrl =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<Map<String, dynamic>> _statusEventCtrl =
      StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get onIncomingMessage => _messageCtrl.stream;
  Stream<void> get onChatListUpdated => _chatListUpdatedCtrl.stream;
  Stream<String> get onSessionRevoked => _sessionRevokedCtrl.stream;
  Stream<Map<String, dynamic>> get onLocationUpdate => _locationUpdateCtrl.stream;
  Stream<Map<String, dynamic>> get onSafeEvent => _safeEventCtrl.stream;
  Stream<Map<String, dynamic>> get onCallEvent => _callEventCtrl.stream;
  Stream<Map<String, dynamic>> get onWalkieEvent => _walkieEventCtrl.stream;
  Stream<Map<String, dynamic>> get onStatusEvent => _statusEventCtrl.stream;

  String? _activeUserId;
  String? _activeWebToken;

  void connectAll({
    required String webToken,
    required String userId,
    bool statusOnly = false,
  }) {
    disconnectAll();
    _activeUserId = userId;
    _activeWebToken = webToken;

    final baseOpts = io.OptionBuilder()
        .setTransports(['websocket', 'polling'])
        .setAuth({'token': webToken, 'clientType': 'web'})
        .setQuery({'token': webToken, 'userId': userId, 'clientType': 'web'})
        .disableAutoConnect()
        .enableReconnection()
        .build();

    // Status (/status) — active in both full and statusOnly launch mode.
    _statusSocket = io.io('${ConstRes.effectiveSocketUrl}/status', baseOpts);
    _statusSocket!.onConnect((_) {
      isStatusConnected.value = true;
      _statusSocket!.emit('join', {'userId': userId});
      _statusSocket!.emit('join_user', {'userId': userId});
    });
    _statusSocket!.onDisconnect((_) => isStatusConnected.value = false);
    for (final evt in const ['status:new', 'status:viewed', 'status:deleted']) {
      _statusSocket!.on(evt, (data) {
        if (!_statusEventCtrl.isClosed) {
          _statusEventCtrl.add({
            'event': evt,
            if (data is Map) ...Map<String, dynamic>.from(data),
          });
        }
      });
    }
    _attachRevocationListener(_statusSocket!);
    _statusSocket!.connect();

    if (statusOnly) return;

    // 1. Group Chat (/chat)
    _chatSocket = io.io('${ConstRes.effectiveSocketUrl}/chat', baseOpts);
    _chatSocket!.onConnect((_) {
      isChatConnected.value = true;
      _chatSocket!.emit('register', {'userId': userId});
      _chatSocket!.emit('join_user', {'userId': userId});
      _chatSocket!.emit('join_group_chat_list', {'userId': userId});
    });
    _chatSocket!.onDisconnect((_) => isChatConnected.value = false);
    for (final evt in ['receive_group_message', 'receive_message']) {
      _chatSocket!.on(evt, (data) {
        if (data is Map && !_messageCtrl.isClosed) {
          final raw = Map<String, dynamic>.from(data);
          final payload = raw['data'] is Map
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : raw;
          _messageCtrl.add({
            ...payload,
            '_scope': 'group',
          });
        }
      });
    }
    _chatSocket!.on('group_chat_list_updated', (_) {
      _chatListUpdatedCtrl.add(null);
    });
    _attachRevocationListener(_chatSocket!);
    _chatSocket!.connect();

    // 2. Private Chat (/privateChat)
    _privateSocket = io.io('${ConstRes.effectiveSocketUrl}/privateChat', baseOpts);
    _privateSocket!.onConnect((_) {
      isPrivateConnected.value = true;
      _privateSocket!.emit('register', {'userId': userId});
      _privateSocket!.emit('join_user', {'userId': userId});
    });
    _privateSocket!.onDisconnect((_) => isPrivateConnected.value = false);
    for (final evt in ['receive_private_message', 'receive_message']) {
      _privateSocket!.on(evt, (data) {
        if (data is Map && !_messageCtrl.isClosed) {
          final raw = Map<String, dynamic>.from(data);
          final payload = raw['data'] is Map
              ? Map<String, dynamic>.from(raw['data'] as Map)
              : raw;
          _messageCtrl.add({
            ...payload,
            '_scope': 'private',
          });
        }
      });
    }
    _privateSocket!.on('private_chat_updated', (_) {
      _chatListUpdatedCtrl.add(null);
    });
    _attachRevocationListener(_privateSocket!);
    _privateSocket!.connect();

    // 3. Location Observer (/location - read-only, never emits send-location)
    _locationSocket = io.io('${ConstRes.socketUrl}/location', baseOpts);
    _locationSocket!.onConnect((_) => isLocationObserverConnected.value = true);
    _locationSocket!.onDisconnect(
      (_) => isLocationObserverConnected.value = false,
    );
    for (final evt in [
      'group-location-update',
      'contact-location-update',
      'location-update',
      'send-location',
      'user-offline',
    ]) {
      _locationSocket!.on(evt, (data) {
        if (data is Map && !_locationUpdateCtrl.isClosed) {
          _locationUpdateCtrl.add({
            ...Map<String, dynamic>.from(data),
            '_event': evt,
          });
        }
      });
    }
    for (final evt in [
      'safe-zone-alert',
      'safe-route-alert',
      'safe-zone-live-update',
      'safe-route-live-update',
      'safe-zone-assigned',
      'safe-route-assigned',
    ]) {
      _locationSocket!.on(evt, (data) {
        if (data is Map && !_safeEventCtrl.isClosed) {
          _safeEventCtrl.add({
            ...Map<String, dynamic>.from(data),
            '_event': evt,
          });
        }
      });
    }
    _attachRevocationListener(_locationSocket!);
    _locationSocket!.connect();

    // 4. 1-to-1 Call & Screen Share Signaling (root namespace)
    final callOpts = io.OptionBuilder()
        .setTransports(['websocket', 'polling'])
        .setAuth({'token': webToken, 'clientType': 'web'})
        .setQuery({
          'token': webToken,
          'userId': userId,
          'callerId': userId,
          'clientType': 'web',
        })
        .disableAutoConnect()
        .enableReconnection()
        .build();

    _callSocket = io.io(ConstRes.socketUrl, callOpts);
    _callSocket!.onConnect((_) => isCallConnected.value = true);
    _callSocket!.onDisconnect((_) => isCallConnected.value = false);
    for (final evt in [
      'newCall',
      'callCreated',
      'callAccepted',
      'callRejected',
      'callEnded',
      'callCancelled',
      'missedCall',
      'screen_share_started',
      'screen_share_stopped',
      'screen_share_error',
    ]) {
      _callSocket!.on(evt, (data) {
        if (data is Map && !_callEventCtrl.isClosed) {
          _callEventCtrl.add({
            ...Map<String, dynamic>.from(data),
            '_event': evt,
          });
        }
      });
    }
    _attachRevocationListener(_callSocket!);
    _callSocket!.connect();

    // 5. Group Call Signaling (/groupCall)
    _groupCallSocket = io.io('${ConstRes.socketUrl}/groupCall', callOpts);
    for (final evt in [
      'group_call_started',
      'group_call_ended',
      'groupCallEnded',
      'group_call_participant_joined',
      'group_call_participant_left',
      'group_call_screen_share_started',
      'group_call_screen_share_stopped',
    ]) {
      _groupCallSocket!.on(evt, (data) {
        if (data is Map && !_callEventCtrl.isClosed) {
          _callEventCtrl.add({
            ...Map<String, dynamic>.from(data),
            '_event': evt,
          });
        }
      });
    }
    _attachRevocationListener(_groupCallSocket!);
    _groupCallSocket!.connect();
  }

  /// Connects /groupWalkie on-demand only when user opens the Walkie tab
  /// so Mobile Walkie-Talkie is never disturbed during normal Web browsing.
  void connectWalkie() {
    if (_walkieSocket != null && _walkieSocket!.connected) return;
    if (_activeWebToken == null || _activeUserId == null) return;

    final walkieOpts = io.OptionBuilder()
        .setTransports(['websocket', 'polling'])
        .setAuth({'token': _activeWebToken, 'clientType': 'web'})
        .setQuery({
          'token': _activeWebToken,
          'userId': _activeUserId,
          'clientType': 'web',
        })
        .disableAutoConnect()
        .enableReconnection()
        .build();

    _walkieSocket?.dispose();
    _walkieSocket = io.io('${ConstRes.socketUrl}/groupWalkie', walkieOpts);
    _walkieSocket!.onConnect((_) => isWalkieConnected.value = true);
    _walkieSocket!.onDisconnect((_) => isWalkieConnected.value = false);
    for (final evt in [
      'walkie_participants_update',
      'ptt_granted',
      'ptt_denied',
      'walkie_speaker_active',
      'walkie_speaker_stopped',
      'walkie_access_denied',
      'walkie_trial_update',
      'walkie_device_handoff',
      'walkie_webrtc_offer',
      'walkie_webrtc_answer',
      'walkie_webrtc_ice',
    ]) {
      _walkieSocket!.on(evt, (data) {
        if (data is Map && !_walkieEventCtrl.isClosed) {
          _walkieEventCtrl.add({
            ...Map<String, dynamic>.from(data),
            '_event': evt,
          });
        }
      });
    }
    _attachRevocationListener(_walkieSocket!);
    _walkieSocket!.connect();
  }

  void disconnectWalkie() {
    try {
      _walkieSocket?.dispose();
    } catch (_) {}
    _walkieSocket = null;
    isWalkieConnected.value = false;
  }

  void joinWalkieSession(String groupId) {
    _walkieSocket?.emit('join_walkie_session', {
      'groupId': int.tryParse(groupId) ?? groupId,
      'userId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
    });
  }

  void leaveWalkieSession(String groupId) {
    _walkieSocket?.emit('leave_walkie_session', {
      'groupId': int.tryParse(groupId) ?? groupId,
      'userId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
    });
  }

  void requestWalkiePtt(String groupId) {
    _walkieSocket?.emit('ptt_request', {
      'groupId': int.tryParse(groupId) ?? groupId,
      'userId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
    });
  }

  void releaseWalkiePtt(String groupId) {
    _walkieSocket?.emit('ptt_release', {
      'groupId': int.tryParse(groupId) ?? groupId,
      'userId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
    });
  }

  void emitCallReject({required String callId, required String callerId}) {
    _callSocket?.emit('rejectCall', {
      'callId': callId,
      'callerId': callerId,
      'userId': _activeUserId,
    });
  }

  void emitCallEnd({required String callId}) {
    _callSocket?.emit('endCall', {
      'callId': callId,
      'userId': _activeUserId,
    });
  }

  void emitScreenShareStart({required String callId, String? remoteUserId}) {
    _callSocket?.emit('start_screen_share', {
      'callId': callId,
      'userId': _activeUserId,
      if (remoteUserId != null) 'remoteUserId': remoteUserId,
    });
  }

  void emitScreenShareStop({required String callId, String? remoteUserId}) {
    _callSocket?.emit('stop_screen_share', {
      'callId': callId,
      'userId': _activeUserId,
      if (remoteUserId != null) 'remoteUserId': remoteUserId,
    });
  }

  void emitGroupScreenShareStart({required String callId}) {
    _groupCallSocket?.emit('start_group_screen_share', {
      'callId': callId,
      'userId': _activeUserId,
    });
  }

  void emitGroupScreenShareStop({required String callId}) {
    _groupCallSocket?.emit('stop_group_screen_share', {
      'callId': callId,
      'userId': _activeUserId,
    });
  }

  void joinGroupCallLink(String linkToken, void Function(dynamic)? ack) {
    _groupCallSocket?.emitWithAck('join_call_link', {'linkToken': linkToken}, ack: ack);
  }

  void _attachRevocationListener(io.Socket socket) {
    socket.on('web:session_revoked', (data) {
      final reason = (data is Map && data['reason'] != null)
          ? data['reason'].toString()
          : 'Web session was unlinked from your mobile device.';
      if (!_sessionRevokedCtrl.isClosed) {
        _sessionRevokedCtrl.add(reason);
      }
      disconnectAll();
    });
  }

  void joinGroupRoom(String groupId) {
    _chatSocket?.emit('join_group', {
      'groupId': groupId,
      'userId': _activeUserId,
    });
  }

  void joinPrivateRoom(String chatId) {
    _privateSocket?.emit('join_private_chat', {
      'chatId': chatId,
      'userId': _activeUserId,
    });
  }

  void sendGroupMessage({
    required String groupId,
    required String message,
  }) {
    _chatSocket?.emit('send_group_message', {
      'groupId': int.tryParse(groupId) ?? groupId,
      'senderId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
      'message': message,
      'messageType': 'text',
    });
  }

  void sendPrivateMessage({
    required String chatId,
    required String receiverId,
    required String message,
  }) {
    _privateSocket?.emit('send_message', {
      'chatId': int.tryParse(chatId) ?? chatId,
      'senderId': int.tryParse(_activeUserId ?? '') ?? _activeUserId,
      'receiverId': int.tryParse(receiverId) ?? receiverId,
      'message': message,
      'messageType': 'text',
    });
  }

  void disconnectAll() {
    for (final s in [
      _chatSocket,
      _privateSocket,
      _locationSocket,
      _callSocket,
      _groupCallSocket,
      _walkieSocket,
      _statusSocket,
    ]) {
      try {
        s?.dispose();
      } catch (e) {
        if (kDebugMode) debugPrint('WebSocketSync dispose error: $e');
      }
    }
    _chatSocket = null;
    _privateSocket = null;
    _locationSocket = null;
    _callSocket = null;
    _groupCallSocket = null;
    _walkieSocket = null;
    _statusSocket = null;
    isChatConnected.value = false;
    isPrivateConnected.value = false;
    isLocationObserverConnected.value = false;
    isCallConnected.value = false;
    isWalkieConnected.value = false;
    isStatusConnected.value = false;
  }

  @override
  void onClose() {
    disconnectAll();
    _messageCtrl.close();
    _chatListUpdatedCtrl.close();
    _sessionRevokedCtrl.close();
    _locationUpdateCtrl.close();
    _safeEventCtrl.close();
    _callEventCtrl.close();
    _walkieEventCtrl.close();
    _statusEventCtrl.close();
    super.onClose();
  }
}
