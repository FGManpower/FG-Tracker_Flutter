import 'package:flutter/foundation.dart';

/// Central capability flags separating Mobile-only native plugins from Flutter Web.
class WebPlatformGuards {
  WebPlatformGuards._();

  static const bool isWeb = kIsWeb;

  // Calling & Audio native OS plugins (Mobile only)
  static const bool canUseCallKit = !kIsWeb;
  static const bool canUseForegroundTask = !kIsWeb;
  static const bool canUseProximityLock = !kIsWeb;
  static const bool canUseInAppPip = !kIsWeb;
  static const bool canUseRingtonePlayer = !kIsWeb;

  // Walkie-Talkie native OS plugins (Mobile only)
  static const bool canUseCustomWalkieNotification = !kIsWeb;
  static const bool canUseAudioStreamer = !kIsWeb;

  // ML Kit, Contacts, OTP, OTA, Gallery & Store IAP (Mobile only)
  static const bool canUseFaceLiveness = !kIsWeb;
  static const bool canUseTextRecognition = !kIsWeb;
  static const bool canUseOtpAutofill = !kIsWeb;
  static const bool canUseContactsSync = !kIsWeb;
  static const bool canUseGallerySaver = !kIsWeb;
  static const bool canUseShorebird = !kIsWeb;
  static const bool canUseUpgrader = !kIsWeb;
  static const bool canUseAppleIap = !kIsWeb;

  // Tracking & Anti-Mock GPS (Mobile only)
  static const bool canBroadcastBackgroundGps = !kIsWeb;
  static const bool canUseMockGpsCheck = !kIsWeb;

  // Web-preferred flows
  static const bool useRazorpayWebJs = kIsWeb;
  static const bool useBrowserTabForKyc = kIsWeb;
}
