import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'web_permission_stub.dart'
    if (dart.library.js_interop) 'web_permission_impl.dart';

class WebPermissionService {
  WebPermissionService._();
  static final WebPermissionService instance = WebPermissionService._();

  String get notificationPermission => getBrowserNotificationPermissionImpl();

  Future<String> requestNotifications() =>
      requestBrowserNotificationPermissionImpl();

  Future<bool> requestMicAndCamera({bool video = true}) async {
    try {
      final stream = await navigator.mediaDevices.getUserMedia({
        'audio': true,
        'video': video,
      });
      for (final t in stream.getTracks()) {
        await t.stop();
      }
      await stream.dispose();
      return true;
    } catch (_) {
      return false;
    }
  }
}
