import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

typedef UrlLauncherFn = Future<bool> Function(Uri uri, {LaunchMode mode});
typedef AndroidPlayStoreLauncherFn = Future<bool> Function(String packageName);
typedef PackageNameProvider = Future<String> Function();
typedef InAppReviewAvailableFn = Future<bool> Function();
typedef RequestInAppReviewFn = Future<void> Function();
typedef IosNativeReviewFn = Future<bool> Function();

/// Service that opens the native in-app rating sheet inside the app on both
/// Android and iOS (without redirecting iOS users to the App Store).
class RateAppService {
  RateAppService({
    UrlLauncherFn? launcher,
    AndroidPlayStoreLauncherFn? androidPlayStoreLauncher,
    PackageNameProvider? packageNameProvider,
    InAppReviewAvailableFn? isInAppReviewAvailable,
    RequestInAppReviewFn? requestInAppReview,
    IosNativeReviewFn? requestIosNativeReview,
    bool? isAndroid,
    bool? isIOS,
  })  : _launcher = launcher ?? _defaultLauncher,
        _androidPlayStoreLauncher =
            androidPlayStoreLauncher ?? _defaultAndroidPlayStoreLauncher,
        _packageNameProvider = packageNameProvider ?? _defaultPackageName,
        _isInAppReviewAvailable =
            isInAppReviewAvailable ?? _defaultIsInAppReviewAvailable,
        _requestInAppReview =
            requestInAppReview ?? _defaultRequestInAppReview,
        _requestIosNativeReview =
            requestIosNativeReview ?? _defaultRequestIosNativeReview,
        _isAndroid = isAndroid,
        _isIOS = isIOS;

  static final RateAppService instance = RateAppService();

  static const MethodChannel _iosReviewChannel =
      MethodChannel('com.fgtracker/ios_review');

  /// Fallback Android applicationId matching `android/app/build.gradle`.
  static const String fallbackAndroidPackageName = 'com.fg.fgtracker';

  /// Google Play Store package name so OEM stores (e.g. Vivo V-Appstore)
  /// do not intercept generic `market://` links.
  static const String googlePlayStorePackage = 'com.android.vending';

  final UrlLauncherFn _launcher;
  final AndroidPlayStoreLauncherFn _androidPlayStoreLauncher;
  final PackageNameProvider _packageNameProvider;
  final InAppReviewAvailableFn _isInAppReviewAvailable;
  final RequestInAppReviewFn _requestInAppReview;
  final IosNativeReviewFn _requestIosNativeReview;
  final bool? _isAndroid;
  final bool? _isIOS;

  static Future<bool> _defaultIsInAppReviewAvailable() =>
      InAppReview.instance.isAvailable();

  static Future<void> _defaultRequestInAppReview() =>
      InAppReview.instance.requestReview();

  static Future<bool> _defaultRequestIosNativeReview() async {
    try {
      final bool? ok =
          await _iosReviewChannel.invokeMethod<bool>('requestReview');
      if (ok == true) {
        return true;
      }
    } catch (e, st) {
      AppLog.w(
        'Native ios_review channel failed, falling back to in_app_review',
        name: 'RateAppService',
        error: e,
        stackTrace: st,
      );
    }
    if (await InAppReview.instance.isAvailable()) {
      await InAppReview.instance.requestReview();
      return true;
    }
    return false;
  }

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
  /// iOS.
  ///
  /// On iOS, invokes StoreKit (`AppStore.requestReview(in:)` on the active
  /// `UIWindowScene` for iOS 16+) and never redirects to the App Store.
  /// On Android, uses `InAppReview.instance.requestReview()` and falls back to
  /// [openStoreForRating] if unavailable or throwing.
  Future<bool> rateApp() async {
    if (_onIOS) {
      try {
        final ok = await _requestIosNativeReview();
        AppLog.i(
          'iOS native review requested=$ok',
          name: 'RateAppService',
        );
        return ok;
      } catch (e, st) {
        AppLog.w(
          'iOS native review failed',
          name: 'RateAppService',
          error: e,
          stackTrace: st,
        );
        return false;
      }
    }

    try {
      final available = await _isInAppReviewAvailable();
      AppLog.i(
        'Android in_app_review isAvailable=$available',
        name: 'RateAppService',
      );
      if (available) {
        await _requestInAppReview();
        AppLog.i(
          'Android requestReview() invoked successfully',
          name: 'RateAppService',
        );
        return true;
      }
    } catch (e, st) {
      AppLog.w(
        'Android requestReview() failed',
        name: 'RateAppService',
        error: e,
        stackTrace: st,
      );
    }
    return openStoreForRating();
  }

  /// Opens Google Play Store on Android (with browser fallback).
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
    return false;
  }

  Future<bool> _tryLaunchAndroidPlayStore(String packageName) async {
    try {
      return await _androidPlayStoreLauncher(packageName);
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
