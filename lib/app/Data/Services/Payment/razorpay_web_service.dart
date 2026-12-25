import 'razorpay_web_stub.dart'
    if (dart.library.js_interop) 'razorpay_web_impl.dart';

class RazorpayWebService {
  RazorpayWebService._();
  static final RazorpayWebService instance = RazorpayWebService._();

  Future<Map<String, String>> openCheckout({
    required String key,
    required int amountInPaise,
    required String currency,
    required String orderId,
    required String name,
    required String description,
    String? prefillContact,
    String? prefillEmail,
  }) {
    return openRazorpayWebCheckoutImpl(
      key: key,
      amountInPaise: amountInPaise,
      currency: currency,
      orderId: orderId,
      name: name,
      description: description,
      prefillContact: prefillContact,
      prefillEmail: prefillEmail,
    );
  }
}
