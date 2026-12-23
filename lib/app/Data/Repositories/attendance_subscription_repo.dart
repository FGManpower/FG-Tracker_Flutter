import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';

class AttendanceSubscriptionRepo {
  static Future<AttendanceSubscriptionStatusModel> getSubscriptionStatus(
      int groupId) async {
    final response =
        await HttpUtil().get('/attendance/subscription/status?groupId=$groupId');
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendanceSubscriptionStatusModel.fromJson(data);
  }

  static Future<Map<String, dynamic>> startTrial(int groupId) async {
    final response = await HttpUtil().Authpost(
      '/attendance/trial/start',
      data: {'groupId': groupId},
    );
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<({String currency, List<AttendancePlanModel> plans})> getPlans({
    String? currency,
    bool? includeSafeZone,
  }) async {
    final params = <String>[
      if (currency != null && currency.trim().isNotEmpty)
        'currency=${currency.trim().toUpperCase()}',
      if (includeSafeZone != null) 'includeSafeZone=$includeSafeZone',
    ];
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final response = await HttpUtil().get('/attendance/plans$qs');
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final detectedCurrency =
        (data['currency'] ?? 'INR').toString().toUpperCase();
    final rawPlans = (data['plans'] as List?) ?? const [];
    final plans = rawPlans
        .whereType<Map<String, dynamic>>()
        .map(AttendancePlanModel.fromJson)
        .toList();
    return (currency: detectedCurrency, plans: plans);
  }

  static Future<List<AttendanceCouponModel>> getEligibleCoupons({
    required int planId,
    required int purchasedSeats,
  }) async {
    final response = await HttpUtil().get(
      '/attendance/coupons/eligible?planId=$planId&purchasedSeats=$purchasedSeats',
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final raw = (data['coupons'] as List?) ?? const [];
    return raw
        .whereType<Map<String, dynamic>>()
        .map(AttendanceCouponModel.fromJson)
        .toList();
  }

  static Future<AttendanceOrderSummaryModel> getOrderSummary({
    required int planId,
    required int purchasedSeats,
    String? couponCode,
    String orderPurpose = 'new_subscription',
    bool includeSafeZone = false,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/orders/summary',
      data: {
        'planId': planId,
        'purchasedSeats': purchasedSeats,
        'orderPurpose': orderPurpose,
        'includeSafeZone': includeSafeZone,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim().toUpperCase(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendanceOrderSummaryModel.fromJson(data);
  }

  static Future<AttendanceMyPlanModel> getMyPlan({int? groupId}) async {
    final qs = groupId != null ? '?groupId=$groupId' : '';
    final response = await HttpUtil().get('/attendance/my-plan$qs');
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendanceMyPlanModel.fromJson(data);
  }

  static Future<AttendanceMyMembersRes> getMyMembers(
      {int? subscriptionId}) async {
    final qs =
        subscriptionId != null ? '?subscriptionId=$subscriptionId' : '';
    final response = await HttpUtil().get('/attendance/my-members$qs');
    return AttendanceMyMembersRes.fromJson(
        Map<String, dynamic>.from(response as Map));
  }

  static Future<AttendancePaymentOrderModel> createOrder({
    int? groupId,
    required int planId,
    required int purchasedSeats,
    String? couponCode,
    String orderPurpose = 'new_subscription',
    int? subscriptionId,
    bool includeSafeZone = false,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/payment/create-order',
      data: {
        if (groupId != null) 'groupId': groupId,
        'planId': planId,
        'purchasedSeats': purchasedSeats,
        'orderPurpose': orderPurpose,
        'includeSafeZone': includeSafeZone,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim().toUpperCase(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendancePaymentOrderModel.fromJson(data);
  }

  static Future<AttendancePaymentOrderModel> renewSubscription({
    int? groupId,
    required int subscriptionId,
    int? planId,
    int? purchasedSeats,
    String? couponCode,
    bool includeSafeZone = false,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/payment/renew',
      data: {
        if (groupId != null) 'groupId': groupId,
        'subscriptionId': subscriptionId,
        'includeSafeZone': includeSafeZone,
        if (planId != null) 'planId': planId,
        if (purchasedSeats != null) 'purchasedSeats': purchasedSeats,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim().toUpperCase(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendancePaymentOrderModel.fromJson(data);
  }

  static Future<AttendancePaymentOrderModel> topupSeats({
    int? groupId,
    required int additionalSeats,
    int? subscriptionId,
    int? planId,
    String? couponCode,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/payment/topup-seats',
      data: {
        if (groupId != null && groupId > 0) 'groupId': groupId,
        'additionalSeats': additionalSeats,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
        if (planId != null) 'planId': planId,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim().toUpperCase(),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return AttendancePaymentOrderModel.fromJson(data);
  }

  static Future<Map<String, dynamic>> verifyPayment({
    required int paymentId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/payment/verify',
      data: {
        'paymentId': paymentId,
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
    return Map<String, dynamic>.from(response as Map);
  }

  static Future<Map<String, dynamic>> getPaymentStatus(int paymentId) async {
    final response =
        await HttpUtil().get('/attendance/payment/status/$paymentId');
    return Map<String, dynamic>.from(
        (response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> recordPaymentFailure({
    required int paymentId,
    String? errorCode,
    String? errorDescription,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/payment/fail',
      data: {
        'paymentId': paymentId,
        if (errorCode != null) 'errorCode': errorCode,
        if (errorDescription != null) 'errorDescription': errorDescription,
      },
    );
    return Map<String, dynamic>.from(
        (response['data'] as Map?) ?? const {});
  }

  static Future<Map<String, dynamic>> updateMemberSeats({
    int? groupId,
    int? subscriptionId,
    String? action,
    List<int>? replaceUserIds,
    List<int>? targetUserIds,
    int? targetUserId,
    int? replaceUserId,
    int? removeUserId,
  }) async {
    final response = await HttpUtil().Authpost(
      '/attendance/update-member-subscription',
      data: {
        if (groupId != null) 'groupId': groupId,
        if (subscriptionId != null) 'subscriptionId': subscriptionId,
        if (action != null) 'action': action,
        if (replaceUserIds != null) 'replaceUserIds': replaceUserIds,
        if (targetUserIds != null) 'targetUserIds': targetUserIds,
        if (targetUserId != null) 'targetUserId': targetUserId,
        if (replaceUserId != null) 'replaceUserId': replaceUserId,
        if (removeUserId != null) 'removeUserId': removeUserId,
      },
    );
    return Map<String, dynamic>.from(response as Map);
  }
}
