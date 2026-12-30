import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

typedef UrlLauncherFn = Future<bool> Function(Uri uri, {LaunchMode mode});
typedef AndroidPlayStoreLauncherFn = Future<bool> Function(String packageName);
typedef IosStoreListingLauncherFn = Future<bool> Function(String appStoreId);
typedef PackageNameProvider = Future<String> Function();
typedef InAppReviewAvailableFn = Future<bool> Function();
typedef RequestInAppReviewFn = Future<void> Function();

/// Service that opens the native OS in-app review sheet (which syncs directly
/// to Google Play Store / Apple App Store) and falls back to opening the
/// store listing if in-app review is unavailable.
class RateAppService {
  RateAppService({
    UrlLauncherFn? launcher,
    AndroidPlayStoreLauncherFn? androidPlayStoreLauncher,
    IosStoreListingLauncherFn? iosStoreListingLauncher,
    PackageNameProvider? packageNameProvider,
    InAppReviewAvailableFn? isInAppReviewAvailable,
    RequestInAppReviewFn? requestInAppReview,
    bool? isAndroid,
    bool? isIOS,
  })  : _launcher = launcher ?? _defaultLauncher,
        _androidPlayStoreLauncher =
            androidPlayStoreLauncher ?? _defaultAndroidPlayStoreLauncher,
        _iosStoreListingLauncher =
            iosStoreListingLauncher ?? _defaultIosStoreListingLauncher,
        _packageNameProvider = packageNameProvider ?? _defaultPackageName,
        _isInAppReviewAvailable =
            isInAppReviewAvailable ?? _defaultIsInAppReviewAvailable,
        _requestInAppReview =
            requestInAppReview ?? _defaultRequestInAppReview,
        _isAndroid = isAndroid,
        _isIOS = isIOS;

  static final RateAppService instance = RateAppService();

  /// App Store numeric ID configured for FG Tracker (`id6745253040`).
  static const String iosAppStoreId = '6745253040';

  /// Fallback Android applicationId matching `android/app/build.gradle`.
  static const String fallbackAndroidPackageName = 'com.fg.fgtracker';

  /// Google Play Store package name so OEM stores (e.g. Vivo V-Appstore)
  /// do not intercept generic `market://` links.
  static const String googlePlayStorePackage = 'com.android.vending';

  final UrlLauncherFn _launcher;
  final AndroidPlayStoreLauncherFn _androidPlayStoreLauncher;
  final IosStoreListingLauncherFn _iosStoreListingLauncher;
  final PackageNameProvider _packageNameProvider;
  final InAppReviewAvailableFn _isInAppReviewAvailable;
  final RequestInAppReviewFn _requestInAppReview;
  final bool? _isAndroid;
  final bool? _isIOS;

  static Future<bool> _defaultIsInAppReviewAvailable() =>
      InAppReview.instance.isAvailable();

  static Future<void> _defaultRequestInAppReview() =>
      InAppReview.instance.requestReview();

  static Future<bool> _defaultLauncher(
    Uri uri, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) {
    return launchUrl(uri, mode: mode);
  }

  static Future<bool> _defaultAndroidPlayStoreLauncher(
    String packageName,
  ) async {
    try {
      final intent = AndroidIntent(
        action: 'action_view',
        data: 'market://details?id=$packageName',
        package: googlePlayStorePackage,
      );
      await intent.launch();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> _defaultIosStoreListingLauncher(String appStoreId) async {
    try {
      await InAppReview.instance.openStoreListing(appStoreId: appStoreId);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<String> _defaultPackageName() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (info.packageName.isNotEmpty) {
        return info.packageName;
      }
    } catch (_) {
      // Fall back to the configured applicationId if PackageInfo fails.
    }
    return fallbackAndroidPackageName;
  }

  bool get _onAndroid {
    if (_isAndroid != null) return _isAndroid;
    return !kIsWeb && Platform.isAndroid;
  }

  bool get _onIOS {
    if (_isIOS != null) return _isIOS;
    return !kIsWeb && Platform.isIOS;
  }

  /// Opens the native in-app review sheet inside the app on both Android and
  /// iOS (`InAppReview.instance.requestReview()`).
  ///
  /// On iOS, never redirects or falls back to the App Store.
  /// On Android, falls back to [openStoreForRating] if in-app review is
  /// unavailable or throws.
  Future<bool> rateApp() async {
    try {
      final available = await _isInAppReviewAvailable();
      AppLog.i(
        'in_app_review isAvailable=$available (ios=$_onIOS, android=$_onAndroid)',
        name: 'RateAppService',
      );
      if (available) {
        await _requestInAppReview();
        AppLog.i(
          'requestReview() invoked successfully',
          name: 'RateAppService',
        );
        return true;
      }
    } catch (e, st) {
      AppLog.w(
        'requestReview() failed',
        name: 'RateAppService',
        error: e,
        stackTrace: st,
      );
      if (_onIOS) {
        return false;
      }
    }
    if (_onIOS) {
      return false;
    }
    return openStoreForRating();
  }

  /// Opens the native store app for rating/reviewing the app, falling back to
  /// the store web URL in the browser if the native store app is unavailable.
  Future<bool> openStoreForRating() async {
    if (_onAndroid) {
      final packageName = await _packageNameProvider();
      if (await _tryLaunchAndroidPlayStore(packageName)) {
        return true;
      }
      final webUri = Uri.parse(
        'https://play.google.com/store/apps/details?id=$packageName',
      );
      return _tryLaunch(webUri);
    }

    if (_onIOS) {
      if (await _tryLaunchIosStoreListing(iosAppStoreId)) {
        return true;
      }
      final universalUri = Uri.parse(
        'https://apps.apple.com/app/id$iosAppStoreId?action=write-review',
      );
      if (await _tryLaunch(universalUri)) {
        return true;
      }
      final slugUri = Uri.parse(
        'https://apps.apple.com/in/app/fg-tracker/id$iosAppStoreId?action=write-review',
      );
      return _tryLaunch(slugUri);
    }

    return false;
  }

  Future<bool> _tryLaunchAndroidPlayStore(String packageName) async {
    try {
      return await _androidPlayStoreLauncher(packageName);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _tryLaunchIosStoreListing(String appStoreId) async {
    try {
      return await _iosStoreListingLauncher(appStoreId);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _tryLaunch(Uri uri) async {
    try {
      return await _launcher(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
