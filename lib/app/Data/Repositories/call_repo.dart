import 'package:fgtracker/l10n/l10n.dart';
import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../Core/constant/pref_res.dart';
import '../../Core/constant/urls.dart';
import '../../Core/util/http/http_util.dart';
import '../../modules/mediaStream/Services/call_end_probe.dart';
import '../../Model/CallDetail.dart';
import '../../Model/CommonRes.dart';
import '../../Model/callDetailRes.dart';
import '../../Model/recent_call.dart';

class CallRepo {
  static Future<callDetailRes> callDetailData(String callId) async {
    var response = await HttpUtil().get("/getCallDetail?callId=$callId");
    return callDetailRes.fromJson(response);
  }

  static Future<recent_Call_Res> getRecentCall({
    String page = "0",
    String type = "all",
  }) async {
    var response = await HttpUtil().getRecentCall(
      "${Urls.recentCallHistory}?page=$page&type=$type",
    );
    log("[CallRepo] Recent Calls Response: $response");
    return recent_Call_Res.fromJson(response);
  }

  static Future<CommonResponse> updateCallingStatus({
    required dynamic callId,
    remoteUserId,
    callingStatus,
  }) async {
    dynamic param = {
      "callId": callId,
      "remoteUserId": remoteUserId,
      "callingStatus": callingStatus,
    };
    var response = await HttpUtil().updateCallingStatusPost(
      Urls.callingStatus,
      data: param,
    );
    log("[CallRepo] Update Calling Status Response: $response");
    return CommonResponse.fromJson(response);
  }

  /// Server status of a call (`callDetail.status`, lower case), or `null`
  /// when it is unknown: no token, no network, timeout, non-200, bad body.
  ///
  /// `null` must never be read as "ended": the old [isCallActive] returned
  /// `false` on any error, which would dismiss a real ringing call when the
  /// phone is offline (BUG-CALL-24). Used to clear stale ringing calls on
  /// app start / resume (BUG-CALL-10).
  static Future<String?> fetchCallStatus(
    String callId, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final Map<dynamic, dynamic>? detail =
        await _fetchCallDetail(callId, timeout: timeout);
    if (detail == null) return null;
    final String? status = detail['status']?.toString().trim().toLowerCase();
    return (status == null || status.isEmpty) ? null : status;
  }

  /// Status + end time of a call, or `null` when unknown (same rules as
  /// [fetchCallStatus]). Used during a live call to find out whether the
  /// other side already hung up when the socket `callEnded` was lost.
  static Future<CallServerState?> fetchCallServerState(
    String callId, {
    Duration timeout = const Duration(seconds: 4),
  }) async {
    final Map<dynamic, dynamic>? detail =
        await _fetchCallDetail(callId, timeout: timeout);
    if (detail == null) return null;
    final String status =
        detail['status']?.toString().trim().toLowerCase() ?? '';
    if (status.isEmpty) return null;
    bool has(dynamic v) {
      final String t = v?.toString().trim() ?? '';
      return t.isNotEmpty && t != 'null' && t != '0';
    }

    return CallServerState(
      status: status,
      hasEndedAt: has(detail['ended_at']) ||
          has(detail['endedAt']) ||
          has(detail['end_time']) ||
          has(detail['endTime']),
    );
  }

