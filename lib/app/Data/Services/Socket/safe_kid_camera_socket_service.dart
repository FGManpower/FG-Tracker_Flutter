import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/Messages/Controller/MessageController.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;

typedef SafeKidSocketCallback = void Function(
  Map<String, dynamic> data,
);

class SafeKidCameraSocketService {
  IO.Socket? _socket;

  SafeKidCameraSocketService();

  IO.Socket get socket {
    final value = _socket;

    if (value == null) {
      throw StateError(
        'SafeKidCameraSocketService has not been initialized. '
        'Call initialize() before using the socket.',
      );
    }

    return value;
  }

  bool get isInitialized => _socket != null;

  bool get isConnected => _socket?.connected ?? false;

  void initialize() {
    if (_socket != null) {
      return;
    }

    final userId = Global.storageServices
        .get(PrefConst.userId)
        ?.toString();

    final token = Global.storageServices.getaccesstoken();

    if (userId == null ||
        userId.isEmpty ||
        token == null ||
        token.isEmpty) {
      throw StateError(
        'Safe Kid socket requires an authenticated user.',
      );
    }

    _socket = IO.io(
      "${ConstRes.socketUrl}/safeKidNamespace",
      IO.OptionBuilder()
          .setTransports(["websocket"])
          .setAuth({
        "userId": userId,
        "token": token,
      })
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );

    _registerSocketLogger();
  }

  void connect() {
    initialize();
    log("SocketConnnectSuccessfulljdslafjlaskfjlsad");
    if (!socket.connected) {
      socket.connect();
    }
  }

  void onConnect(
    void Function() callback,
  ) {
    initialize();

    socket.onConnect((_) {
      log("SocketConnnectSuccessfull");
      callback();
    });

  }


  void _registerSocketLogger() {
    socket.onAny((event, data) {
      log('''
╔══════════════════════════════════════
║ 📥 INCOMING SOCKET EVENT
╠══════════════════════════════════════
║ Namespace : /safeKidNamespace
║ Event     : $event
║ Data      : $data
║ Connected : ${socket.connected}
╚══════════════════════════════════════
''');
    });
  }

  void onDisconnect(
    void Function(dynamic reason) callback,
  ) {
    initialize();

    socket.onDisconnect(callback);
  }

  void onError(
    void Function(dynamic error) callback,
  ) {
    initialize();

    socket.onConnectError(callback);
  }

  void onEvent(
    String event,
    SafeKidSocketCallback callback,
  ) {
    initialize();

    socket.on(event, (dynamic data) {
      callback(_map(data));
    });

  }

  void offEvent(String event) {
    if (_socket == null) {
      return;
    }

    socket.off(event);
  }

  void emit(
    String event,
    Map<String, dynamic> data,
  ) {
    initialize();

    socket.emit(event, data);
  }

  void requestSession(
    String sessionId,
  ) {
    emit(
      "cameraSessionRequest",
      {
        "sessionId": sessionId,
      },
    );
  }

  void acceptSession({
    required String sessionId,
    required String cameraState,
  }) {
    emit(
      "cameraSessionAccept",
      {
        "sessionId": sessionId,
        "cameraState": cameraState,
      },
    );
  }

  void rejectSession({
    required String sessionId,
    required String reason,
  }) {
    emit(
      "cameraSessionReject",
      {
        "sessionId": sessionId,
        "reason": reason,
      },
    );
  }

  void stopSession({
    required String sessionId,
    required String reason,
  }) {
    emit(
      "cameraSessionStop",
      {
        "sessionId": sessionId,
        "reason": reason,
      },
    );
  }

  void switchCamera({
    required String sessionId,
    required String camera,
  }) {
    emit(
      "cameraSwitchRequest",
      {
        "sessionId": sessionId,
        "camera": camera,
      },
    );
  }

  void sendOffer({
    required String sessionId,
    required Map<String, dynamic> offer,
  }) {
    emit(
      "cameraOffer",
      {
        "sessionId": sessionId,
        "offer": offer,
      },
    );
  }

  void sendAnswer({
    required String sessionId,
    required Map<String, dynamic> answer,
  }) {
    emit(
      "cameraAnswer",
      {
        "sessionId": sessionId,
        "answer": answer,
      },
    );
  }

  void sendIceCandidate({
    required String sessionId,
    required Map<String, dynamic> candidate,
  }) {
    emit(
      "cameraIceCandidate",
      {
        "sessionId": sessionId,
        "candidate": candidate,
      },
    );
  }

  void sendCameraState({
    required String sessionId,
    required String cameraState,
    String? reason,
  }) {
    emit(
      "cameraStateChanged",
      {
        "sessionId": sessionId,
        "cameraState": cameraState,
        if (reason != null) "reason": reason,
      },
    );
  }

  void notifySessionConnected(
    String sessionId,
  ) {
    emit(
      "cameraSessionConnected",
      {
        "sessionId": sessionId,
      },
    );
  }

  void dispose() {
    if (_socket == null) {
      return;
    }
    socket.clearListeners();
    socket.disconnect();
    socket.dispose();

    _socket = null;
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map<String, dynamic>) {
      return value;
    }

    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }

    return <String, dynamic>{};
  }
}
