import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Data/Services/app_data_settings.dart';
import 'package:fgtracker/app/Model/CommonRes.dart';
import 'package:fgtracker/app/Model/GroupRes.dart';
import 'package:fgtracker/app/Model/MemberDataRes.dart';
import 'package:fgtracker/app/Model/user_profileList_res.dart';

class GroupRepo {
  static Future<CommonResponse> createGroup(
    dynamic data, {
    String? imagePath,
  }) async {
    if (imagePath != null && imagePath.isNotEmpty) {
      final compressed =
          await AppDataSettings.compressImageForUpload(File(imagePath));
      final formData = FormData.fromMap({
        ...Map<String, dynamic>.from(data),
        'groupProfile': await MultipartFile.fromFile(compressed.path),
      });

      final response = await HttpUtil().Authpost(
        "/createGroup",
        formdata: formData,
        type: "formdata",
      );

      return CommonResponse.fromJson(response);
    }

    final response = await HttpUtil().Authpost(
      "/createGroup",
      data: data,
    );

    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> updateGroup(
    dynamic data, {
    String? imagePath,
    bool removeProfile = false,
  }) async {
    final formFields = Map<String, dynamic>.from(data);

    if (removeProfile) {
      formFields['removeProfile'] = 'true';
    }

    if (imagePath != null && imagePath.isNotEmpty) {
      final compressed =
          await AppDataSettings.compressImageForUpload(File(imagePath));
      formFields['groupProfile'] =
          await MultipartFile.fromFile(compressed.path);
    }

    if (imagePath != null && imagePath.isNotEmpty || removeProfile) {
      final formData = FormData.fromMap(formFields);

      final response = await HttpUtil().Authpost(
        "/updateGroup",
        formdata: formData,
        type: "formdata",
      );

      return CommonResponse.fromJson(response);
    }

    final response = await HttpUtil().Authpost(
      "/updateGroup",
      data: data,
    );

    return CommonResponse.fromJson(response);
  }

  static Future<GroupRes> getGroupData() async {
    var response = await HttpUtil().get(Urls.getAllGroup);
    return GroupRes.fromJson(response);
  }

  static Future<UserProfileListRes> getAllUserData() async {
    var response = await HttpUtil().get("/getAllUser");
    return UserProfileListRes.fromJson(response);
  }

  /// Matches device phone numbers on the server (`POST /api/contacts/match`)
  /// returning only matched FG users with minimal fields (no sensitive PII).
  /// Falls back to [getAllUserData] if the endpoint is not yet deployed (`404`).
  static Future<UserProfileListRes> matchContacts({
    required List<String> numbers,
  }) async {
    if (numbers.isEmpty) {
      return UserProfileListRes(status: true, userData: const []);
    }
    try {
      final response = await HttpUtil().Authpost(
        "/contacts/match",
        data: {"numbers": numbers},
      );
      if (response is Map) {
        final rawList = response['data'] ?? response['UserData'];
        if (response['status'] == true && rawList is List) {
          return UserProfileListRes(
            status: true,
            message: response['message']?.toString(),
            userData: rawList
                .whereType<Map>()
                .map((e) => UserListData.fromJson(Map<String, dynamic>.from(e)))
                .toList(),
          );
        }
      }
    } catch (e) {
      // Fallback for older backend deployments without /api/contacts/match
      final msg = e.toString().toLowerCase();
      if (!msg.contains('404') &&
          !msg.contains('cannot post') &&
          !msg.contains("can't find")) {
        rethrow;
      }
    }
    return getAllUserData();
  }

  static Future<CommonResponse> updateGroupStatus(dynamic param) async {
    var response = await HttpUtil().Authpost(
      "/deActivateGroup",
      data: param,
    );
    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> joinGroup(
    dynamic data, {
    String url = "joinGroup",
  }) async {
    var response = await HttpUtil().Authpost("/$url", data: data);
    return CommonResponse.fromJson(response);
  }

  static Future<MemberDataRes> getMemberData(String groupId) async {
    var response = await HttpUtil().get("/getMembers?groupId=$groupId");
    return MemberDataRes.fromJson(response);
  }

  static Future<CommonResponse> exitGroups(dynamic data) async {
    var response = await HttpUtil().Authpost("/exitGroup", data: data);
    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> addGroupMember(dynamic data) async {
    var response = await HttpUtil().Authpost(
      "/addGroupMember",
      data: data,
    );
    return CommonResponse.fromJson(response);
  }

  static Future<List<int>> getCoGroupMemberIds() async {
    try {
      final response = await HttpUtil().get("/getCoGroupMembers");
      if (response != null && response is Map) {
        final list = response['data'] ?? response['userIds'];
        if (list is List) {
          return list
              .map((e) => int.tryParse(e.toString()) ?? 0)
              .where((id) => id > 0)
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<CommonResponse> deleteGroupsMember(dynamic data) async {
    var response = await HttpUtil().Authpost(
      "/deleteGroupMember",
      data: data,
    );
    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> deleteGroups(dynamic data) async {
    var response = await HttpUtil().Authpost("/deleteGroup", data: data);
    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> promoteAdmin(dynamic data) async {
    var response = await HttpUtil().Authpost(
      "/promoteAdmin",
      data: data,
    );
    return CommonResponse.fromJson(response);
  }

  static Future<CommonResponse> demoteAdmin(dynamic data) async {
    var response = await HttpUtil().Authpost(
      "/demoteAdmin",
      data: data,
    );
    return CommonResponse.fromJson(response);
  }
}
