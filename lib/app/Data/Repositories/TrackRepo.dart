import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Model/LocationDataRes.dart';
import 'package:fgtracker/app/Model/UsersWithinRadiusRes.dart';
import 'package:fgtracker/app/Model/group_member_model.dart';
import 'dart:developer';
import 'package:flutter/foundation.dart';
import 'GroupRepo.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
class TrackRepo {
  static Future<UsersWithinRadiusRes> getUsersWithinRadius({
    required dynamic userId,
    required dynamic userLat,
    required dynamic userLong,
    required dynamic radius,
  }) async {
    int formattedRadius = 1000;
    if (radius != null) {
      final String raw = radius.toString().trim().toLowerCase();
      final String clean = raw.replaceAll('km', '').replaceAll('m', '').trim();
      final double? parsed = double.tryParse(clean);
      if (parsed != null && parsed > 0) {
        if (raw.contains('km') || parsed < 50) {
          formattedRadius = (parsed * 1000).round();
        } else {
          formattedRadius = parsed.round();
        }
      }
    }

    final queryParams = {
      "userId": userId,
      "userLat": userLat,
      "userLong": userLong,
      "lat": userLat,
      "long": userLong,
      "radius": formattedRadius,
    };

    dynamic response;

    // 1. Primary: query /users-within-radius
    try {
      AppLog.d(
        "📍 [TrackRepo] GET ${Urls.usersWithinRadius} - params: $queryParams",
      );

      response = await HttpUtil().get(
        Urls.usersWithinRadius,
        data: queryParams,
      );

      AppLog.d(
        "📍 [TrackRepo] Response from /users-within-radius: $response",
      );
    } catch (e) {
      AppLog.d(
        "⚠️ /users-within-radius failed: $e, trying fallback",
      );
    }

    // 2. Fallback only if primary query completely failed (network error / null response)
    if (response == null) {
      try {
        final res2 = await HttpUtil().get(
          Urls.userWithinRadiusFallback,
          data: queryParams,
        );
        if (res2 != null) {
          response = res2;
        }
      } catch (_) {}
    }

    try {
      if (response is Map<String, dynamic>) {
        return UsersWithinRadiusRes.fromJson(response);
      } else if (response is Map) {
        return UsersWithinRadiusRes.fromJson(
          Map<String, dynamic>.from(response),
        );
      } else if (response is List) {
        return UsersWithinRadiusRes.fromJson({
          "status": true,
          "data": response,
        });
      }

      return UsersWithinRadiusRes.fromJson({});
    } catch (parseErr) {
      AppLog.d(
        "❌ [TrackRepo] JSON parse error in getUsersWithinRadius: $parseErr",
      );

      return UsersWithinRadiusRes(
        status: false,
        message: parseErr.toString(),
        data: [],
      );
    }
  }

  static Future<LocationDataRes> getUserLocationData(
    int groupId,
  ) async {
    try {
      AppLog.d(
        "📍 [TrackRepo] GET /getGrouplocationsData?groupId=$groupId",
      );

      final response = await HttpUtil().get(
        "/getGrouplocationsData?groupId=$groupId",
      );

      AppLog.d(
        "📍 [TrackRepo] Response from /getGrouplocationsData: $response",
      );

      final parsed = LocationDataRes.fromJson(response);

      if (parsed.status == true &&
          parsed.locations != null &&
          parsed.locations!.isNotEmpty) {
        return parsed;
      }
    } catch (e) {
      AppLog.d(
        "❌ [TrackRepo] Error in getUserLocationData: $e",
      );
    }

    try {
      AppLog.d(
        "🔄 [TrackRepo] Falling back to /getMembers?groupId=$groupId",
      );

      final membersRes = await GroupRepo.getMemberData(
        groupId.toString(),
      );

      if (membersRes.status == true && membersRes.memberData != null) {
        final List<LocationData> fallbackList = membersRes.memberData!.map((m) {
          return LocationData(
            id: m.id,
            userId: m.userId,
            groupId: m.groupId,
            name: m.name,
            profileImage: m.profileImage,
            isCreator: m.isCreator,
            isOnline: m.isOnline,
            lastSeen: m.lastSeen,
            locationSharing: m.locationSharing ?? true,
            latitude: 0.0,
            longitude: 0.0,
          );
        }).toList();

        return LocationDataRes(
          status: true,
          message: "Loaded members",
          locations: fallbackList,
        );
      }
    } catch (fallbackErr) {
      AppLog.d(
        "❌ [TrackRepo] Fallback error: $fallbackErr",
      );
    }

    return LocationDataRes(
      status: false,
      message: appL10n.repo_loadLocationsFailed,
      locations: [],
    );
  }

  static Future<GroupMemberModel> getGroupMember({
    String page = '1',
    String filter = 'all',
    int limit = 20,
    String? groupId,
  }) async {
    try {
      String url = '${Urls.allGroupMembers}'
          '?filter=$filter'
          '&page=$page'
          '&limit=$limit';

      if (groupId != null && groupId.trim().isNotEmpty) {
        url += '&groupId=${groupId.trim()}';
      }

      final response = await HttpUtil().get(url);

      if (response is Map<String, dynamic>) {
        return GroupMemberModel.fromJson(response);
      }

      if (response is Map) {
        return GroupMemberModel.fromJson(
          Map<String, dynamic>.from(response),
        );
      }

      if (response is List) {
        return GroupMemberModel.fromJson({
          "status": true,
          "filter": filter,
          "data": {
            filter == 'all'
                ? "allMember"
                : (filter == 'private' ? "private" : "active"): response,
          },
        });
      }

      return GroupMemberModel(
        status: false,
        message: appL10n.repo_invalidResponse,
      );
    } catch (e) {
      log("❌ [TrackRepo] getGroupMember Error: $e");
      AppLog.d("❌ [TrackRepo] getGroupMember Error: $e");

      return GroupMemberModel(
        status: false,
        message: e.toString(),
      );
    }
  }

  static Future<LocationDataRes> getContactsLocations() async {
    try {
      AppLog.d("📍 [TrackRepo] GET /contacts-locations");
      final response = await HttpUtil().get("/contacts-locations");
      return LocationDataRes.fromJson(response);
    } catch (e) {
      AppLog.d("❌ [TrackRepo] Error in getContactsLocations: $e");
      return LocationDataRes(
        status: false,
        message: appL10n.repo_loadLocationsFailed,
        locations: [],
      );
    }
  }

  static Future<GroupMemberModel> getPrivateMembers({
    String page = '1',
    int limit = 20,
  }) async {
    return getGroupMember(
      page: page,
      filter: 'private',
      limit: limit,
    );
  }

  static Future<bool> updateLocationSharing(
    bool locationSharing,
  ) async {
    try {
      final response = await HttpUtil().Authpost(
        "/location-sharing/update",
        data: {
          "userId": int.parse(
            Global.storageServices.get(PrefConst.userId).toString(),
          ),
          "locationSharing": locationSharing,
        },
      );

      return response["status"] == true;
    } catch (_) {
      return false;
    }
  }
}
