import 'dart:async';
import 'dart:developer';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

import 'surrounding_audio_events.dart';

class SurroundingAudioSocketService {
  IO.Socket? _socket;

  Future<void>? _connectionFuture;

  bool get isInitialized => _socket != null;

  bool get isConnected => _socket?.connected ?? false;

  IO.Socket get socket {
    final value = _socket;

    if (value == null) {
      throw StateError(
        'SurroundingAudioSocketService is not initialized',
      );
    }

    return value;
  }

  // ==================== INITIALIZE ====================

  void initialize() {
    if (_socket != null) return;

    final userId = Global.storageServices
        .get(PrefConst.userId)
        ?.toString();

    final token = Global.storageServices.getaccesstoken();

    if (userId == null ||
        userId.isEmpty ||
        token == null ||
        token.isEmpty) {
      throw StateError(
        'Surrounding Audio requires an authenticated user',
      );
    }

    final baseUrl = ConstRes.socketUrl.replaceFirst(
      RegExp(r'/+$'),
      '',
    );

    _socket = IO.io(
      '$baseUrl${SurroundingAudioEvents.namespace}',
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({
        'userId': userId,
        'token': token,
      })
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    _registerConnectionLogger();
  }

  // ==================== SOCKET LOGS ====================

  void _registerConnectionLogger() {
    socket.onConnect((_) {
      log('[SURROUNDING AUDIO] Socket connected');
    });

    socket.onDisconnect((_) {
      log('[SURROUNDING AUDIO] Socket disconnected');
    });

    socket.onConnectError((_) {
      log('[SURROUNDING AUDIO] Connection failed');
    });
  }

  // ==================== CONNECT ====================

  void connect() {
    initialize();

    if (!socket.connected) {
      socket.connect();
    }
  }

  // ==================== WAIT FOR CONNECTION ====================

  Future<void> waitUntilConnected({
    Duration timeout = const Duration(seconds: 15),
  }) {
    initialize();

    if (isConnected) {
      return Future<void>.value();
    }

    final pending = _connectionFuture;

    if (pending != null) {
      return pending;
    }

    late final Future<void> operation;

    operation = _waitForConnection(timeout).whenComplete(() {
      if (identical(_connectionFuture, operation)) {
        _connectionFuture = null;
      }
    });

    _connectionFuture = operation;

    return operation;
  }

  Future<void> _waitForConnection(Duration timeout) async {
    final currentSocket = socket;

    if (currentSocket.connected) return;

    final completer = Completer<void>();

    void connected(dynamic _) {
      if (!completer.isCompleted) {
        completer.complete();
      }
    }

    void failed(dynamic _) {
      if (!completer.isCompleted) {
        completer.completeError(
          StateError('Audio socket connection failed'),
        );
      }
    }

    currentSocket.on('connect', connected);
    currentSocket.on('connect_error', failed);
    currentSocket.on('disconnect', failed);

    try {
      final connection = completer.future.timeout(timeout);

      if (currentSocket.connected) {
        connected(null);
      } else {
        currentSocket.connect();
      }

      await connection;

      if (!identical(_socket, currentSocket) ||
          !currentSocket.connected) {
        throw StateError('Audio socket connection was closed');
      }
    } finally {
      currentSocket.off('connect', connected);
      currentSocket.off('connect_error', failed);
      currentSocket.off('disconnect', failed);
    }
  }

  // ==================== CONNECTION TEST ====================

  Future<void> testConnection() async {
    try {
      await waitUntilConnected();

      log(
        '[SURROUNDING AUDIO] Connection test successful',
      );
    } catch (error) {
      log(
        '[SURROUNDING AUDIO] Connection test failed: $error',
      );
    }
  }

  // ==================== DISCONNECT ====================

  void disconnect() {
    _socket?.disconnect();
  }

  // ==================== DISPOSE ====================

  void dispose() {
    final currentSocket = _socket;

    if (currentSocket == null) return;

    _socket = null;
    _connectionFuture = null;

    currentSocket.clearListeners();
    currentSocket.disconnect();
    currentSocket.dispose();

    log('[SURROUNDING AUDIO] Socket disposed');
  }
}