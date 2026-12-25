import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('Razorpay')
extension type _RazorpayJs._(JSObject _) implements JSObject {
  external factory _RazorpayJs(JSObject options);
  external void open();
}

Future<Map<String, String>> openRazorpayWebCheckoutImpl({
  required String key,
  required int amountInPaise,
  required String currency,
  required String orderId,
  required String name,
  required String description,
  String? prefillContact,
  String? prefillEmail,
}) {
  final completer = Completer<Map<String, String>>();

  final options = JSObject();
  options['key'] = key.toJS;
  options['amount'] = amountInPaise.toJS;
  options['currency'] = currency.toJS;
  options['order_id'] = orderId.toJS;
  options['name'] = name.toJS;
  options['description'] = description.toJS;

  final prefill = JSObject();
  if (prefillContact != null && prefillContact.isNotEmpty) {
    prefill['contact'] = prefillContact.toJS;
  }
  if (prefillEmail != null && prefillEmail.isNotEmpty) {
    prefill['email'] = prefillEmail.toJS;
  }
  options['prefill'] = prefill;

  options['handler'] = ((JSObject response) {
    if (!completer.isCompleted) {
      completer.complete({
        'razorpay_payment_id': (response['razorpay_payment_id'] as JSString?)?.toDart ?? '',
        'razorpay_order_id': (response['razorpay_order_id'] as JSString?)?.toDart ?? orderId,
        'razorpay_signature': (response['razorpay_signature'] as JSString?)?.toDart ?? '',
      });
    }
  }).toJS;

  final modal = JSObject();
  modal['ondismiss'] = (() {
    if (!completer.isCompleted) {
      completer.completeError(Exception('Payment cancelled by user'));
    }
  }).toJS;
  options['modal'] = modal;

  final rzp = _RazorpayJs(options);
  rzp.open();
  return completer.future;
}
