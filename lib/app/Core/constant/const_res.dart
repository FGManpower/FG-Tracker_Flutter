import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';

class ConstRes {
  ///------------------------ App Version ------------------------///
  static const String appVersion = '2.0.9';
  static const int appBuildNumber = 400;

  ///------------------------ Environment Switch ------------------------///
  /// Set [isProduction] = true to connect to AWS Cloud Production (Mumbai ap-south-1).
  /// Set [isProduction] = false to connect to the existing Hostinger VPS for T.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 esting.
  /// Can also be toggled at compile-time via:
  ///   flutter run --dart-define=IS_PFrom here, check these options: Language Enable, Enable Notification, and Silent Mode.
  //
  // Comment out these options from the Menu Bar Settings.
  //
  // You must refer to the docs and the current source code for your reference before making any changes.
  //
  // Make sure the existing code is not disturbed. Do not make any unnecessary changes here and there in the previous code.
  //
  // Also check QA and test cases for this, and make sure everything is properly tested after the fix.git pullROD=true
  ///   flutter run --dart-define=IS_PROD=false
  static const bool isProduction =
      bool.fromEnvironment('IS_PROD', defaultValue: false);

  ///------------------------ Server Endpoints By Environment ------------------------///
  // AWS Production (Mumbai ap-south-1 - HTTPS & WSS via ALB)
  static const String _awsServerUrl = 'https://api.fgtracker.fgmanpower.co.in/';
  static const String _awsSocketUrl = 'https://api.fgtracker.fgmanpower.co.in';
  static const String _awsDeepLinkUrl = 'https://api.fgtracker.fgmanpower.co.in';

  // Hostinger VPS Server (Testing / Staging)
  static const String _vpsServerUrl = kIsWeb ? 'https://fgtracker.in/' : 'http://89.116.23.2:3000/';
  static const String _vpsSocketUrl = kIsWeb ? 'https://fgtracker.in' : 'http://89.116.23.2:3000';
  static const String _vpsDeepLinkUrl = 'https://fgtracker.in';

  ///------------------------ Active Backend URLs & Keys ------------------------///
  static const String _webApiOverride = String.fromEnvironment('WEB_API_URL', defaultValue: '');
  static const String _webSocketOverride = String.fromEnvironment('WEB_SOCKET_URL', defaultValue: '');
  static const String production = _webApiOverride != ''
      ? _webApiOverride
      : (isProduction ? _awsServerUrl : _vpsServerUrl);
  static const String aBaseUrl = '${production}api/';
  static const String aImageBaseUrl = production;
  static const String socketUrl = _webSocketOverride != ''
      ? _webSocketOverride
      : (isProduction ? _awsSocketUrl : _vpsSocketUrl);
  static const String DeepLink_Url = isProduction ? _awsDeepLinkUrl : _vpsDeepLinkUrl;
  static const String iosAppStoreUrl =
      'https://apps.apple.com/in/app/fg-tracker/id6745253040';
  static String gMapApiKey = "AIzaSyAgt-V8kmcQJb_6Cj6LHArWfhWjVPh7N_Q";

  ///------------------------ Payment Gateway Credentials ------------------------///
  // Environment Switch: true = Production (Live), false = Testing (Sandbox)
  static const bool isPaymentLive = false;

  // Razorpay Key IDs (Public Keys for Mobile SDK)
  static const String razorpayTestKey = 'rzp_test_ThoFEwOj0pMgTH';
  static const String razorpayLiveKey = 'rzp_live_TjQUIgRmscuMhF';

  static const String activePaymentKey =
      isPaymentLive ? razorpayLiveKey : razorpayTestKey;

  static String get effectiveBaseUrl {
    if (kIsWeb && _webApiOverride.isEmpty) {
      final host = Uri.base.host;
      if (host == 'localhost' || host == '127.0.0.1') {
        return 'http://localhost:8080/api/';
      }
    }
    return aBaseUrl;
  }

  static String get effectiveSocketUrl {
    if (kIsWeb && _webSocketOverride.isEmpty) {
      final host = Uri.base.host;
      if (host == 'localhost' || host == '127.0.0.1') {
        return 'http://localhost:8080';
      }
    }
    return socketUrl;
  }

  static BaseOptions networkOptions = BaseOptions(
    baseUrl: aBaseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 20),
    sendTimeout: const Duration(seconds: 20),
  );

  final Dio _dio = Dio();
  ConstRes() {
    BaseOptions options = BaseOptions(
      baseUrl: effectiveBaseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      // Declares support for attendance polls on Mobile; omit on Web to keep CORS headers minimal.
      headers: {
        if (!kIsWeb) "x-attendance-supported": "1",
      },
    );
    _dio.options = options;
    _dio.interceptors.add(PrettyDioLogger(enabled: false));
  }
  Dio get sendRequest => _dio;
}
