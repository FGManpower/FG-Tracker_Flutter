import 'dart:typed_data';
import 'web_qr_image_decoder_stub.dart'
    if (dart.library.js_interop) 'web_qr_image_decoder_web.dart' as impl;

/// Decodes a QR code from uploaded image bytes on Flutter Web using jsQR +
/// browser HTML5 Canvas (no camera, no native ML Kit).
Future<String?> decodeQrFromImageBytes(
  Uint8List bytes, {
  String mimeType = 'image/png',
}) =>
    impl.decodeQrFromImageBytes(bytes, mimeType: mimeType);
