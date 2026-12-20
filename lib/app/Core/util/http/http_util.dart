import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/timezone_helper.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:pretty_dio_logger/pretty_dio_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter/foundation.dart';

import 'package:fgtracker/l10n/l10n.dart';
import '../app_log.dart';
import 'ApiErrorHandler.dart';

class HttpUtil {
  static final HttpUtil _instance = HttpUtil._internal();

  factory HttpUtil() {
    return _instance;
  }

  ConstRes api = ConstRes();

  /// Toggle for HTTP network payload logging.
  /// Set to false for production ready builds; flip to true when needed for local API testing.
  static const bool enablePrettyLogger = false;

  HttpUtil._internal() {
    api.sendRequest.interceptors.add(_RetryInterceptor(api.sendRequest));
    if (enablePrettyLogger && kDebugMode) {
      api.sendRequest.interceptors.add(PrettyDioLogger(
        // false: request headers carry the Bearer token — never log it
        requestHeader: false,
        requestBody: true,
        responseBody: true,
        responseHeader: true,
        error: true,
        compact: true,
      ));
    }
  }

  Options _authOptions({String? token, Map<String, dynamic>? extraHeaders}) {
    final resolvedToken = token ?? Global.storageServices.getaccesstoken();
    return Options(
      headers: {
        if (resolvedToken != null && resolvedToken.isNotEmpty)
          "authorization": "Bearer $resolvedToken",
        "accept": "application/json",
        ...?extraHeaders,
      },
    );
  }

  Future<dynamic> post(String path,
      {dynamic data,
      Map<String, dynamic>? queryParameteres,
      FormData? formdata,
      String? type}) async {
    try {
      String? token;
      try {
        token = Global.storageServices.getaccesstoken();
      } catch (_) {}
      var response = await api.sendRequest.post(
        path,
        data: type == "formdata" ? formdata : data,
        queryParameters: queryParameteres,
        options: (token != null && token.isNotEmpty)
            ? _authOptions(token: token)
            : null,
      );

      return response.data;
    } catch (e, stack) {
      AppLog.e("HttpUtil post error ($path): $e", error: e, stackTrace: stack);
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }
      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> Authpost(String path,
      {dynamic data,
      Map<String, dynamic>? queryParameteres,
      FormData? formdata,
      ProgressCallback? onSendProgress,
      String? type}) async {
    try {
      var response = await api.sendRequest.post(
        path,
        data: type == "formdata" ? formdata : data,
        onSendProgress: onSendProgress,
        queryParameters: queryParameteres,
        options: _authOptions(),
      );
      return response.data;
    } catch (e) {
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }
      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> Authput(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameteres,
    FormData? formdata,
    String? type,
  }) async {
    try {
      var response = await api.sendRequest.put(
        path,
        data: type == "formdata" ? formdata : data,
        queryParameters: queryParameteres,
        options: _authOptions(),
      );

      return response.data;
    } catch (e) {
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }

      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> Authpatch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameteres,
    FormData? formdata,
    String? type,
  }) async {
    try {
      var response = await api.sendRequest.patch(
        path,
        data: type == "formdata" ? formdata : data,
        queryParameters: queryParameteres,
        options: _authOptions(),
      );

      return response.data;
    } catch (e) {
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }

      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> Authdelete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameteres,
    FormData? formdata,
    String? type,
  }) async {
    try {
      var response = await api.sendRequest.delete(
        path,
        data: type == "formdata" ? formdata : data,
        queryParameters: queryParameteres,
        options: _authOptions(),
      );

      return response.data;
    } catch (e) {
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }

      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> get(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    final watch = Stopwatch()..start();
    try {
      var response = await api.sendRequest.get(
        path,
        queryParameters: data,
        options: _authOptions(
          extraHeaders: const {'content-type': 'application/json'},
        ),
      );
      return response.data;
    } catch (e) {
      // Which error it really was (timeout / connection / 4xx / 5xx / other)
      // was lost in the translated string. Debug only; no token, no body.
      if (kDebugMode) {
        final q = path.indexOf('?');
        debugPrint('[HTTP-GET] ${q == -1 ? path : path.substring(0, q)} '
            'failed after ${watch.elapsedMilliseconds}ms: '
            '${e is DioException ? 'dio=${e.type.name} status=${e.response?.statusCode}' : 'error=${e.runtimeType}'}');
      }
      // Same message as before (toString), plus what kind of failure it was,
      // so a screen can tell "offline / server down" from a 4xx.
      if (e is DioException) {
        throw HttpGetException(ApiErrorHandler.handleDioError(e),
            dioType: e.type, statusCode: e.response?.statusCode);
      }
      throw HttpGetException(sharedL10n.http_unexpectedError);
    }
  }

  Future<dynamic> getRecentCall(
    String path, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final timeZone = await TimeZoneHelper.getTimeZone();

      final response = await api.sendRequest.get(
        path,
        queryParameters: data,
        options: _authOptions(
          extraHeaders: {
            'content-type': 'application/json',
            if (timeZone != null) 'x-timezone': timeZone,
          },
        ),
      );

      return response.data;
    } catch (e) {
      if (e is DioException) {
        throw ApiErrorHandler.handleDioError(e);
      }

      throw sharedL10n.http_unexpectedError;
    }
  }

  Future<dynamic> updateCallingStatusPost(String path,
      {dynamic data,
      Map<String, dynamic>? queryParameteres,
      FormData? formdata,
      ProgressCallback? onSendProgress,
      String? type}) async {
    try {
      var pref = await SharedPreferences.getInstance();
      var token = pref.getString(PrefConst.STORAGE_USER_TOKEN_KEY);
      var response = await api.sendRequest.post(
        path,
        data: type == "formdata" ? formdata : data,
        onSendProgress: onSendProgress,
        queryParameters: queryParameteres,
        options: _authOptions(token: token),
      );
      return response.data;
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[updateCallingStatusPost] error: $e');
      }
      return null;
    }
  }
}

