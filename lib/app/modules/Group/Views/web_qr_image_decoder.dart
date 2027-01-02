import 'dart:js_interop';
import 'dart:typed_data';

@JS('fgDecodeQrBytes')
external JSPromise<JSString?> _jsDecodeQrBytes(JSUint8Array bytes, JSString mimeType);

/// Decodes a QR code from uploaded image bytes on Flutter Web using jsQR +
/// browser HTML5 Canvas (no camera, no native ML Kit).
Future<String?> decodeQrFromImageBytes(
  Uint8List bytes, {
  String mimeType = 'image/png',
}) async {
  try {
    final result = await _jsDecodeQrBytes(bytes.toJS, mimeType.toJS).toDart;
    final decoded = result?.toDart.trim();
    if (decoded == null || decoded.isEmpty) return null;
    return decoded;
  } catch (_) {
    return null;
  }
}
