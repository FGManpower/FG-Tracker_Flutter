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

  static Future<Map<String, dynamic>> createStarterSubscription({
    required String module,
    int? groupId,
  }) async {
    final res = await HttpUtil().post(
      Urls.razorpayStarterCreate,
      data: <String, dynamic>{
        'module': module,
        if (groupId != null) 'groupId': groupId,
      },
    );
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    return map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
  }

  static Future<Map<String, dynamic>> verifyStarterSubscription({
    required String module,
    required String razorpayPaymentId,
    required String razorpaySubscriptionId,
    required String razorpaySignature,
  }) async {
    final res = await HttpUtil().post(
      Urls.razorpayStarterVerify,
      data: <String, dynamic>{
        'module': module,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_subscription_id': razorpaySubscriptionId,
        'razorpay_signature': razorpaySignature,
      },
    );
    final map = res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
    return map['data'] is Map ? Map<String, dynamic>.from(map['data']) : map;
  }

  static Future<void> failStarterSubscription({
    required String module,
    required String razorpaySubscriptionId,
    String? reason,
  }) async {
    try {
      await HttpUtil().post(
        Urls.razorpayStarterFail,
        data: <String, dynamic>{
          'module': module,
          'razorpay_subscription_id': razorpaySubscriptionId,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
        },
      );
    } catch (_) {}
  }

  static Future<Map<String, dynamic>> cancelAutoRenew({
    required String module,
    required int subscriptionId,
  }) async {
    final res = await HttpUtil().post(
      Urls.razorpayCancelAutoRenew,
      data: <String, dynamic>{
        'module': module,
        'subscriptionId': subscriptionId,
      },
    );
    return res is Map ? Map<String, dynamic>.from(res) : <String, dynamic>{};
  }
}
