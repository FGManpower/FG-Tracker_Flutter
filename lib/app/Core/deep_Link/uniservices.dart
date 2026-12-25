import 'dart:async';
import 'dart:developer';

import 'package:app_links/app_links.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../constant/pref_res.dart';

final _appLinks = AppLinks();

/// Unified deep link / App Link / Universal Link handler for the entire app.
///
/// Handles:
/// - `https://fgtracker.in/call/<token>` & `https://fgtracker.fgmanpower.co.in/call/<token>`
/// - `fgtracker://call/<token>` & `?linkToken=<token>`
/// - `https://<domain>/open` & `https://<domain>/download` (with optional query params)
/// - `fgtracker://walkie?groupId=...`
class UniServices {
  static String _code = "";
  static bool _initialized = false;
  static StreamSubscription<Uri>? _sub;
  static Uri? _pendingUri;
  static String? _lastHandledUri;
  static DateTime? _lastHandledAt;

  static String get code => _code;

  static bool get hascode => _code.isNotEmpty;

  static void reset() => _code = "";

  static Future<void> init({Function(bool)? onCompletion}) async {
    if (_initialized) return;
    _initialized = true;

    try {
      final Uri? uri = await _appLinks.getInitialLink();
      if (uri != null) {
        await uniHandler(uri, onCompletion: onCompletion);
      }
    } on PlatformException catch (e) {
      log("UniServices getInitialLink PlatformException: ${e.code}");
    } on FormatException catch (e) {
      log("UniServices getInitialLink FormatException: $e");
    } catch (e) {
      log("UniServices getInitialLink error: $e");
    }

    _sub?.cancel();
    _sub = _appLinks.uriLinkStream.listen((Uri uri) async {
      await uniHandler(uri, onCompletion: onCompletion);
    }, onError: (Object error) {
      log("UniServices uriLinkStream error: $error");
    });
  }

  /// Call this after login / HomeController initialization to process any
  /// deep link that arrived while the user was unauthenticated or booting.
  static Future<void> consumePendingLink({Function(bool)? onCompletion}) async {
    final uri = _pendingUri;
    if (uri == null) return;
    _pendingUri = null;
    await uniHandler(uri, onCompletion: onCompletion, bypassDedup: true);
  }

  static Future<void> uniHandler(
    Uri? uri, {
    Function(bool)? onCompletion,
    bool bypassDedup = false,
  }) async {
    if (uri == null) return;

    final uriStr = uri.toString();
    final now = DateTime.now();
    if (!bypassDedup &&
        _lastHandledUri == uriStr &&
        _lastHandledAt != null &&
        now.difference(_lastHandledAt!).inMilliseconds < 1500) {
      return;
    }
    _lastHandledUri = uriStr;
    _lastHandledAt = now;

    try {
      try {
        await Global.init();
      } catch (e) {
        log("UniServices Global.init error: $e");
      }

      final uid = Global.storageServices.get(PrefConst.userId)?.toString();
      if (uid == null || uid.isEmpty || uid == 'null') {
        // Hold the link until the user finishes logging in.
        _pendingUri = uri;
        log("UniServices queued pending link until login: $uriStr");
        return;
      }

      // 1. Call links: https://<domain>/call/<token>, fgtracker://call/<token>, ?linkToken=<token>
      final String? linkToken = CallLinkHandler.extractLinkToken(uri);
      if (linkToken != null && linkToken.isNotEmpty) {
        onCompletion?.call(true);
        await _openCallLinkAfterReady(linkToken);
        return;
      }

      // 2. Smart store / open links (/open, /download)
      final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
      if (segs.isNotEmpty && (segs.first == 'open' || segs.first == 'download')) {
        onCompletion?.call(true);
        return;
      }

      // 3. Walkie custom scheme links (fgtracker://walkie?groupId=...)
      if (uri.scheme == 'fgtracker' && uri.host == 'walkie') {
        onCompletion?.call(true);
        return;
      }

      if (uri.queryParameters.isEmpty) return;
      final param = uri.queryParameters;
      final recievecode = param["page"] ?? '';
      if (recievecode == "Walkie") {
        onCompletion?.call(true);
      }
    } catch (e) {
      log("UniServices uniHandler error: $e");
    }
  }

  static Future<void> _openCallLinkAfterReady(String token) async {
    for (int i = 0; i < 24; i++) {
      final route = Get.currentRoute.trim().toLowerCase();
      final onSplash = route.isEmpty || route == '/' || route.contains('splash');
      if (Get.context != null && !onSplash) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    try {
      await CallLinkHandler.openCallLink(token);
    } catch (e) {
      log("UniServices openCallLink error: $e");
    }
  }
}

bool isHandlerCalled = false;

class AppLinkStateTracker {
  static bool isIncomingScreenOpened = false;
}
