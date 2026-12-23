import 'dart:convert';

import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Model/usage_history_model.dart';

class UsageHistoryRepo {
  const UsageHistoryRepo._();

  static String get _base {
    final baseUrl = ConstRes.aBaseUrl;
    return baseUrl.endsWith('/') ? '${baseUrl}' : '$baseUrl';
  }

  static Future<UsageDayReport> getDaily({
    required int groupId,
    required int childId,
    required String date,
    String? deviceId,
  }) async {
    _validateIds(groupId: groupId, childId: childId);
    final normalizedDate = date.trim();
    if (normalizedDate.isEmpty) {
      throw ArgumentError.value(date, 'date', 'Must not be empty');
    }

    final normalizedDeviceId = _normalizeDeviceId(deviceId);
    final query = <String, String>{
      'groupId': '$groupId',
      'date': normalizedDate,
      if (normalizedDeviceId != null) 'deviceId': normalizedDeviceId,
    };

    final raw = await HttpUtil().get(
      _buildUrl('children/$childId/usage/daily', query),
    );
    return UsageDayReport.fromJson(_extractReport(raw, 'date'));
  }

  static Future<UsageWeekReport> getWeekly({
    required int groupId,
    required int childId,
    required String weekStart,
    String? deviceId,
  }) async {
    _validateIds(groupId: groupId, childId: childId);
    final normalizedWeekStart = weekStart.trim();
    if (normalizedWeekStart.isEmpty) {
      throw ArgumentError.value(weekStart, 'weekStart', 'Must not be empty');
    }

    final normalizedDeviceId = _normalizeDeviceId(deviceId);
    final query = <String, String>{
      'groupId': '$groupId',
      'weekStart': normalizedWeekStart,
      if (normalizedDeviceId != null) 'deviceId': normalizedDeviceId,
    };

    final raw = await HttpUtil().get(
      _buildUrl('children/$childId/usage/weekly', query),
    );
    return UsageWeekReport.fromJson(_extractReport(raw, 'weekStart'));
  }

  static Future<void> requestRefresh({
    required int groupId,
    required int childId,
    String? deviceId,
  }) async {
    _validateIds(groupId: groupId, childId: childId);
    final normalizedDeviceId = _normalizeDeviceId(deviceId);

    await HttpUtil().Authpost(
      _buildUrl('children/$childId/refresh', const {}),
      data: <String, dynamic>{
        'groupId': groupId,
        if (normalizedDeviceId != null) 'deviceId': normalizedDeviceId,
      },
    );
  }

  static Future<void> registerChildDevice({
    required int groupId,
    required String deviceId,
    required String timezone,
    required String fcmToken,
    String? appVersion,
  }) async {
    if (groupId <= 0) {
      throw ArgumentError.value(
        groupId,
        'groupId',
        'Must be greater than 0',
      );
    }

    final normalizedDeviceId =
    _normalizeDeviceId(deviceId);

    if (normalizedDeviceId == null) {
      throw ArgumentError(
        'deviceId is required',
      );
    }

    if (timezone.trim().isEmpty) {
      throw ArgumentError(
        'timezone is required',
      );
    }

    if (fcmToken.trim().isEmpty) {
      throw ArgumentError(
        'fcmToken is required',
      );
    }

    final response = await HttpUtil().Authpost(
      _buildUrl(
        'devices/register',
        const {},
      ),
      data: <String, dynamic>{
        'groupId': groupId,
        'deviceId': normalizedDeviceId,
        'platform': 'android',
        'timezone': timezone.trim(),
        'fcmToken': fcmToken.trim(),
        if (appVersion != null &&
            appVersion.trim().isNotEmpty)
          'appVersion': appVersion.trim(),
      },
    );

    _ensureChildRequestSucceeded(response);
  }

