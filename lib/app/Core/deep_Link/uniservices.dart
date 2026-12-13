import 'dart:developer';

import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/modules/call/Controller/call_link_handler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import 'package:app_links/app_links.dart';

final _appLinks = AppLinks();

class UniServices {
  static String _code = "";

  static String get code => _code;

  static bool get hascode => _code.isNotEmpty;

  static void reset() => _code = "";

  static init({Function(bool)? onCompletion}) async {
    try {
      final Uri? uri = await _appLinks.getInitialLink();
      uniHandler(uri, onCompletion: onCompletion);
    } on PlatformException catch (e) {
      log("uxcepected${e.code}");
    } on FormatException catch (e) {
      log("formateException--$e");
    }

    _appLinks.uriLinkStream.listen((Uri? uri) async {
      if (!isHandlerCalled) {
        isHandlerCalled = true;

        Future.delayed(const Duration(milliseconds: 5), () {
          isHandlerCalled = false;
        });

        Future.delayed(const Duration(seconds: 3), () {
          // if(AppLinkStateTracker.isIncomingScreenOpen==true){
          uniHandler(uri, onCompletion: onCompletion);
          // }
        });
      }
    }).onError((error) {
      log("upexpected $error");
    });
  }

  static Future<void> uniHandler(Uri? uri,
      {Function(bool)? onCompletion}) async {
    if (uri == null) return;

    try {
      try {
        await Global.init();
      } catch (e) {
        log("exception-error ${e.toString()}");
      }

      // Check call link deep links: https://fgtracker.in/call/<token> or fgtracker://call/<token>
      final String? linkToken = _extractCallLinkToken(uri);
      if (linkToken != null && linkToken.isNotEmpty) {
        onCompletion?.call(true);
        await _openCallLinkAfterReady(linkToken);
        return;
      }

      if (uri.queryParameters.isEmpty) return;
      Map<String, String> param = uri.queryParameters;
      String recievecode = param["page"] ?? '';
      if (recievecode == "Walkie") {}
    } catch (e) {
      log("Uni_Link...:$e");
    }
  }

  static String? _extractCallLinkToken(Uri uri) {
    final queryToken = uri.queryParameters['linkToken'] ??
        uri.queryParameters['callLink'];
    if (queryToken != null && queryToken.trim().isNotEmpty) {
      return queryToken.trim();
    }
    final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
    if (uri.scheme == 'fgtracker' && uri.host == 'call' && segs.isNotEmpty) {
      return segs.first.trim();
    }
    final int idx = segs.indexOf('call');
    if (idx >= 0 && idx + 1 < segs.length) {
      return segs[idx + 1].trim();
    }
    return null;
  }

  static Future<void> _openCallLinkAfterReady(String token) async {
    for (int i = 0; i < 10; i++) {
      if (Get.context != null) break;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    try {
      await CallLinkHandler.openCallLink(token);
    } catch (e) {
      log("openCallLink error: $e");
    }
  }
}

bool isHandlerCalled = false;

class AppLinkStateTracker {
  static bool isIncomingScreenOpened = false;
}