  static Future<Map<dynamic, dynamic>?> _fetchCallDetail(
    String callId, {
    required Duration timeout,
  }) async {
    if (callId.isEmpty || callId == 'null') return null;
    try {
      final pref = await SharedPreferences.getInstance();
      final token = pref.get(PrefConst.STORAGE_USER_TOKEN_KEY);
      if (token == null || token.toString().isEmpty) return null;

      final Uri uri = Uri.parse('${ConstRes.aBaseUrl}getCallDetail')
          .replace(queryParameters: <String, String>{'callId': callId});
      final response = await http.get(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(timeout);
      if (response.statusCode != 200) return null;

      final dynamic data = jsonDecode(response.body);
      if (data is! Map) return null;
      final dynamic detail = data['callDetail'];
      return detail is Map ? detail : null;
    } catch (e) {
      log("[CALL] fetchCallStatus unknown: ${e.runtimeType}");
      return null;
    }
  }

  Future<bool> isCallActive(String callId) async {
    try {
      var pref = await SharedPreferences.getInstance();

      final token = pref.get(PrefConst.STORAGE_USER_TOKEN_KEY);
      final response = await http.get(
        Uri.parse(
          '${ConstRes.aBaseUrl}/getCallDetail?callId=$callId',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        final status = data['callDetail']?['status']?.toString().toLowerCase();

        return !(status == 'missed' ||
            status == 'rejected' ||
            status == 'ended');
      }
    } catch (e) {
      log("Call Status Check Error => $e");
    }

    return false;
  }

  static Future<CallHistoryDetailRes> getCallHistoryDetail(String callId) async {
    var response = await HttpUtil().get("/getCallDetail?callId=$callId");
    log("[CallRepo] Call History Detail ($callId) Response: $response");

    if (response is String) {
      return CallHistoryDetailRes.fromJson(jsonDecode(response));
    }
    return CallHistoryDetailRes.fromJson(response);
  }

  static Future<CommonResponse> deleteSingleCallHistory({
    required String callId,
  }) async {
    try {
      final response = await HttpUtil().Authdelete(
        Urls.recentCallHistory,
        queryParameteres: {"callId": callId},
        data: {"callId": callId},
      );
      log("[CallRepo] deleteSingleCallHistory ($callId) Response: $response");
      if (response is Map<String, dynamic>) {
        return CommonResponse.fromJson(response);
      } else if (response is Map) {
        return CommonResponse.fromJson(Map<String, dynamic>.from(response));
      }
      return CommonResponse(
        status: true,
        message: appL10n.repo_callDeleted,
      );
    } catch (e) {
      log("[CallRepo] deleteSingleCallHistory ($callId) error: $e");
      return CommonResponse(status: false, message: e.toString());
    }
  }

  static Future<CommonResponse> deleteMultipleCallHistory({
    required List<String> callIds,
  }) async {
    try {
      final response = await HttpUtil().Authdelete(
        Urls.recentCallHistory,
        data: {"callIds": callIds},
      );
      log("[CallRepo] deleteMultipleCallHistory ($callIds) Response: $response");
      if (response is Map<String, dynamic>) {
        return CommonResponse.fromJson(response);
      } else if (response is Map) {
        return CommonResponse.fromJson(Map<String, dynamic>.from(response));
      }
      return CommonResponse(
        status: true,
        message: appL10n.repo_selectedCallsDeleted,
      );
    } catch (e) {
      log("[CallRepo] deleteMultipleCallHistory error: $e");
      return CommonResponse(status: false, message: e.toString());
    }
  }

  static Future<CommonResponse> clearAllCallHistory() async {
    try {
      final response = await HttpUtil().Authdelete(
        Urls.recentCallHistory,
        data: {"clearAll": true},
      );
      log("[CallRepo] clearAllCallHistory Response: $response");
      if (response is Map<String, dynamic>) {
        return CommonResponse.fromJson(response);
      } else if (response is Map) {
        return CommonResponse.fromJson(Map<String, dynamic>.from(response));
      }
      return CommonResponse(
        status: true,
        message: appL10n.repo_allCallsCleared,
      );
    } catch (e) {
      log("[CallRepo] clearAllCallHistory error: $e");
      return CommonResponse(status: false, message: e.toString());
    }
  }

  static Future<Map<String, dynamic>> createCallLink({
    bool isVideo = false,
  }) async {
    try {
      final response = await HttpUtil().Authpost(
        Urls.createCallLink,
        data: <String, dynamic>{'isVideo': isVideo},
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false, 'message': 'Invalid response'};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getCallLinkDetails(
    String linkToken,
  ) async {
    try {
      final response = await HttpUtil().get(
        Urls.getCallLinkDetails(linkToken.trim()),
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false, 'message': 'Invalid response'};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> joinCallLink(String linkToken) async {
    try {
      final response = await HttpUtil().Authpost(
        Urls.joinCallLink(linkToken.trim()),
        data: <String, dynamic>{},
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false, 'message': 'Invalid response'};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> deactivateCallLink(
    String linkToken,
  ) async {
    try {
      final response = await HttpUtil().Authdelete(
        Urls.deactivateCallLink(linkToken.trim()),
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false, 'message': 'Invalid response'};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> getCallPrivacy() async {
    try {
      final response = await HttpUtil().get(Urls.callPrivacy);
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateCallPrivacy({
    bool? callsRelayOnly,
    bool? silenceUnknownCallers,
  }) async {
    try {
      final response = await HttpUtil().Authpost(
        Urls.callPrivacy,
        data: <String, dynamic>{
          if (callsRelayOnly != null) 'callsRelayOnly': callsRelayOnly,
          if (silenceUnknownCallers != null)
            'silenceUnknownCallers': silenceUnknownCallers,
        },
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> submitCallFeedback({
    required String callId,
    required int rating,
    String? feedback,
  }) async {
    try {
      final cleanId = callId.replaceFirst(RegExp(r'^call_'), '').trim();
      final response = await HttpUtil().Authpost(
        Urls.callFeedback(cleanId),
        data: <String, dynamic>{
          'rating': rating,
          if (feedback != null && feedback.trim().isNotEmpty)
            'feedback': feedback.trim(),
        },
      );
      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getActiveGroupCalls({
    String? groupId,
  }) async {
    try {
      final url = (groupId != null && groupId.isNotEmpty)
          ? '${Urls.activeGroupCalls}?groupId=${Uri.encodeQueryComponent(groupId)}'
          : Urls.activeGroupCalls;
      final response = await HttpUtil().get(url);
      if (response is Map && response['status'] == true && response['data'] is List) {
        return (response['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return <Map<String, dynamic>>[];
    } catch (e) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<Map<String, dynamic>> createScheduledCall({
    String? groupId,
    required String title,
    String? description,
    bool isVideo = false,
    required DateTime scheduledAt,
    List<String>? participantIds,
  }) async {
    try {
      final response = await HttpUtil().Authpost(
        Urls.scheduledCalls,
        data: <String, dynamic>{
          if (groupId != null && groupId.isNotEmpty) 'groupId': int.tryParse(groupId) ?? groupId,
          'title': title.trim(),
          if (description != null && description.trim().isNotEmpty)
            'description': description.trim(),
          'isVideo': isVideo,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
          if (participantIds != null && participantIds.isNotEmpty)
            'participantIds': participantIds,
        },
      );
      if (response is Map) return Map<String, dynamic>.from(response);
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<List<Map<String, dynamic>>> getScheduledCalls({
    String? groupId,
  }) async {
    try {
      final url = (groupId != null && groupId.isNotEmpty)
          ? '${Urls.scheduledCalls}?groupId=${Uri.encodeQueryComponent(groupId)}'
          : Urls.scheduledCalls;
      final response = await HttpUtil().get(url);
      if (response is Map && response['status'] == true && response['data'] is List) {
        return (response['data'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
      return <Map<String, dynamic>>[];
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<Map<String, dynamic>> cancelScheduledCall(dynamic scheduleId) async {
    try {
      final response = await HttpUtil().Authdelete(
        Urls.cancelScheduledCall(scheduleId),
      );
      if (response is Map) return Map<String, dynamic>.from(response);
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> updateScheduledCall(
    dynamic scheduleId, {
    required String title,
    required bool isVideo,
    required DateTime scheduledAt,
  }) async {
    try {
      final response = await HttpUtil().Authput(
        '${Urls.scheduledCalls}/$scheduleId',
        data: <String, dynamic>{
          'title': title.trim(),
          'isVideo': isVideo,
          'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        },
      );
      if (response is Map) return Map<String, dynamic>.from(response);
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> startScheduledCall(dynamic scheduleId) async {
    try {
      final response = await HttpUtil().Authpost(
        Urls.startScheduledCall(scheduleId),
        data: <String, dynamic>{},
      );
      if (response is Map) return Map<String, dynamic>.from(response);
      return <String, dynamic>{'status': false};
    } catch (e) {
      return <String, dynamic>{'status': false, 'message': e.toString()};
    }
  }
}