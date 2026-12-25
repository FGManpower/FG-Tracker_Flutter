import 'dart:async';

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
  throw UnsupportedError('RazorpayWebService is only supported on Flutter Web.');
}
