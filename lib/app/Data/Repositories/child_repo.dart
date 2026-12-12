import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Model/age_verification_model.dart';

class ChildRepo {
  static Future<AgeVerificationResponse> initiateAgeVerification({
    required String groupCode,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.initiateAgeVerification,
      data: {'groupCode': groupCode},
    );
    return AgeVerificationResponse.fromJson(Map<String, dynamic>.from(response));
  }

  static Future<AgeVerificationResponse> getAgeVerificationStatus(
    String sessionId,
  ) async {
    final response = await HttpUtil().get(
      '${Urls.ageVerificationStatus}/${Uri.encodeComponent(sessionId)}',
    );
    return AgeVerificationResponse.fromJson(Map<String, dynamic>.from(response));
  }
}
