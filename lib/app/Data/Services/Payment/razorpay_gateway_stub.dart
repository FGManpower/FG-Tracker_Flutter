import 'package:flutter/foundation.dart';
import 'platform_razorpay_gateway.dart';

class RazorpayGatewayStub implements PlatformRazorpayGateway {
  ValueChanged<PlatformPaymentFailure>? _onError;

  @override
  void init({
    required ValueChanged<PlatformPaymentSuccess> onSuccess,
    required ValueChanged<PlatformPaymentFailure> onError,
    VoidCallback? onExternalWallet,
  }) {
    _onError = onError;
  }

  @override
  void open(Map<String, dynamic> options) {
    _onError?.call(const PlatformPaymentFailure(
      code: -1,
      message: 'External checkout is not available on iOS. Use Apple In-App Purchase.',
    ));
  }

  @override
  void clear() {
    _onError = null;
  }
}

PlatformRazorpayGateway createPlatformRazorpayGateway() =>
    RazorpayGatewayStub();