  static Future<void> syncChildUsage({
    required String deviceId,
    required String date,
    required String timezone,
    required int generatedAt,
    required List<Map<String, dynamic>> apps,
    required List<Map<String, dynamic>> sessions,
  }) async {
    final normalizedDeviceId =
    _normalizeDeviceId(deviceId);

    if (normalizedDeviceId == null) {
      throw ArgumentError(
        'deviceId is required',
      );
    }

    if (date.trim().isEmpty) {
      throw ArgumentError(
        'date is required',
      );
    }

    if (timezone.trim().isEmpty) {
      throw ArgumentError(
        'timezone is required',
      );
    }

    if (apps.length > 200) {
      throw StateError(
        'Usage snapshot exceeds 200 apps. '
            'Nothing was uploaded.',
      );
    }

    if (sessions.length > 2000) {
      throw StateError(
        'Usage snapshot exceeds 2000 sessions. '
            'Nothing was uploaded.',
      );
    }

    final response = await HttpUtil().Authpost(
      _buildUrl(
        'usage/sync',
        const {},
      ),
      data: <String, dynamic>{
        'deviceId': normalizedDeviceId,
        'date': date.trim(),
        'timezone': timezone.trim(),
        'generatedAt': generatedAt,
        'apps': apps,
        'sessions': sessions,
      },
    );

    _ensureChildRequestSucceeded(response);
  }

  static void _ensureChildRequestSucceeded(
      dynamic response,
      ) {
    final decoded = _decodeIfJsonString(response);
    final root = _toStringKeyMap(decoded);

    if (root == null) {
      throw const FormatException(
        'Invalid child usage API response',
      );
    }

    if (
    root['status'] == false ||
        root['success'] == false
    ) {
      throw StateError(
        _extractErrorMessage(root) ??
            'Child usage request failed',
      );
    }
  }

  static void _validateIds({
    required int groupId,
    required int childId,
  }) {
    if (groupId <= 0) {
      throw ArgumentError.value(groupId, 'groupId', 'Must be greater than 0');
    }
    if (childId <= 0) {
      throw ArgumentError.value(childId, 'childId', 'Must be greater than 0');
    }
  }

  static String? _normalizeDeviceId(String? deviceId) {
    final trimmed = deviceId?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    return trimmed;
  }

  static String _buildUrl(
      String path,
      Map<String, String> query,
      ) {
    final normalizedBase = _base.replaceFirst(
      RegExp(r'/+$'),
      '',
    );

    final normalizedPath = path.replaceFirst(
      RegExp(r'^/+'),
      '',
    );

    final queryString = Uri(
      queryParameters: query,
    ).query;

    final url = '$normalizedBase/$normalizedPath';

    return queryString.isEmpty
        ? url
        : '$url?$queryString';
  }
  static Map<String, dynamic> _extractReport(dynamic raw, String marker) {
    final decoded = _decodeIfJsonString(raw);
    final root = _toStringKeyMap(decoded);
    if (root == null) {
      throw const FormatException('Invalid usage API response');
    }

    if (root['success'] == false || root['status'] == false) {
      final serverMessage = _extractErrorMessage(root);
      throw FormatException(serverMessage ?? 'Usage API returned an error');
    }

    if (_hasValidMarker(root, marker)) {
      return root;
    }

    final nestedData = _toStringKeyMap(root['data']);
    if (nestedData != null && _hasValidMarker(nestedData, marker)) {
      return nestedData;
    }

    final serverMessage = _extractErrorMessage(root);
    throw FormatException(serverMessage ?? 'Usage report data is missing');
  }

  static dynamic _decodeIfJsonString(dynamic raw) {
    if (raw is! String) return raw;
    try {
      return jsonDecode(raw);
    } on FormatException {
      throw const FormatException('Invalid JSON in usage API response');
    }
  }

  static Map<String, dynamic>? _toStringKeyMap(dynamic value) {
    if (value is! Map) return null;
    final result = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key is! String) return null;
      result[entry.key as String] = entry.value;
    }
    return result;
  }

  static bool _hasValidMarker(Map<String, dynamic> map, String marker) {
    final value = map[marker];
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    return true;
  }

  static String? _extractErrorMessage(Map<String, dynamic> map) {
    for (final key in const ['message', 'error']) {
      final value = map[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }
}