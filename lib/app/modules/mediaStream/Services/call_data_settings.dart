import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-configurable call data usage / quality profile.
///
/// Defaults to **Low-Data / Low-Speed Internet mode** (`highQualityCalls = false`)
/// for both 1-to-1 and Group (Audio & Video) calls so calls stay stable on slow
/// mobile networks. Users can opt into High-Quality Calls from Settings.
class CallDataSettings {
  CallDataSettings._();

  static const String _prefKey = 'call_high_quality_enabled';

  /// `false` (default) = Low-Speed Internet / Data Saver mode.
  /// `true` = High-Quality Calls (higher resolution, fps, and bitrate).
  static final RxBool highQualityCalls = false.obs;
  static bool _loaded = false;

  static Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      highQualityCalls.value = prefs.getBool(_prefKey) ?? false;
      _loaded = true;
    } catch (_) {}
  }

  static Future<void> setHighQuality(bool enabled) async {
    highQualityCalls.value = enabled;
    highQualityCalls.refresh();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, enabled);
    } catch (_) {}
  }

  // ── 1-to-1 Call Profiles ──
  static int get oneToOneAudioBitrate =>
      highQualityCalls.value ? 32000 : 16000;
  static int get oneToOneVideoMaxBitrate =>
      highQualityCalls.value ? 650000 : 220000;
  static int get oneToOneVideoPoorBitrate =>
      highQualityCalls.value ? 180000 : 110000;
  static int get oneToOneVideoMaxFps => highQualityCalls.value ? 24 : 15;
  static int get oneToOneVideoWidth => highQualityCalls.value ? 640 : 480;
  static int get oneToOneVideoHeight => highQualityCalls.value ? 480 : 360;

  // ── Group Call Mesh Profiles ──
  static int get groupAudioBitrate => highQualityCalls.value ? 28000 : 14000;
  static int groupVideoMaxBitrate(int peerCount) {
    if (highQualityCalls.value) {
      return peerCount >= 4 ? 220000 : (peerCount >= 2 ? 320000 : 500000);
    }
    return peerCount >= 4 ? 100000 : (peerCount >= 2 ? 140000 : 180000);
  }

  static int get groupVideoMaxFps => highQualityCalls.value ? 20 : 15;
  static int get groupVideoWidth => highQualityCalls.value ? 640 : 360;
  static int get groupVideoHeight => highQualityCalls.value ? 480 : 480;
}
