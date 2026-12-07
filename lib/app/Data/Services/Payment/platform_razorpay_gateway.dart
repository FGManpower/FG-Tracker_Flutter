import 'package:flutter/foundation.dart';

class PlatformPaymentSuccess {
  final String? paymentId;
  final String? orderId;
  final String? signature;

  const PlatformPaymentSuccess({
    this.paymentId,
    this.orderId,
    this.signature,
  });
}

class PlatformPaymentFailure {
  final int? code;
  final String? message;

  const PlatformPaymentFailure({
    this.code,
    this.message,
  });
}

abstract class PlatformRazorpayGateway {
  void init({
    required ValueChanged<PlatformPaymentSuccess> onSuccess,
    required ValueChanged<PlatformPaymentFailure> onError,
    VoidCallback? onExternalWallet,
  });

  void open(Map<String, dynamic> options);
  void clear();
}