/// Thrown by [HttpUtil.get]. [toString] is the same translated message that
/// was thrown before (so every existing `e.toString()` shows the same text);
/// [dioType] / [statusCode] tell what really failed.
class HttpGetException implements Exception {
  HttpGetException(this.message, {this.dioType, this.statusCode});

  final String message;
  final DioExceptionType? dioType;
  final int? statusCode;

  /// Offline, timed out or the server is down (5xx): the data on screen may
  /// be stale. A 4xx (not found, forbidden, session) is not.
  bool get isNetworkOrServer {
    switch (dioType) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.badResponse:
        return (statusCode ?? 0) >= 500;
      case DioExceptionType.unknown:
        return statusCode == null; // e.g. SocketException / HandshakeException
      default:
        return false;
    }
  }

  @override
  String toString() => message;
}

/// Retries idempotent GET requests on transient network/timeout/5xx errors
/// with exponential backoff so slow 2G/3G connections recover transparently.
class _RetryInterceptor extends Interceptor {
  _RetryInterceptor(this._dio);

  final Dio _dio;
  static const int _maxRetries = 2;
  static const List<Duration> _delays = [
    Duration(milliseconds: 600),
    Duration(milliseconds: 1500),
  ];

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final opts = err.requestOptions;
    if (opts.method.toUpperCase() != 'GET' || opts.extra['noRetry'] == true) {
      return handler.next(err);
    }

    final int attempt = (opts.extra['_retryAttempt'] as int?) ?? 0;
    if (attempt >= _maxRetries || !_shouldRetry(err)) {
      return handler.next(err);
    }

    opts.extra['_retryAttempt'] = attempt + 1;
    await Future<void>.delayed(_delays[attempt]);

    try {
      final response = await _dio.fetch(opts);
      return handler.resolve(response);
    } on DioException catch (retryErr) {
      return handler.next(retryErr);
    } catch (_) {
      return handler.next(err);
    }
  }

  bool _shouldRetry(DioException err) {
    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.connectionError:
        return true;
      case DioExceptionType.unknown:
        return err.response == null;
      case DioExceptionType.badResponse:
        final code = err.response?.statusCode ?? 0;
        return code == 502 || code == 503 || code == 504;
      default:
        return false;
    }
  }
}
