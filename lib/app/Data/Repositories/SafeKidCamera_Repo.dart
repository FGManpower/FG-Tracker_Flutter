import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Model/safe_kid_camera_session_model.dart';
import 'package:flutter/foundation.dart';

class SafeKidCameraRepository {
  SafeKidCameraRepository._();

  static Future<SafeKidCameraSessionModel> createSession({
    required int groupId,
    required int childId,
  }) async {
    debugPrint('[SAFE KID] groupId: $groupId');
    debugPrint('[SAFE KID] childId: $childId');
    final response = await HttpUtil().Authpost(
      "/safe-kid/camera/sessions",
      data: {
        "groupId": groupId,
        "childId": childId,
      },
    );

    return SafeKidCameraSessionModel.fromJson(_extractData(response));
  }

  static Future<SafeKidCameraSessionModel> getSession(
    String sessionId,
  ) async {
    final response = await HttpUtil().get(
      "/safe-kid/camera/sessions/$sessionId",
    );

    return SafeKidCameraSessionModel.fromJson(_extractData(response));
  }

  static Future<SafeKidCameraSessionModel> stopSession({
    required String sessionId,
    required String reason,
  }) async {
    final response = await HttpUtil().Authpost(
      "/safe-kid/camera/sessions/$sessionId/stop",
      data: {"reason": reason},
    );

    return SafeKidCameraSessionModel.fromJson(_extractData(response));
  }

  static Future<SafeKidCameraSessionModel> updateCameraState({
    required String sessionId,
    required String cameraState,
  }) async {
    // ⚠ verify HttpUtil actually has Authpatch — see check below
    final response = await HttpUtil().Authpatch(
      "/safe-kid/camera/sessions/$sessionId/state",
      data: {"cameraState": cameraState},
    );

    return SafeKidCameraSessionModel.fromJson(_extractData(response));
  }

  static Map<String, dynamic> _extractData(dynamic responseData) {
    if (responseData is! Map) {
      throw Exception("Invalid server response");
    }

    final data = responseData["data"];

    if (data is! Map) {
      throw Exception(
        responseData["message"]?.toString() ?? "Invalid server data",
      );
    }

    return Map<String, dynamic>.from(data);
  }
}
