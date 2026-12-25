import 'dart:io';

import 'package:fgtracker/app/modules/mediaStream/Services/call_data_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_compress/video_compress.dart';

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
  static const String _kVideoQuality = 'data_video_upload_quality';
  static const String _kAutoPhotoMobile = 'data_auto_photo_mobile';
  static const String _kAutoVideoMobile = 'data_auto_video_mobile';
  static const String _kAutoDocMobile = 'data_auto_doc_mobile';
  static const String _kAutoPhotoWifi = 'data_auto_photo_wifi';
  static const String _kAutoVideoWifi = 'data_auto_video_wifi';
  static const String _kLocationSyncMode = 'data_location_sync_mode';
  static const String _kBackgroundPreload = 'data_background_preload';

  static final Rx<MediaUploadQuality> photoUploadQuality =
      MediaUploadQuality.low.obs;
  static final Rx<MediaUploadQuality> videoUploadQuality =
      MediaUploadQuality.low.obs;
  static final RxBool autoDownloadPhotosMobile = false.obs;
  static final RxBool autoDownloadVideosMobile = false.obs;
  static final RxBool autoDownloadDocsMobile = false.obs;
  static final RxBool autoDownloadPhotosWifi = false.obs;
  static final RxBool autoDownloadVideosWifi = false.obs;
  static final Rx<LocationSyncMode> locationSyncMode =
      LocationSyncMode.superSaver.obs;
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

      final videoIdx = prefs.getInt(_kVideoQuality);
      if (videoIdx != null &&
          videoIdx >= 0 &&
          videoIdx < MediaUploadQuality.values.length) {
        videoUploadQuality.value = MediaUploadQuality.values[videoIdx];
      } else {
        videoUploadQuality.value = MediaUploadQuality.low;
      }

      autoDownloadPhotosMobile.value =
          prefs.getBool(_kAutoPhotoMobile) ?? false;
      autoDownloadVideosMobile.value =
          prefs.getBool(_kAutoVideoMobile) ?? false;
      autoDownloadDocsMobile.value =
          prefs.getBool(_kAutoDocMobile) ?? false;
      autoDownloadPhotosWifi.value =
          prefs.getBool(_kAutoPhotoWifi) ?? false;
      autoDownloadVideosWifi.value =
          prefs.getBool(_kAutoVideoWifi) ?? false;

      final locIdx = prefs.getInt(_kLocationSyncMode);
      if (locIdx != null &&
          locIdx >= 0 &&
          locIdx < LocationSyncMode.values.length) {
        locationSyncMode.value = LocationSyncMode.values[locIdx];
      } else {
        locationSyncMode.value = LocationSyncMode.superSaver;
      }

      backgroundPreload.value = prefs.getBool(_kBackgroundPreload) ?? false;
      _loaded = true;
    } catch (_) {}
  }

  static Future<void> setPhotoUploadQuality(MediaUploadQuality q) async {
    photoUploadQuality.value = q;
    photoUploadQuality.refresh();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kPhotoQuality, q.index);
    } catch (_) {}
  }

  static Future<void> setVideoUploadQuality(MediaUploadQuality q) async {
    videoUploadQuality.value = q;
    videoUploadQuality.refresh();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kVideoQuality, q.index);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadPhotosMobile(bool v) async {
    autoDownloadPhotosMobile.value = v;
    autoDownloadPhotosMobile.refresh();
    _loaded = true;
    _cachedIsWifi = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoPhotoMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadVideosMobile(bool v) async {
    autoDownloadVideosMobile.value = v;
    autoDownloadVideosMobile.refresh();
    _loaded = true;
    _cachedIsWifi = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoVideoMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadDocsMobile(bool v) async {
    autoDownloadDocsMobile.value = v;
    autoDownloadDocsMobile.refresh();
    _loaded = true;
    _cachedIsWifi = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoDocMobile, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadPhotosWifi(bool v) async {
    autoDownloadPhotosWifi.value = v;
    autoDownloadPhotosWifi.refresh();
    _loaded = true;
    _cachedIsWifi = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoPhotoWifi, v);
    } catch (_) {}
  }

  static Future<void> setAutoDownloadVideosWifi(bool v) async {
    autoDownloadVideosWifi.value = v;
    autoDownloadVideosWifi.refresh();
    _loaded = true;
    _cachedIsWifi = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kAutoVideoWifi, v);
    } catch (_) {}
  }

  static Future<void> setLocationSyncMode(LocationSyncMode mode) async {
    locationSyncMode.value = mode;
    locationSyncMode.refresh();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLocationSyncMode, mode.index);
    } catch (_) {}
  }

  static Future<void> setBackgroundPreload(bool v) async {
    backgroundPreload.value = v;
    backgroundPreload.refresh();
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kBackgroundPreload, v);
    } catch (_) {}
  }

  /// Restores all options to Low / Minimum (Data & Battery Saver).
  static Future<void> resetToDefaults() async {
    await CallDataSettings.setHighQuality(false);
    await setPhotoUploadQuality(MediaUploadQuality.low);
    await setVideoUploadQuality(MediaUploadQuality.low);
    await setAutoDownloadPhotosMobile(false);
    await setAutoDownloadVideosMobile(false);
    await setAutoDownloadDocsMobile(false);
    await setAutoDownloadPhotosWifi(false);
    await setAutoDownloadVideosWifi(false);
    await setLocationSyncMode(LocationSyncMode.superSaver);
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

  static int get imageCompressMaxDimension {
    switch (photoUploadQuality.value) {
      case MediaUploadQuality.low:
        return 1280;
      case MediaUploadQuality.standard:
        return 1600;
      case MediaUploadQuality.high:
        return 2048;
    }
  }

  static int _tempUploadCounter = 0;

  /// Compresses an image file according to [photoUploadQuality].
  static Future<File> compressImageForUpload(File imageFile) async {
    try {
      await load();
      final tmpDir = await getTemporaryDirectory();
      final targetPath = p.join(
        tmpDir.path,
        'fg_img_${DateTime.now().microsecondsSinceEpoch}_${_tempUploadCounter++}.jpg',
      );
      final compressed = await FlutterImageCompress.compressAndGetFile(
        imageFile.absolute.path,
        targetPath,
        quality: imageCompressQuality,
        minWidth: imageCompressMaxDimension,
        minHeight: imageCompressMaxDimension,
        format: CompressFormat.jpeg,
      );
      if (compressed != null) {
        final f = File(compressed.path);
        if (await f.exists() && await f.length() > 0) {
          return f;
        }
      }
    } catch (e) {
      debugPrint('Image compression fallback (${imageFile.path}): $e');
    }
    return imageFile;
  }

  /// Compresses a video file according to [videoUploadQuality] (capped at 30fps).
  static Future<String> compressVideoForUpload(String videoPath) async {
    try {
      await load();
      final VideoQuality quality;
      switch (videoUploadQuality.value) {
        case MediaUploadQuality.low:
          quality = VideoQuality.LowQuality;
          break;
        case MediaUploadQuality.standard:
          quality = VideoQuality.MediumQuality;
          break;
        case MediaUploadQuality.high:
          quality = VideoQuality.Res1280x720Quality;
          break;
      }
      final info = await VideoCompress.compressVideo(
        videoPath,
        quality: quality,
        deleteOrigin: false,
        includeAudio: true,
        frameRate: 30,
      );
      if (info?.file != null && await info!.file!.exists()) {
        return info.file!.path;
      }
    } catch (e) {
      debugPrint('Video compression fallback ($videoPath): $e');
    }
    return videoPath;
  }

  static final Set<String> _manuallyDownloadedUrls = <String>{};
  static bool? _cachedIsWifi;
  static DateTime? _wifiCheckedAt;

  static bool isManuallyDownloaded(String url) =>
      _manuallyDownloadedUrls.contains(url);

  static void markManuallyDownloaded(String url) {
    if (url.isNotEmpty) {
      _manuallyDownloadedUrls.add(url);
    }
  }

  static const MethodChannel _networkChannel =
      MethodChannel('com.fgtracker/network_type');

  /// Accurate check for Wi-Fi vs Mobile Data using native Android
  /// ConnectivityManager / iOS NWPathMonitor (cached for 2s).
  static Future<bool> isOnWifi() async {
    final now = DateTime.now();
    if (_cachedIsWifi != null &&
        _wifiCheckedAt != null &&
        now.difference(_wifiCheckedAt!) < const Duration(seconds: 2)) {
      return _cachedIsWifi!;
    }
    try {
      final nativeWifi = await _networkChannel.invokeMethod<bool>('isOnWifi');
      if (nativeWifi != null) {
        _cachedIsWifi = nativeWifi;
        _wifiCheckedAt = now;
        return nativeWifi;
      }
    } catch (_) {}

    try {
      final interfaces = await NetworkInterface.list(
        includeLoopback: false,
        type: InternetAddressType.any,
      );
      bool hasWifi = false;
      for (final iface in interfaces) {
        final name = iface.name.toLowerCase();
        if (name.startsWith('wlan') || name == 'en0' || name.startsWith('wifi')) {
          final hasRoutableIp = iface.addresses.any((a) => !a.isLinkLocal);
          if (hasRoutableIp) {
            hasWifi = true;
            break;
          }
        }
      }
      _cachedIsWifi = hasWifi;
      _wifiCheckedAt = now;
      return hasWifi;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> shouldAutoDownloadPhoto() async {
    await load();
    final wifi = await isOnWifi();
    return wifi
        ? autoDownloadPhotosWifi.value
        : autoDownloadPhotosMobile.value;
  }

  static Future<bool> shouldAutoDownloadVideo() async {
    await load();
    final wifi = await isOnWifi();
    return wifi ? autoDownloadVideosWifi.value : autoDownloadVideosMobile.value;
  }

  static Future<bool> shouldAutoDownloadDocument() async {
    await load();
    final wifi = await isOnWifi();
    return wifi ? true : autoDownloadDocsMobile.value;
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
