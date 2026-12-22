import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart' as dio;
import 'package:fgtracker/app/Core/constant/urls.dart';
import 'package:fgtracker/app/Core/util/http/http_util.dart';
import 'package:fgtracker/app/Model/banner_model.dart';
import 'package:fgtracker/app/Model/paid_banner_models.dart';
import 'package:http_parser/http_parser.dart';

class BannerRepo {
  static Future<bannermodel> getBanner({
    String? pincode,
    String? locality,
    String? city,
    String? state,
  }) async {
    final query = <String, dynamic>{};
    if (pincode != null && pincode.trim().isNotEmpty) {
      query['pincode'] = pincode.trim();
    }
    if (locality != null && locality.trim().isNotEmpty) {
      query['locality'] = locality.trim();
    }
    if (city != null && city.trim().isNotEmpty) {
      query['city'] = city.trim();
    }
    if (state != null && state.trim().isNotEmpty) {
      query['state'] = state.trim();
    }
    var response = await HttpUtil().get(
      Urls.banner,
      data: query.isEmpty ? null : query,
    );
    return bannermodel.fromJson(response);
  }

  static Future<BannerKycStatusResponse> getKycStatus() async {
    final response = await HttpUtil().get(Urls.bannerKycStatus);
    return BannerKycStatusResponse.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<Map<String, dynamic>> createPersonalDigilockerUrl({
    String? redirectUrl,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycPersonalDigilockerCreateUrl,
      data: {
        if (redirectUrl != null && redirectUrl.trim().isNotEmpty)
          'redirectUrl': redirectUrl.trim(),
      },
    );
    return (response['data'] as Map<String, dynamic>?) ?? const {};
  }

  static Future<Map<String, dynamic>> checkPersonalDigilockerStatus({
    required String verificationId,
    String? referenceId,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycPersonalDigilockerCheck,
      data: {
        'verificationId': verificationId,
        if (referenceId != null && referenceId.trim().isNotEmpty)
          'referenceId': referenceId.trim(),
      },
    );
    return (response['data'] as Map<String, dynamic>?) ?? const {};
  }

  static Future<BannerKycProfile> verifyPersonalPan(String pan) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycVerifyPan,
      data: {'pan': pan.trim().toUpperCase()},
    );
    return BannerKycProfile.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<BannerKycProfile> submitInternationalKyc({
    required String advertiserType,
    required String fullName,
    String? businessName,
    required File docFile,
  }) async {
    final fileName = docFile.path.split(Platform.pathSeparator).last;
    final ext = fileName.split('.').last.toLowerCase();
    final contentType = ext == 'pdf'
        ? MediaType('application', 'pdf')
        : MediaType(
            'image',
            ext == 'png' ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg'),
          );

    final formData = dio.FormData.fromMap({
      'advertiserType': advertiserType,
      'fullName': fullName.trim(),
      if (businessName != null && businessName.trim().isNotEmpty)
        'businessName': businessName.trim(),
      'mcmc_document': await dio.MultipartFile.fromFile(
        docFile.path,
        filename: fileName,
        contentType: contentType,
      ),
    });

    final response = await HttpUtil().Authpost(
      Urls.bannerKycInternational,
      formdata: formData,
      type: 'formdata',
    );
    return BannerKycProfile.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<BannerKycProfile> verifyBusinessGstin(String gstin) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycVerifyGstin,
      data: {'gstin': gstin.trim().toUpperCase()},
    );
    return BannerKycProfile.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<Map<String, dynamic>> sendPoliticianAadhaarOtp(
    String aadhaarNumber,
  ) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycAadhaarSendOtp,
      data: {'aadhaarNumber': aadhaarNumber.trim()},
    );
    return (response['data'] as Map<String, dynamic>?) ?? const {};
  }

  static Future<BannerKycProfile> verifyPoliticianAadhaarAndMcmc({
    required String refId,
    required String otp,
    required String aadhaarLast4,
    required String constituency,
    String? partyName,
    required File mcmcFile,
  }) async {
    final fileName = mcmcFile.path.split(Platform.pathSeparator).last;
    final ext = fileName.split('.').last.toLowerCase();
    final contentType = ext == 'pdf'
        ? MediaType('application', 'pdf')
        : MediaType(
            'image',
            ext == 'png' ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg'),
          );

    final formData = dio.FormData.fromMap({
      'refId': refId,
      'otp': otp.trim(),
      'aadhaarLast4': aadhaarLast4,
      'constituency': constituency.trim(),
      if (partyName != null && partyName.trim().isNotEmpty)
        'partyName': partyName.trim(),
      'mcmc_document': await dio.MultipartFile.fromFile(
        mcmcFile.path,
        filename: fileName,
        contentType: contentType,
      ),
    });

    final response = await HttpUtil().Authpost(
      Urls.bannerKycAadhaarVerifyOtp,
      formdata: formData,
      type: 'formdata',
    );
    return BannerKycProfile.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<Map<String, dynamic>> createPoliticianDigilockerUrl({
    String? redirectUrl,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycDigilockerCreateUrl,
      data: {
        if (redirectUrl != null && redirectUrl.trim().isNotEmpty)
          'redirectUrl': redirectUrl.trim(),
      },
    );
    return (response['data'] as Map<String, dynamic>?) ?? const {};
  }

  static Future<Map<String, dynamic>> checkPoliticianDigilockerStatus({
    required String verificationId,
    String? referenceId,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerKycDigilockerCheck,
      data: {
        'verificationId': verificationId,
        if (referenceId != null && referenceId.trim().isNotEmpty)
          'referenceId': referenceId.trim(),
      },
    );
    return (response['data'] as Map<String, dynamic>?) ?? const {};
  }

  static Future<BannerKycProfile> verifyPoliticianDigilockerAndMcmc({
    required String verificationId,
    String? referenceId,
    required String constituency,
    String? partyName,
    required File mcmcFile,
  }) async {
    final fileName = mcmcFile.path.split(Platform.pathSeparator).last;
    final ext = fileName.split('.').last.toLowerCase();
    final contentType = ext == 'pdf'
        ? MediaType('application', 'pdf')
        : MediaType(
            'image',
            ext == 'png' ? 'png' : (ext == 'webp' ? 'webp' : 'jpeg'),
          );

    final formData = dio.FormData.fromMap({
      'verificationId': verificationId,
      if (referenceId != null && referenceId.trim().isNotEmpty)
        'referenceId': referenceId.trim(),
      'constituency': constituency.trim(),
      if (partyName != null && partyName.trim().isNotEmpty)
        'partyName': partyName.trim(),
      'mcmc_document': await dio.MultipartFile.fromFile(
        mcmcFile.path,
        filename: fileName,
        contentType: contentType,
      ),
    });

    final response = await HttpUtil().Authpost(
      Urls.bannerKycDigilockerVerify,
      formdata: formData,
      type: 'formdata',
    );
    return BannerKycProfile.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<List<BannerPlanModel>> getPlans({
    String? currency,
    String? advertiserType,
    String? targetScope,
  }) async {
    final response = await HttpUtil().get(
      Urls.bannerPlans,
      data: {
        if (currency != null && currency.trim().isNotEmpty)
          'currency': currency.trim().toUpperCase(),
        if (advertiserType != null && advertiserType.trim().isNotEmpty)
          'advertiserType': advertiserType.trim().toLowerCase(),
        if (targetScope != null && targetScope.trim().isNotEmpty)
          'targetScope': targetScope.trim().toLowerCase(),
      },
    );
    final list = (response['data'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(BannerPlanModel.fromJson)
        .toList();
  }

  static Future<SlotAvailabilityResponse> getSlotAvailability({
    required int planId,
    required String startDate,
    String targetScope = 'all',
    String? targetState,
    String? targetCity,
    String? targetLocality,
    String? targetPincode,
    List<BannerTargetLocation>? targetLocations,
  }) async {
    final response = await HttpUtil().get(
      Urls.bannerSlotsAvailability,
      data: {
        'planId': planId,
        'startDate': startDate,
        'targetScope': targetScope,
        if (targetState != null && targetState.trim().isNotEmpty)
          'targetState': targetState.trim(),
        if (targetCity != null && targetCity.trim().isNotEmpty)
          'targetCity': targetCity.trim(),
        if (targetLocality != null && targetLocality.trim().isNotEmpty)
          'targetLocality': targetLocality.trim(),
        if (targetPincode != null && targetPincode.trim().isNotEmpty)
          'targetPincode': targetPincode.trim(),
        if (targetLocations != null && targetLocations.isNotEmpty)
          'targetLocations':
              jsonEncode(targetLocations.map((e) => e.toJson()).toList()),
      },
    );
    return SlotAvailabilityResponse.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<int> createDraft({
    required int planId,
    required int slotNumber,
    required String startDate,
    String targetScope = 'all',
    String? targetState,
    String? targetCity,
    String? targetLocality,
    String? targetPincode,
    List<BannerTargetLocation>? targetLocations,
    required String title,
    String? description,
    String? targetUrl,
    String? ctaText,
    required File imageFile,
  }) async {
    final fileName = imageFile.path.split(Platform.pathSeparator).last;
    final ext = fileName.split('.').last.toLowerCase();
    final subType = ext == 'png'
        ? 'png'
        : (ext == 'webp' ? 'webp' : (ext == 'gif' ? 'gif' : 'jpeg'));

    final formData = dio.FormData.fromMap({
      'planId': planId.toString(),
      'slotNumber': slotNumber.toString(),
      'startDate': startDate,
      'targetScope': targetScope,
      if (targetState != null && targetState.trim().isNotEmpty)
        'targetState': targetState.trim(),
      if (targetCity != null && targetCity.trim().isNotEmpty)
        'targetCity': targetCity.trim(),
      if (targetLocality != null && targetLocality.trim().isNotEmpty)
        'targetLocality': targetLocality.trim(),
      if (targetPincode != null && targetPincode.trim().isNotEmpty)
        'targetPincode': targetPincode.trim(),
      if (targetLocations != null && targetLocations.isNotEmpty)
        'targetLocations':
            jsonEncode(targetLocations.map((e) => e.toJson()).toList()),
      'title': title.trim(),
      if (description != null && description.trim().isNotEmpty)
        'description': description.trim(),
      if (targetUrl != null && targetUrl.trim().isNotEmpty)
        'targetUrl': targetUrl.trim(),
      if (ctaText != null && ctaText.trim().isNotEmpty)
        'ctaText': ctaText.trim(),
      'banner_image': await dio.MultipartFile.fromFile(
        imageFile.path,
        filename: fileName,
        contentType: MediaType('image', subType),
      ),
    });

    final response = await HttpUtil().Authpost(
      Urls.bannerDraft,
      formdata: formData,
      type: 'formdata',
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return (data['id'] as num).toInt();
  }

  static Future<List<BannerCouponItem>> getEligibleCoupons(
    int planId, {
    int locationCount = 1,
  }) async {
    final response = await HttpUtil().get(
      Urls.bannerEligibleCoupons,
      data: {'planId': planId, 'locationCount': locationCount},
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    final list = (data['coupons'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(BannerCouponItem.fromJson)
        .toList();
  }

  static Future<BannerCouponApplyResult> applyCoupon({
    required int planId,
    required String code,
    int locationCount = 1,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerApplyCoupon,
      data: {
        'planId': planId,
        'code': code.trim().toUpperCase(),
        'locationCount': locationCount,
      },
    );
    return BannerCouponApplyResult.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<BannerOrderResponse> createOrder(
    int bannerId, {
    String? couponCode,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerCreateOrder,
      data: {
        'bannerId': bannerId,
        if (couponCode != null && couponCode.trim().isNotEmpty)
          'couponCode': couponCode.trim().toUpperCase(),
      },
    );
    return BannerOrderResponse.fromJson(
      (response['data'] as Map<String, dynamic>?) ?? const {},
    );
  }

  static Future<void> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    await HttpUtil().Authpost(
      Urls.bannerVerifyPayment,
      data: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
  }

  static Future<List<UserBannerAdModel>> getMyBanners({
    String status = 'all',
  }) async {
    final response = await HttpUtil().get(
      Urls.myBanners,
      data: {'status': status},
    );
    final list = (response['data'] as List?) ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(UserBannerAdModel.fromJson)
        .toList();
  }

  static Future<void> resubmitRejectedBanner({
    required int bannerId,
    String? title,
    String? description,
    String? targetUrl,
    String? ctaText,
    File? imageFile,
  }) async {
    final map = <String, dynamic>{};
    if (title != null && title.trim().isNotEmpty) map['title'] = title.trim();
    if (description != null) map['description'] = description.trim();
    if (targetUrl != null) map['targetUrl'] = targetUrl.trim();
    if (ctaText != null) map['ctaText'] = ctaText.trim();

    if (imageFile != null) {
      final fileName = imageFile.path.split(Platform.pathSeparator).last;
      final ext = fileName.split('.').last.toLowerCase();
      final subType = ext == 'png'
          ? 'png'
          : (ext == 'webp' ? 'webp' : (ext == 'gif' ? 'gif' : 'jpeg'));
      map['banner_image'] = await dio.MultipartFile.fromFile(
        imageFile.path,
        filename: fileName,
        contentType: MediaType('image', subType),
      );
    }

    await HttpUtil().Authput(
      Urls.bannerResubmit(bannerId),
      formdata: dio.FormData.fromMap(map),
      type: 'formdata',
    );
  }

  static Future<void> requestRefund(int bannerId, {String? reason}) async {
    await HttpUtil().Authpost(
      Urls.bannerRefund(bannerId),
      data: {
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  static Future<int> renewBanner({
    required int bannerId,
    required int planId,
    required int slotNumber,
    required String startDate,
    String? targetScope,
    String? targetState,
    String? targetCity,
    String? targetPincode,
    List<BannerTargetLocation>? targetLocations,
  }) async {
    final response = await HttpUtil().Authpost(
      Urls.bannerRenew(bannerId),
      data: {
        'planId': planId,
        'slotNumber': slotNumber,
        'startDate': startDate,
        if (targetScope != null) 'targetScope': targetScope,
        if (targetState != null && targetState.trim().isNotEmpty)
          'targetState': targetState.trim(),
        if (targetCity != null && targetCity.trim().isNotEmpty)
          'targetCity': targetCity.trim(),
        if (targetPincode != null && targetPincode.trim().isNotEmpty)
          'targetPincode': targetPincode.trim(),
        if (targetLocations != null && targetLocations.isNotEmpty)
          'targetLocations':
              jsonEncode(targetLocations.map((e) => e.toJson()).toList()),
      },
    );
    final data = (response['data'] as Map<String, dynamic>?) ?? const {};
    return (data['id'] as num).toInt();
  }

  static Future<void> deleteDraft(int bannerId) async {
    await HttpUtil().Authdelete(Urls.bannerDeleteDraft(bannerId));
  }

  static Future<void> clearUnpaidDrafts() async {
    await HttpUtil().Authdelete(Urls.bannerClearUnpaidDrafts);
  }

  static Future<void> trackEvent(int bannerId, String event) async {
    try {
      await HttpUtil().post(
        Urls.bannerTrack(bannerId),
        data: {'event': event},
      );
    } catch (_) {
      // Analytics tracking must never disrupt UX
    }
  }
}
