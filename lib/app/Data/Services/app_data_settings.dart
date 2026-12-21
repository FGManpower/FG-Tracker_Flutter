import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Photo / media upload quality levels (WhatsApp-style).
enum MediaUploadQuality {
  low,      // Data Saver (default)
  standard, // Balanced
  high,     // Best quality
}

/// Live location & background sync frequency modes.
enum LocationSyncMode {
  low,        // Battery & Data Saver (default)
  balanced,   // Normal
  high,       // Real-Time
  superSaver, // Ultra-low battery & data usage (1 min / 100m)
}

/// Centralized, persistent internet & data usage settings (WhatsApp-style).
///
/// **All settings default to Low / Minimum (Data Saver ON)** so the app works
/// reliably on slow 2G/3G networks and minimizes battery & mobile data drain.
class AppDataSettings {
  AppDataSettings._();

  static const String _kPhotoQuality = 'data_photo_upload_quality';
  static const String _kAutoPhotoMobile = 'data_auto_photo_mobile';
  static const String _kAutoVideoMobile = 'data_auto_video_mobile';
  static const String _kAutoDocMobile = 'data_auto_doc_mobile';
  static const String _kAutoPhotoWifi = 'data_auto_photo_wifi';
  static const String _kLocationSyncMode = 'data_location_sync_mode';
  static const String _kBackgroundPreload = 'data_background_preload';

  static final Rx<MediaUploadQuality> photoUploadQuality =
      MediaUploadQuality.low.obs;
  static final RxBool autoDownloadPhotosMobile = false.obs;
  static final RxBool autoDownloadVideosMobile = false.obs;
  static final RxBool autoDownloadDocsMobile = false.obs;
  static final RxBool autoDownloadPhotosWifi = false.obs;
  static final Rx<LocationSyncMode> locationSyncMode =
      LocationSyncMode.low.obs;
  static final RxBool backgroundPreload = false.obs;

  static bool _loaded = false;

  /// Loads all persisted preferences (defaults to Low / Minimum).
  static Future<void> load({bool force = false}) async {
    if (_loaded && !force) return;
    await CallDataSettings.load(force: force);
    try {
      final prefs = await SharedPreferences.getInstance();

      final photoIdx = prefs.getInt(_kPhotoQuality);
      if (photoIdx != null &&
          photoIdx >= 0 &&
          photoIdx < MediaUploadQuality.values.length) {
        photoUploadQuality.value = MediaUploadQuality.values[photoIdx];
      } else {
        photoUploadQuality.value = MediaUploadQuality.low;
      }

      autoDownloadPhotosMobile.value =
          prefs.getBool(_kAutoPhotoMobile) ?? false;
      autoDownloadVideosMobile.value =
          prefs.getBool(_kAutoVideoMobile) ?? false;
      autoDownloadDocsMobile.value =
          prefs.getBool(_kAutoDocMobile) ?? false;
      autoDownloadPhotosWifi.value =
          prefs.getBool(_kAutoPhotoWifi) ?? false;

      final locIdx = prefs.getInt(_kLocationSyncMode);
      if (locIdx != null &&
          locIdx >= 0 &&
          locIdx < LocationSyncMode.values.length) {
        locationSyncMode.value = LocationSyncMode.values[locIdx];
      } else {
        locationSyncMode.value = LocationSyncMode.low;
      }

      backgroundPreload.value = prefs.getBool(_kBackgroundPreload) ?? false;
      _loaded = true;
    } catch (_) {}
  }

  static Future<void> setPhotoUploadQuality(MediaUploadQuality q) async {
    photoUploadQuality.value = q;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kPhotoQuality, q.index);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadPhotosMobile(bool v) async {
    autoDownloadPhotosMobile.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoPhotoMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadVideosMobile(bool v) async {
    autoDownloadVideosMobile.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoVideoMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadDocsMobile(bool v) async {
    autoDownloadDocsMobile.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoDocMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadPhotosWifi(bool v) async {
    autoDownloadPhotosWifi.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoPhotoWifi, v);
    } catch (_) {}
  }

  static Future<void> setLocationSyncMode(LocationSyncMode mode) async {
    locationSyncMode.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLocationSyncMode, mode.index);
    } catch (_) {}
  }

  static Future<void> setBackgroundPreload(bool v) async {
    backgroundPreload.value = v;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kBackgroundPreload, v);
    } catch (_) {}
  }

  /// Restores all options to Low / Minimum (Data & Battery Saver).
  static Future<void> resetToDefaults() async {
    await CallDataSettings.setHighQuality(false);
    await setPhotoUploadQuality(MediaUploadQuality.low);
    await setAutoDownloadPhotosMobile(false);
    await setAutoDownloadVideosMobile(false);
    await setAutoDownloadDocsMobile(false);
    await setAutoDownloadPhotosWifi(false);
    await setLocationSyncMode(LocationSyncMode.low);
    await setBackgroundPreload(false);
  }

  // ── Derived helpers ──
  static int get imageCompressQuality {
    switch (photoUploadQuality.value) {
      case MediaUploadQuality.low:
        return 60;
      case MediaUploadQuality.standard:
        return 78;
      case MediaUploadQuality.high:
        return 92;
    }
  }

  static int get locationIntervalMs {
    switch (locationSyncMode.value) {
      case LocationSyncMode.superSaver:
        return 60000;
      case LocationSyncMode.low:
        return 30000;
      case LocationSyncMode.balanced:
        return 15000;
      case LocationSyncMode.high:
        return 5000;
    }
  }

  static double get locationDistanceFilterMeters {
    switch (locationSyncMode.value) {
      case LocationSyncMode.superSaver:
        return 100.0;
      case LocationSyncMode.low:
        return 50.0;
      case LocationSyncMode.balanced:
        return 25.0;
      case LocationSyncMode.high:
        return 10.0;
    }
  }

  static bool get isBatterySaverLocationMode =>
      locationSyncMode.value == LocationSyncMode.superSaver ||
      locationSyncMode.value == LocationSyncMode.low;

  static double get geocodeThresholdMeters =>
      locationSyncMode.value == LocationSyncMode.superSaver ? 250.0 : 150.0;
}
