import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Model/ProfileRes.dart';
import 'package:fgtracker/app/modules/Track/Controller/GroupTrackController.dart';
import 'package:fgtracker/app/modules/home/Controller/LiveStatus_controller.dart';
import 'package:get/get.dart';

class ProfileRepo {
  static UserData? cachedUserData;

  static void clearCache() {
    cachedUserData = null;
  }

  static String? _cleanValue(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower == 'null' || lower == 'unknown') return null;
    return trimmed;
  }

  static Future<ProfileRes> getProfileData() async {
    var response = await HttpUtil().get("/getProfile");
    ProfileRes profileRes = ProfileRes.fromJson(response);
    if (profileRes.status == true && profileRes.data != null) {
      final user = profileRes.data!;
      cachedUserData = user;

      final cleanEmail = _cleanValue(user.email);
      if (cleanEmail != null) {
        Global.storageServices.setString(PrefConst.userEmail, cleanEmail);
      } else {
        Global.storageServices.remove(PrefConst.userEmail);
      }

      final cleanName = _cleanValue(user.name);
      if (cleanName != null) {
        Global.storageServices.setString(PrefConst.userName, cleanName);
      }

      final cleanPhone = _cleanValue(user.mobileNo);
      if (cleanPhone != null) {
        Global.storageServices.setString(PrefConst.userPhone, cleanPhone);
      }

      final cleanImage = _cleanValue(user.profileImage);
      if (cleanImage != null) {
        Global.storageServices.setString(PrefConst.profileImage, cleanImage);
      }

      if (user.userId != null) {
        Global.storageServices
            .setString(PrefConst.userId, user.userId.toString());
      }

      if (user.locationSharing != null) {
        final bool locSharing = user.locationSharing!;
        await Global.storageServices.setBool(
          PrefConst.locationSharing,
          locSharing,
        );
        if (Get.isRegistered<GroupTrackingController>()) {
          Get.find<GroupTrackingController>().isLocationSharing.value =
              locSharing;
        }
        if (Get.isRegistered<LivesStatusController>()) {
          Get.find<LivesStatusController>().isMyPrivateModeOn.value =
              !locSharing;
        }
      }
    }
    return profileRes;
  }
}
