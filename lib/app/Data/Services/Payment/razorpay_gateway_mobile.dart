import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'platform_razorpay_gateway.dart';

class RazorpayGatewayImpl implements PlatformRazorpayGateway {
  Razorpay? _razorpay;

  @override
  void init({
    required ValueChanged<PlatformPaymentSuccess> onSuccess,
    required ValueChanged<PlatformPaymentFailure> onError,
    VoidCallback? onExternalWallet,
  }) {
    _razorpay?.clear();
    _razorpay = Razorpay();
    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse r) {
      onSuccess(PlatformPaymentSuccess(
        paymentId: r.paymentId,
        orderId: r.orderId,
        signature: r.signature,
      ));
    });
    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse r) {
      onError(PlatformPaymentFailure(
        code: r.code,
        message: r.message,
      ));
    });
    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {
      onExternalWallet?.call();
    });
  }

  @override
  void open(Map<String, dynamic> options) {
    _razorpay?.open(options);
  }

  @override
  void clear() {
    _razorpay?.clear();
    _razorpay = null;
  }
}

PlatformRazorpayGateway createPlatformRazorpayGateway() =>
    RazorpayGatewayImpl();
