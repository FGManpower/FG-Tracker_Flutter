import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class WebFirebasePushService {
  WebFirebasePushService._();
  static final WebFirebasePushService instance = WebFirebasePushService._();

  Future<String?> initWebPush({String? vapidKey}) async {
    if (!kIsWeb) return null;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission();
      final token = await messaging.getToken(vapidKey: vapidKey);
      FirebaseMessaging.onMessage.listen((msg) {
        if (kDebugMode) {
          debugPrint('[WebPush] Foreground message: ${msg.notification?.title}');
        }
      });
      return token;
    } catch (e) {
      if (kDebugMode) debugPrint('[WebPush] Init skipped/failed: $e');
      return null;
    }
  }
}
