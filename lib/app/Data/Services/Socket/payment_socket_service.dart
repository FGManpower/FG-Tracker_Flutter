import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

class PaymentSocketService extends GetxService {
  io.Socket? _socket;
  final RxBool isConnected = false.obs;
  final Rxn<Map<String, dynamic>> onPaymentEvent = Rxn<Map<String, dynamic>>();

  void connect({String? baseUrl, String? token}) {
    final resolvedBaseUrl =
        (baseUrl ?? ConstRes.socketUrl).replaceAll(RegExp(r'/$'), '');
    final resolvedToken =
        token ?? Global.storageServices.getaccesstoken() ?? '';
    final namespaceUrl = '$resolvedBaseUrl/payments';

    _socket?.dispose();

    _socket = io.io(
      namespaceUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': resolvedToken})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket!.onConnect((_) {
      isConnected.value = true;
    });

    _socket!.onDisconnect((_) {
      isConnected.value = false;
    });

    void handlePaymentEvent(dynamic data) {
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        onPaymentEvent.value = map;
        onPaymentEvent.refresh();
      }
    }

    _socket!.on('payment:created', handlePaymentEvent);
    _socket!.on('payment:updated', handlePaymentEvent);
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    isConnected.value = false;
  }

  @override
  void onClose() {
    disconnect();
    super.onClose();
  }
}
