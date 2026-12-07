import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';

class TrialOverviewRepo {
  static Future<TrialOverviewModel> getTrialOverview() async {
    final response = await HttpUtil().get(Urls.trialOverview);
    final raw = response is Map ? Map<String, dynamic>.from(response) : <String, dynamic>{};
    final data = raw['data'] is Map
        ? Map<String, dynamic>.from(raw['data'])
        : raw;
    return TrialOverviewModel.fromJson(data);
  }

  static Future<Map<String, dynamic>> startModuleTrial(String module) async {
    switch (module) {
      case 'attendance':
        final res = await HttpUtil().post(
          Urls.attendanceTrialStart,
          data: const <String, dynamic>{},
        );
        return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      case 'walkie':
        final res = await HttpUtil().post(
          Urls.walkieTrialStart,
          data: const <String, dynamic>{},
        );
        return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      case 'safe_zone':
        final res = await HttpUtil().post(
          Urls.safeTrialStart,
          data: const <String, dynamic>{'featureType': 'safe_zone'},
        );
        return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      case 'safe_route':
        final res = await HttpUtil().post(
          Urls.safeTrialStart,
          data: const <String, dynamic>{'featureType': 'safe_route'},
        );
        return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
      default:
        throw Exception('Free trial is not supported for module: $module');
    }
  }
}
