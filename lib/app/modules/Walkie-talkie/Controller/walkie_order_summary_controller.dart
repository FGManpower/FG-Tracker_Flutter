import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/walkie_plan_repo.dart';
import 'package:fgtracker/app/global_widget/auto_fit_text.dart';
import 'package:fgtracker/app/Model/walkie_coupon_model.dart';
import 'package:fgtracker/app/Model/walkie_create_order_model.dart';
import 'package:fgtracker/app/Model/walkie_order_summary_model.dart';
import 'package:fgtracker/app/Model/walkie_payment_order_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Razorpay/Controller/razorpay_payment_controller.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_pending_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
class WalkieOrderSummaryController extends GetxController {
  late final PlatformRazorpayGateway _razorpay;
  late final Rx<WalkiePaymentOrderModel> order;

  final RxBool isProcessingPayment = false.obs;
  final RxBool isLoadingCoupons = false.obs;
  final RxBool isLoadingSummary = false.obs;
  final RxBool isApplyingCoupon = false.obs;
  final RxnString applyingCouponCode = RxnString();
  final RxString errorMessage = ''.obs;

  final RxList<WalkieCouponItem> eligibleCoupons = <WalkieCouponItem>[].obs;
  final Rxn<WalkieCouponItem> selectedCoupon = Rxn<WalkieCouponItem>();
  final Rxn<WalkieAppliedCouponData> appliedCouponData =
      Rxn<WalkieAppliedCouponData>();
  final Rxn<WalkieOrderSummaryData> summaryData = Rxn<WalkieOrderSummaryData>();
  final Rxn<WalkieCreateOrderData> createOrderData =
      Rxn<WalkieCreateOrderData>();

  final RxDouble dynamicDiscount = 0.0.obs;
  final RxnString dynamicCouponCode = RxnString();
  final RxBool userExplicitlyAppliedCoupon = false.obs;
  final RxnString appleStorePrice = RxnString();
  final RxnDouble appleStoreRawPrice = RxnDouble();
  final RxnString appleStoreCurrency = RxnString();

  // Selected Payment Method & Sub-options
  final RxString selectedPaymentMethod = 'upi'.obs; // 'upi', 'card', 'netbanking', 'wallet'
  final RxString selectedUpiApp = 'gpay'.obs; // 'gpay', 'phonepe', 'paytm', 'bhim', 'cred', 'amazonpay'
  final RxString selectedUpiTab = 'apps'.obs; // 'apps', 'vpa', 'qr'
  final RxString customUpiVpa = ''.obs;
  final TextEditingController vpaTextController = TextEditingController();
  final RxString selectedCardNetwork = 'visa'.obs; // 'visa', 'mastercard', 'rupay', 'maestro', 'amex'
  final RxString selectedCardType = 'debit'.obs; // 'debit', 'credit', 'corporate'
  final RxString selectedBank = 'hdfc'.obs; // 'hdfc', 'sbi', 'icici', 'axis', 'kotak', etc.
  final RxString selectedWallet = 'paytm'.obs; // 'paytm', 'amazonpay', 'phonepe', 'mobikwik', etc.

  WalkieOrderSummaryController([WalkiePaymentOrderModel? initialOrder]) {
    final passedOrder = initialOrder ??
        (Get.arguments is WalkiePaymentOrderModel
            ? Get.arguments as WalkiePaymentOrderModel
            : WalkiePaymentOrderModel());
    order = Rx<WalkiePaymentOrderModel>(passedOrder);
  }

  @override
  void onInit() {
    super.onInit();
    _initRazorpay();
    final bool hasInitialCoupon = (order.value.appliedCouponCode != null &&
        order.value.appliedCouponCode!.trim().isNotEmpty &&
        order.value.couponDiscount > 0);

    userExplicitlyAppliedCoupon.value = hasInitialCoupon;

    if (hasInitialCoupon) {
      dynamicCouponCode.value = order.value.appliedCouponCode!.trim();
      dynamicDiscount.value = order.value.couponDiscount.toDouble();
    } else {
      dynamicCouponCode.value = null;
      dynamicDiscount.value = 0.0;
    }
    fetchOrderSummary();
    fetchCoupons();
    if (Platform.isIOS) {
      loadAppleStorePrice();
    }
  }

  Future<void> loadAppleStorePrice() async {
    if (!Platform.isIOS) return;
    try {
      final String planTypeStr = (summaryData.value?.plan?.planType ??
              order.value.plan?.planType ??
              (order.value.isTeam ? 'team' : 'individual'))
          .toString();
      final String intervalStr = (summaryData.value?.plan?.billingInterval ??
              order.value.durationName)
          .toString();
      final productId = AppleIapService.instance.resolveWalkieProductId(
        planType: planTypeStr,
        billingInterval: intervalStr,
      );
      final prod = await AppleIapService.instance.fetchProduct(productId);
      if (prod != null && prod.price.trim().isNotEmpty) {
        appleStorePrice.value = prod.price;
        appleStoreRawPrice.value = prod.rawPrice;
        if (prod.currencyCode.isNotEmpty) {
          appleStoreCurrency.value = prod.currencyCode;
        }
      }
    } catch (_) {
      // Keep backend pricing fallback if StoreKit product metadata is unavailable
    }
  }

  String get displayAppleTotal {
    if (Platform.isIOS && appleStorePrice.value != null) {
      final String planTypeStr = (summaryData.value?.plan?.planType ??
              order.value.plan?.planType ??
              (order.value.isTeam ? 'team' : 'individual'))
          .toString();
      final bool isTeamPlan =
          planTypeStr.toLowerCase().contains('team') ||
              planTypeStr.toLowerCase().contains('group') ||
              order.value.isTeam;
      if (isTeamPlan && purchasedSeats > 1) {
        if (appleStoreRawPrice.value != null) {
          final total = appleStoreRawPrice.value! * purchasedSeats;
          final sym = CurrencyFormat.symbol(appleStoreCurrency.value ?? 'INR');
          return '$sym${total.toStringAsFixed(0)} (${appleStorePrice.value} × $purchasedSeats)';
        }
        return '${appleStorePrice.value} × $purchasedSeats';
      }
      return appleStorePrice.value!;
    }
    return money(totalPayable);
  }

  String get planName => summaryData.value?.plan?.name ?? order.value.planTitle;

  String get durationName {
    final interval = summaryData.value?.plan?.billingInterval;
    if (interval != null && interval.isNotEmpty) {
      return interval.capitalizeFirst ?? interval;
    }
    return order.value.durationName;
  }

  int get purchasedSeats =>
      summaryData.value?.purchasedSeats ??
      (order.value.isTeam ? order.value.memberCount : 1);

  num get pricePerMember =>
      summaryData.value?.pricing?.pricePerMember ??
      summaryData.value?.plan?.pricePerMember ??
      order.value.ratePerMember;

  num get planAmount =>
      summaryData.value?.pricing?.subtotal ?? order.value.planAmount;

  num get discountAmount {
    if (!userExplicitlyAppliedCoupon.value) return 0;
    if (summaryData.value != null) {
      if (summaryData.value?.couponApplied == true) {
        return summaryData.value?.pricing?.discountAmount ?? 0;
      }
      return 0;
    }
    if (appliedCouponData.value != null) {
      return appliedCouponData.value?.pricing?.discountAmount ?? 0;
    }
    if (dynamicCouponCode.value != null &&
        dynamicCouponCode.value!.isNotEmpty &&
        dynamicDiscount.value > 0) {
      return dynamicDiscount.value;
    }
    if (order.value.appliedCouponCode != null &&
        order.value.appliedCouponCode!.isNotEmpty &&
        order.value.couponDiscount > 0) {
      return order.value.couponDiscount;
    }
    return 0;
  }

  num get amountAfterDiscount =>
      summaryData.value?.pricing?.amountAfterDiscount ??
      (planAmount - (isCouponApplied ? discountAmount : 0) > 0
          ? planAmount - (isCouponApplied ? discountAmount : 0)
          : 0);

  num get gstPercent => summaryData.value?.pricing?.gstPercent ?? 0;

  num get gstAmount => summaryData.value?.pricing?.gstAmount ?? 0;

  num get totalSaving =>
      summaryData.value?.pricing?.totalSaving ?? (isCouponApplied ? discountAmount : 0);

  num get totalPayable {
    if (summaryData.value?.pricing?.finalAmount != null) {
      return summaryData.value!.pricing!.finalAmount!;
    }
    if (appliedCouponData.value?.pricing?.finalAmount != null) {
      return appliedCouponData.value!.pricing!.finalAmount!;
    }
    final num total = planAmount - (isCouponApplied ? discountAmount : 0);
    return total < 0 ? 0 : total;
  }

  bool get isCouponApplied {
    if (!userExplicitlyAppliedCoupon.value) return false;
    if (summaryData.value != null) {
      return summaryData.value?.couponApplied == true &&
          (summaryData.value?.pricing?.discountAmount ?? 0) > 0;
    }
    if (appliedCouponData.value != null) {
      return (appliedCouponData.value?.pricing?.discountAmount ?? 0) > 0;
    }
    final code = dynamicCouponCode.value ?? order.value.appliedCouponCode;
    return (code != null && code.isNotEmpty) &&
        (dynamicDiscount.value > 0 || order.value.couponDiscount > 0);
  }

  bool get hasDiscount => isCouponApplied && discountAmount > 0;

  bool get isDomestic => CurrencyFormat.isInr(currencyCode);

  bool get hasGst => gstAmount > 0;

  String get taxTitle {
    final pct = gstPercent == gstPercent.roundToDouble()
        ? gstPercent.toInt().toString()
        : gstPercent.toStringAsFixed(1);
    return isDomestic
        ? appL10n.walkiePlan_orderGstTitle(pct)
        : appL10n.walkiePlan_orderVatTitle(pct);
  }

  String? get currentPromoCode {
    if (!isCouponApplied) return null;
    return summaryData.value?.coupon?.code ??
        appliedCouponData.value?.coupon?.code ??
        dynamicCouponCode.value ??
        order.value.appliedCouponCode;
  }

  /// Order currency: create-order → summary plan → summary → chosen plan → INR
  String get currencyCode => CurrencyFormat.code(
        createOrderData.value?.razorpay?.currency ??
            summaryData.value?.plan?.currency ??
            summaryData.value?.currency ??
            order.value.plan?.currency,
      );

  bool get isInrOrder => currencyCode == 'INR';

  /// "₹1,250" / "$12.50"
  String money(num amount) =>
      '${CurrencyFormat.symbol(currencyCode)}${formatCurrency(amount)}';

  String formatCurrency(num amount) {
    final isDecimal = amount is double && amount != amount.roundToDouble();
    if (isDecimal) {
      final parts = amount.toStringAsFixed(2).split('.');
      final int intPart = int.tryParse(parts[0]) ?? 0;
      return '${_formatInt(intPart)}.${parts[1]}';
    }
    return _formatInt(amount.round());
  }

  String _formatInt(int intAmount) {
    final str = intAmount.toString();
    if (str.length <= 3) return str;
    if (!isInrOrder) {
      // 1,234,567 outside India (lakh grouping is INR only)
      return str.replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (Match m) => '${m[1]},',
      );
    }
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '$formattedRest,$lastThree';
  }

  String _parseErrorMessage(dynamic error) {
    if (error == null) return appL10n.common_somethingWentWrong;

    if (error is DioException) {
      if (error.type == DioExceptionType.connectionError ||
          error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.error is SocketException) {
        return appL10n.walkiePlan_noInternetCheckNetwork;
      }
      if (error.response?.data != null) {
        final data = error.response!.data;
        if (data is Map) {
          if (data['message'] != null &&
              data['message'].toString().trim().isNotEmpty) {
            return data['message'].toString().trim();
          }
          if (data['errors'] != null) {
            final errors = data['errors'];
            if (errors is Map) {
              final msgs = errors.values
                  .map((v) => v is List ? v.join("\n") : v.toString())
                  .join("\n");
              if (msgs.trim().isNotEmpty) return msgs.trim();
            } else if (errors is List) {
              return errors.join("\n");
            }
            return errors.toString();
          }
          if (data['error'] != null &&
              data['error'].toString().trim().isNotEmpty) {
            return data['error'].toString().trim();
          }
        } else if (data is String && data.trim().isNotEmpty) {
          return data.trim();
        }
      }
      return error.message?.isNotEmpty == true
          ? error.message!
          : appL10n.walkiePlan_unableToConnect;
    }

    if (error is SocketException) {
      return appL10n.walkiePlan_noInternetCheckNetwork;
    }

    final str = error.toString().trim();
    if (str.isEmpty) return appL10n.common_somethingWentWrong;

    final lower = str.toLowerCase();
    if (lower.contains("socket") ||
        lower.contains("internet") ||
        lower.contains("connection") ||
        lower.contains("network") ||
        lower.contains("failed host lookup") ||
        lower.contains("connection refused")) {
      return appL10n.walkiePlan_noInternetCheckNetwork;
    }

    if (str.startsWith("Exception: ")) {
      return str.substring(11).trim();
    }

    return str;
  }

  Future<void> fetchOrderSummary({String? couponCodeOverride}) async {
    try {
      isLoadingSummary.value = true;
      final int planId = order.value.plan?.id ?? (order.value.isTeam ? 4 : 1);
      final int seats = order.value.isTeam ? order.value.memberCount : 1;
      final String? couponCode = couponCodeOverride != null
          ? (couponCodeOverride.trim().isEmpty ? null : couponCodeOverride.trim())
          : (userExplicitlyAppliedCoupon.value ? currentPromoCode : null);

      final response = await WalkiePlanRepo.getOrderSummary(
        planId: planId,
        purchasedSeats: seats,
        couponCode: couponCode,
      );

      if (response.status == true && response.data != null) {
        summaryData.value = response.data;
        errorMessage.value = '';
        if (userExplicitlyAppliedCoupon.value &&
            response.data?.couponApplied == true &&
            response.data?.coupon?.code != null &&
            (response.data?.pricing?.discountAmount ?? 0) > 0) {
          dynamicCouponCode.value = response.data!.coupon!.code;
          dynamicDiscount.value =
              response.data!.pricing!.discountAmount!.toDouble();
        } else if (!userExplicitlyAppliedCoupon.value) {
          dynamicCouponCode.value = null;
          dynamicDiscount.value = 0.0;
        }
      } else {
        if (summaryData.value == null) {
          errorMessage.value = response.message ?? appL10n.walkiePlan_orderUnableToLoad;
        }
      }
    } catch (e) {
      AppLog.d("Error fetching order summary: $e");
      if (summaryData.value == null) {
        errorMessage.value = _parseErrorMessage(e);
      }
    } finally {
      isLoadingSummary.value = false;
    }
  }

  Future<void> fetchCoupons() async {
    try {
      isLoadingCoupons.value = true;
      final int planId = order.value.plan?.id ?? (order.value.isTeam ? 4 : 1);
      final int seats = order.value.isTeam ? order.value.memberCount : 1;

      final response = await WalkiePlanRepo.getEligibleCoupons(
        planId: planId,
        purchasedSeats: seats,
      );

      if (response.status == true && response.data != null) {
        eligibleCoupons.assignAll(response.data!.coupons);
      }
    } catch (e) {
      AppLog.d("Error fetching eligible coupons: $e");
    } finally {
      isLoadingCoupons.value = false;
    }
  }

  Future<bool> applyPromoCode(String code, {bool isSilent = false}) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      if (!isSilent) showTopWhiteMessage(appL10n.walkiePlan_orderEnterValidCoupon);
      return false;
    }

    try {
      isApplyingCoupon.value = true;
      applyingCouponCode.value = cleanCode;
      userExplicitlyAppliedCoupon.value = true;

      final int planId = order.value.plan?.id ?? (order.value.isTeam ? 4 : 1);
      final int seats = order.value.isTeam ? order.value.memberCount : 1;

      // 1. Query order summary API with coupon code
      final summaryRes = await WalkiePlanRepo.getOrderSummary(
        planId: planId,
        purchasedSeats: seats,
        couponCode: cleanCode,
      );

      if (summaryRes.status == true && summaryRes.data != null) {
        summaryData.value = summaryRes.data;
        dynamicCouponCode.value = summaryRes.data?.coupon?.code ?? cleanCode;
        dynamicDiscount.value =
            (summaryRes.data?.pricing?.discountAmount ?? 0).toDouble();

        if (!isSilent) {
          final saved = summaryRes.data?.pricing?.totalSaving ??
              summaryRes.data?.pricing?.discountAmount;
          if (saved != null && saved > 0) {
            showTopWhiteMessage(
                appL10n.walkiePlan_orderCouponAppliedSaved(money(saved)));
          } else {
            showTopWhiteMessage(
                summaryRes.message ?? appL10n.walkiePlan_orderCouponApplied);
          }
        }
        return true;
      }

      // 2. Fallback to applyCoupon API if needed
      final response = await WalkiePlanRepo.applyCoupon(
        planId: planId,
        purchasedSeats: seats,
        couponCode: cleanCode,
      );

      if (response.status == true && response.data != null) {
        appliedCouponData.value = response.data;
        dynamicCouponCode.value = response.data?.coupon?.code ?? cleanCode;
        dynamicDiscount.value =
            (response.data?.pricing?.discountAmount ?? 0).toDouble();

        // Refresh order summary with applied coupon
        await fetchOrderSummary(couponCodeOverride: dynamicCouponCode.value);

        if (!isSilent) {
          final saved = response.data?.pricing?.amountSaved ??
              response.data?.pricing?.discountAmount;
          if (saved != null && saved > 0) {
            showTopWhiteMessage(
                appL10n.walkiePlan_orderCouponAppliedSaved(money(saved)));
          } else {
            showTopWhiteMessage(
                response.message ?? appL10n.walkiePlan_orderCouponApplied);
          }
        }
        return true;
      } else {
        if (!isSilent) {
          showTopWhiteMessage(
              response.message ?? appL10n.walkiePlan_orderInvalidCoupon);
        }
        return false;
      }
    } catch (e) {
      if (!isSilent) {
        showTopWhiteMessage(_parseErrorMessage(e));
      }
      return false;
    } finally {
      isApplyingCoupon.value = false;
      applyingCouponCode.value = null;
    }
  }

  Future<bool> applyCoupon(WalkieCouponItem coupon) async {
    selectedCoupon.value = coupon;
    return applyPromoCode(coupon.code ?? '');
  }

  void removeCoupon() {
    userExplicitlyAppliedCoupon.value = false;
    appliedCouponData.value = null;
    selectedCoupon.value = null;
    dynamicCouponCode.value = null;
    dynamicDiscount.value = 0.0;
    fetchOrderSummary(couponCodeOverride: "");
    showTopWhiteMessage(appL10n.walkiePlan_orderCouponRemoved);
  }

  void _initRazorpay() {
    _razorpay = createPlatformRazorpayGateway();
    if (Platform.isIOS) return;
    _razorpay.init(
      onSuccess: _handlePaymentSuccess,
      onError: _handlePaymentError,
      onExternalWallet: _handleExternalWallet,
    );
  }

  Future<void> _handlePaymentSuccess(PlatformPaymentSuccess response) async {
    AppLog.d("✅ [WalkieOrderSummaryController] Payment Success callback received: ${response.paymentId}");
    isProcessingPayment.value = false;
    HapticFeedback.heavyImpact();
  }

  void _handlePaymentError(PlatformPaymentFailure response) {
    AppLog.d(
        "❌ [WalkieOrderSummaryController] Payment Error: Code ${response.code} | Message: ${response.message}");
    isProcessingPayment.value = false;
    HapticFeedback.mediumImpact();

    final String nowFormatted =
        appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

    final String activePlanTitle = planName;
    final String activeDuration = (summaryData.value?.plan?.billingInterval ??
            order.value.durationName)
        .trim();
    final double activeAmount =
        (createOrderData.value?.pricing?.finalAmount ?? totalPayable).toDouble();
    final String? activeOrderId = createOrderData.value?.razorpay?.orderId;
    final String msg = response.message ?? '';
    final String lowerMsg = msg.toLowerCase();
    final int? code = response.code;

    final bool isExplicitlyPending = (lowerMsg.contains("pending") ||
            lowerMsg.contains("awaiting") ||
            lowerMsg.contains("processing")) &&
        !lowerMsg.contains("fail") &&
        !lowerMsg.contains("decline") &&
        !lowerMsg.contains("error") &&
        !lowerMsg.contains("rejected");

    final String cleanError = _cleanErrorMessage(msg, code);

    if (isExplicitlyPending) {
      Get.off(() => WalkieTalkiePaymentPendingScreen(
            isTeam: order.value.isTeam || purchasedSeats > 1,
            planTitle: activePlanTitle,
            memberCount: purchasedSeats,
            amountPaid: activeAmount,
            transactionTime: nowFormatted,
            orderId: activeOrderId,
          ));
    } else {
      Get.off(() => WalkieTalkiePaymentFailedScreen(
            isTeam: order.value.isTeam || purchasedSeats > 1,
            planTitle: activePlanTitle,
            durationName: activeDuration,
            memberCount: purchasedSeats,
            amountPaid: activeAmount,
            transactionTime: nowFormatted,
            errorMessage: cleanError,
            orderId: activeOrderId,
          ));
    }
  }

  String _cleanErrorMessage(String? msg, int? code) {
    if (msg == null ||
        msg.trim().isEmpty ||
        msg.toLowerCase() == 'undefined' ||
        msg.toLowerCase() == 'null') {
      if (code == Razorpay.PAYMENT_CANCELLED) {
        return appL10n.walkiePlan_payCancelledByUser;
      } else if (code == Razorpay.NETWORK_ERROR) {
        return appL10n.walkiePlan_payNetworkIssue;
      }
      return appL10n.walkiePlan_payNotCompleted;
    }

    if (msg.contains('{') && msg.contains('}')) {
      try {
        final decoded = jsonDecode(msg);
        if (decoded is Map && decoded['error'] != null) {
          final err = decoded['error'];
          if (err is Map && err['description'] != null) {
            return err['description'].toString();
          }
        }
      } catch (_) {}
    }
    return msg;
  }

  void showPaymentStatusModal({
    required String title,
    required String message,
    bool isCancelled = false,
    int? errorCode,
  }) {
    Get.bottomSheet(
      Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Container(
            padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 20.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(2.r),
                      ),
                    ),
                    SizedBox(height: 18.h),
                    Container(
                      width: 58.w,
                      height: 58.w,
                      decoration: BoxDecoration(
                        color: isCancelled
                            ? const Color(0xFFFFFBEB)
                            : const Color(0xFFFEF2F2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isCancelled
                            ? Icons.info_outline_rounded
                            : Icons.error_outline_rounded,
                        size: 32.sp,
                        color: isCancelled
                            ? const Color(0xFFD97706)
                            : const Color(0xFFDC2626),
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      message,
                      style: TextStyle(
                        fontSize: 12.5.sp,
                        color: const Color(0xFF64748B),
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 22.h),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Color(0xFFCBD5E1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 13.h),
                            ),
                            onPressed: () => Get.back(),
                            child: AutoFitText(
                              appL10n.walkiePlan_orderChangeMethod,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF475569),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF5B4DF5),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                              padding: EdgeInsets.symmetric(vertical: 13.h),
                            ),
                            onPressed: () {
                              Get.back();
                              processPayment();
                            },
                            child: AutoFitText(
                              appL10n.walkiePlan_orderRetryPay,
                              style: TextStyle(
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _handleExternalWallet() {
    AppLog.d("💳 Razorpay External Wallet");
    isProcessingPayment.value = false;
  }

  Future<void> _processAppleIap() async {
    try {
      HapticFeedback.mediumImpact();
      isProcessingPayment.value = true;

      final int planId = summaryData.value?.plan?.id ??
          order.value.plan?.id ??
          (order.value.isTeam ? 4 : 1);
      final String planTypeStr = (summaryData.value?.plan?.planType ??
              order.value.plan?.planType ??
              (order.value.isTeam ? 'team' : 'individual'))
          .toString();
      final String intervalStr = (summaryData.value?.plan?.billingInterval ??
              order.value.durationName)
          .toString();

      final productId = AppleIapService.instance.resolveWalkieProductId(
        planType: planTypeStr,
        billingInterval: intervalStr,
      );

      if (appleStoreRawPrice.value == null) {
        try {
          final prod = await AppleIapService.instance.fetchProduct(productId);
          if (prod != null && prod.price.trim().isNotEmpty) {
            appleStorePrice.value = prod.price;
            appleStoreRawPrice.value = prod.rawPrice;
            if (prod.currencyCode.isNotEmpty) {
              appleStoreCurrency.value = prod.currencyCode;
            }
          }
        } catch (_) {}
      }

      final bool isTeamPlan =
          planTypeStr.toLowerCase().contains('team') ||
              planTypeStr.toLowerCase().contains('group') ||
              order.value.isTeam;
      final res = await AppleIapService.instance.purchaseAndVerify(
        productId: productId,
        module: 'walkie',
        consumable: isTeamPlan,
        quantity: isTeamPlan ? purchasedSeats : 1,
        verifyPayload: {
          'planId': planId,
          'purchasedSeats': purchasedSeats,
        },
      );

      isProcessingPayment.value = false;
      HapticFeedback.heavyImpact();
      final data = res['data'] is Map ? res['data'] as Map : null;
      final txId = data?['transactionId']?.toString() ?? '';
      final double receiptAmount = (data?['amountPaid'] as num?)?.toDouble() ??
          (appleStoreRawPrice.value != null
              ? (appleStoreRawPrice.value! * (isTeamPlan ? purchasedSeats : 1))
              : totalPayable.toDouble());
      final String receiptCurrency = data?['currency']?.toString() ??
          appleStoreCurrency.value ??
          currencyCode;

      Get.off(() => WalkieTalkiePurchaseSuccessScreen(
            isTeam: isTeamPlan || purchasedSeats > 1,
            planTitle: planName,
            memberCount: purchasedSeats,
            validTill: intervalStr,
            amountPaid: receiptAmount,
            currency: receiptCurrency,
            paymentMethod: 'Apple In-App Purchase',
            transactionTime:
                appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
            paymentId: txId,
            orderId: txId,
          ));
    } catch (e) {
      isProcessingPayment.value = false;
      final msg = e.toString().replaceFirst('Exception: ', '').trim();
      final isCancelled = msg.toLowerCase().contains('cancel');
      final String planTypeStr = (summaryData.value?.plan?.planType ??
              order.value.plan?.planType ??
              (order.value.isTeam ? 'team' : 'individual'))
          .toString();
      final bool isTeamPlan =
          planTypeStr.toLowerCase().contains('team') ||
              planTypeStr.toLowerCase().contains('group') ||
              order.value.isTeam;
      final double receiptAmount = appleStoreRawPrice.value != null
          ? (appleStoreRawPrice.value! * (isTeamPlan ? purchasedSeats : 1))
          : totalPayable.toDouble();
      final String duration = (summaryData.value?.plan?.billingInterval ??
              order.value.durationName)
          .toString();

      Get.off(() => WalkieTalkiePaymentFailedScreen(
            isTeam: isTeamPlan || purchasedSeats > 1,
            planTitle: planName,
            durationName: duration,
            memberCount: purchasedSeats,
            amountPaid: receiptAmount,
            currency: appleStoreCurrency.value ?? currencyCode,
            transactionTime:
                appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
            errorMessage: isCancelled
                ? appL10n.walkiePlan_payCancelledByUser
                : (msg.isNotEmpty ? msg : appL10n.walkiePlan_payNotCompleted),
            orderId: '',
            source: 'walkie',
          ));
    }
  }

  Future<void> restoreApplePurchases() async {
    if (!Platform.isIOS || isProcessingPayment.value) return;
    try {
      isProcessingPayment.value = true;
      final restored = await AppleIapService.instance.restorePurchases();
      isProcessingPayment.value = false;
      if (restored.isEmpty) {
        showTopWhiteMessage('No previous App Store purchases found.');
      } else {
        showTopWhiteMessage('Purchases restored successfully.');
      }
    } catch (e) {
      isProcessingPayment.value = false;
      showTopWhiteMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> processPayment() async {
    if (isProcessingPayment.value) return;

    if (Platform.isIOS) {
      await _processAppleIap();
      return;
    }

    try {
      HapticFeedback.mediumImpact();
      isProcessingPayment.value = true;

      // 1. Prepare parameters for create-order API
      final int planId = summaryData.value?.plan?.id ??
          order.value.plan?.id ??
          (order.value.isTeam ? 4 : 1);
      final int seats = purchasedSeats;
      final String couponCode =
          isCouponApplied ? (currentPromoCode ?? "") : "";

      AppLog.d(
          "🚀 [CreateOrder API] Request: planId=$planId, purchasedSeats=$seats, couponCode='$couponCode'");

      // 2. Hit WalkiePlanRepo.createOrder API
      final createOrderRes = await WalkiePlanRepo.createOrder(
        planId: planId,
        purchasedSeats: seats,
        couponCode: couponCode,
      );

      if (createOrderRes.status != true || createOrderRes.data == null) {
        isProcessingPayment.value = false;
        final errorMsg = createOrderRes.message ??
            appL10n.walkiePlan_orderCreateFailed;
        showTopWhiteMessage(errorMsg);
        return;
      }

      createOrderData.value = createOrderRes.data;

      final rzp = createOrderRes.data?.razorpay;
      final payment = createOrderRes.data?.payment;
      // Backend prefill (name, unmasked email, E.164 contact); storage fills gaps
      final customer = createOrderRes.data?.customer;

      final String? rawPhone =
          Global.storageServices.get(PrefConst.userPhone)?.toString();
      final String? userEmail = customer?.email ??
          Global.storageServices.get(PrefConst.userEmail)?.toString();
      final String? userName = customer?.name ??
          Global.storageServices.get(PrefConst.userName)?.toString();

      // INR orders use the Indian checkout (UPI first, 10-digit phone).
      // Other currencies (USD → PayPal) use Razorpay's default checkout.
      final bool isInr = CurrencyFormat.isInr(rzp?.currency ?? currencyCode);
      final String method = isInr ? selectedPaymentMethod.value : '';

      // 1. customer.contact from create-order: full E.164 (+14155552671),
      //    needed for international cards (3DS2).
      // 2. No usable contact (older user, no stored country code): the stored
      //    phone is local only. INR → 10 digits (Razorpay reads it as +91).
      //    Other currencies → left empty so checkout asks with its country
      //    picker, instead of sending a wrong number.
      String? cleanPhone = customer?.e164Contact;
      if (cleanPhone == null &&
          isInr &&
          rawPhone != null &&
          rawPhone.isNotEmpty) {
        final digits = rawPhone.replaceAll(RegExp(r'\D'), '');
        if (digits.length >= 10) {
          cleanPhone = digits.substring(digits.length - 10);
        } else if (digits.isNotEmpty) {
          cleanPhone = digits;
        }
      }

      // razorpay.amount is always in minor units (paise / cents). Fallback is
      // the backend final amount in major units × 100.
      final num fallbackMajor =
          createOrderData.value?.pricing?.finalAmount ?? totalPayable;
      final int amountInPaise = rzp?.amount != null && (rzp!.amount! > 0)
          ? rzp.amount!.round()
          : (fallbackMajor * 100).round();
      if (amountInPaise <= 0) {
        isProcessingPayment.value = false;
        showTopWhiteMessage(
            appL10n.walkiePlan_orderCouldNotStart);
        return;
      }

      // Determine active Razorpay Key (Order response -> /api/initialize -> ConstRes fallback)
      final initPayment = Get.isRegistered<HomeController>()
          ? Get.find<HomeController>().initializeModel.value?.data?.payment
          : null;

      // Determine active Razorpay Key:
      // Priority 1: Key paired directly with the created order_id from backend
      // Priority 2: Key from GET /api/initialize
      // Priority 3: Local ConstRes fallback
      String razorpayKey = ConstRes.activePaymentKey;
      if (rzp?.keyId != null && rzp!.keyId!.isNotEmpty) {
        razorpayKey = rzp.keyId!;
      } else if (initPayment?.razorpay?.keyId != null &&
          initPayment!.razorpay!.keyId!.isNotEmpty) {
        razorpayKey = initPayment.razorpay!.keyId!;
      }

      AppLog.d("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");
      AppLog.d("🔍 [Payment Debug] createOrder.razorpay.keyId : '${rzp?.keyId}'");
      AppLog.d("🔍 [Payment Debug] createOrder.razorpay.orderId: '${rzp?.orderId}'");
      AppLog.d("🔍 [Payment Debug] initialize.razorpay.keyId  : '${initPayment?.razorpay?.keyId}'");
      AppLog.d("🔍 [Payment Debug] initialize.razorpay.mode   : '${initPayment?.razorpay?.mode}'");
      AppLog.d("🔍 [Payment Debug] ConstRes.activePaymentKey  : '${ConstRes.activePaymentKey}'");
      AppLog.d("👉 [Payment Debug] FINAL KEY PASSED TO SDK    : '$razorpayKey'");
      AppLog.d("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━");

      final Map<String, dynamic> razorpayOptions = {
        'key': razorpayKey,
        'amount': amountInPaise,
        'name': 'FG MANPOWER LLP',
        'description': appL10n.walkiePlan_razorpaySubscriptionDesc,
        'currency': CurrencyFormat.code(rzp?.currency ?? currencyCode),
        if (rzp?.orderId != null && rzp!.orderId!.isNotEmpty)
          'order_id': rzp.orderId!,
        'theme': {
          'color': '#5B4DF5',
        },
        // Custom blocks / method prefill only for INR. For other currencies
        // they would push UPI / netbanking (INR only) and hide PayPal.
        if (isInr) 'config': _buildRazorpayConfig(),
        if (!isInr)
          'method': {
            'netbanking': false,
            'card': true,
            'upi': false,
            'wallet': (rzp?.currency ?? currencyCode).toUpperCase() == 'USD',
            'emi': false,
            'paylater': false,
          },
        'prefill': {
          if (cleanPhone != null && cleanPhone.isNotEmpty) 'contact': cleanPhone,
          if (userEmail != null && userEmail.isNotEmpty) 'email': userEmail,
          if (userName != null && userName.isNotEmpty) 'name': userName,
          if (method == 'upi') ...{
            'method': 'upi',
            if (customUpiVpa.value.trim().isNotEmpty)
              'vpa': customUpiVpa.value.trim(),
          },
          if (method == 'card') 'method': 'card',
          if (method == 'netbanking') ...{
            'method': 'netbanking',
            if (selectedBank.value.isNotEmpty)
              'bank': _getRazorpayBankCode(selectedBank.value),
          },
          if (method == 'wallet') ...{
            'method': 'wallet',
            if (selectedWallet.value.isNotEmpty)
              'wallet': _getRazorpayWalletCode(selectedWallet.value),
          },
        },
        'retry': {
          'enabled': true,
          'max_count': 3,
        },
        'send_sms_hash': true,
        'notes': {
          'planTitle': planName,
          'plan_id': planId.toString(),
          'duration': durationName,
          'memberCount': seats.toString(),
          'selectedPaymentMode': isInr ? method : 'international',
          if (payment?.orderId != null) 'backendOrderId': payment!.orderId!,
          if (method == 'upi') ...{
            'upiApp': selectedUpiApp.value,
            if (customUpiVpa.value.trim().isNotEmpty)
              'upiVpa': customUpiVpa.value.trim(),
          },
          if (method == 'netbanking') 'bank': selectedBank.value,
          if (method == 'wallet') 'wallet': selectedWallet.value,
          if (couponCode.isNotEmpty) 'couponCode': couponCode,
        },
      };

      final razorpayController = Get.isRegistered<RazorpayPaymentController>()
          ? Get.find<RazorpayPaymentController>()
          : Get.put(RazorpayPaymentController());

      // Prepare user friendly payment method string
      String methodDesc = appL10n.walkiePlan_payMethodRazorpay;
      if (!isInr) {
        methodDesc = appL10n.walkiePlan_payMethodInternational;
      } else if (method == 'upi') {
        if (selectedUpiApp.value == 'gpay') {
          methodDesc = appL10n.walkiePlan_payMethodUpiApp("Google Pay");
        } else if (selectedUpiApp.value == 'phonepe') {
          methodDesc = appL10n.walkiePlan_payMethodUpiApp("PhonePe");
        } else if (selectedUpiApp.value == 'paytm') {
          methodDesc = appL10n.walkiePlan_payMethodUpiApp("Paytm");
        } else if (selectedUpiApp.value == 'bhim') {
          methodDesc = appL10n.walkiePlan_payMethodBhimUpi;
        } else if (selectedUpiApp.value == 'cred') {
          methodDesc = appL10n.walkiePlan_payMethodUpiApp("Cred");
        } else if (selectedUpiApp.value == 'amazonpay') {
          methodDesc = appL10n.walkiePlan_payMethodUpiApp("Amazon Pay");
        } else {
          methodDesc = appL10n.walkiePlan_payMethodUpi;
        }
      } else if (selectedPaymentMethod.value == 'card') {
        final network = selectedCardNetwork.value.toUpperCase();
        methodDesc = selectedCardType.value == 'credit'
            ? appL10n.walkiePlan_payMethodCreditCard(network)
            : appL10n.walkiePlan_payMethodDebitCard(network);
      } else if (selectedPaymentMethod.value == 'netbanking') {
        methodDesc = appL10n.walkiePlan_payMethodNetBanking(
            selectedBank.value.toUpperCase());
      } else if (selectedPaymentMethod.value == 'wallet') {
        methodDesc = appL10n.walkiePlan_payMethodWallet(
            selectedWallet.value.capitalizeFirst ?? selectedWallet.value);
      }

      await razorpayController.openCheckoutMap(
        optionsMap: razorpayOptions,
        paymentId: payment?.id,
        isTeamPlan: order.value.isTeam || purchasedSeats > 1,
        planName: planName,
        seats: purchasedSeats,
        validity: order.value.validTill,
        amount: (createOrderData.value?.pricing?.finalAmount ?? totalPayable).toDouble(),
        method: methodDesc,
        onSuccess: _handlePaymentSuccess,
        onError: _handlePaymentError,
        onWallet: _handleExternalWallet,
      );
    } catch (e) {
      isProcessingPayment.value = false;
      AppLog.d("❌ [Razorpay] Exception opening checkout: $e");
      showTopWhiteMessage(_parseErrorMessage(e));
    }
  }

  String _getRazorpayBankCode(String bankId) {
    const bankCodeMap = {
      'hdfc': 'HDFC',
      'sbi': 'SBIN',
      'icici': 'ICIC',
      'axis': 'UTIB',
      'kotak': 'KKBK',
      'pnb': 'PUNB_R',
      'bob': 'BARB_R',
      'canara': 'CNRB',
      'indusind': 'INDB',
      'yes': 'YESB',
      'idfc': 'IDFB',
    };
    return bankCodeMap[bankId.toLowerCase()] ?? bankId.toUpperCase();
  }

  String _getRazorpayWalletCode(String walletId) {
    const walletMap = {
      'paytm': 'paytm',
      'amazonpay': 'amazonpay',
      'phonepe': 'phonepe',
      'mobikwik': 'mobikwik',
      'freecharge': 'freecharge',
      'airtel': 'airtelmoney',
    };
    return walletMap[walletId.toLowerCase()] ?? walletId.toLowerCase();
  }

  Map<String, dynamic> _buildRazorpayConfig() {
    final method = selectedPaymentMethod.value;
    if (method == 'upi') {
      return {
        'display': {
          'blocks': {
            'preferred': {
              'name': appL10n.walkiePlan_payViaUpiQr,
              'instruments': [
                {'method': 'upi'},
              ],
            },
            'other': {
              'name': appL10n.walkiePlan_otherPaymentMethods,
              'instruments': [
                {'method': 'card'},
                {'method': 'netbanking'},
                {'method': 'wallet'},
              ],
            },
          },
          'sequence': ['block.preferred', 'block.other'],
          'preferences': {
            'show_default_blocks': true,
          },
        },
      };
    } else if (method == 'card') {
      return {
        'display': {
          'blocks': {
            'preferred': {
              'name': appL10n.walkiePlan_payViaDebitCreditCard,
              'instruments': [
                {'method': 'card'},
              ],
            },
            'other': {
              'name': appL10n.walkiePlan_otherPaymentMethods,
              'instruments': [
                {'method': 'upi'},
                {'method': 'netbanking'},
                {'method': 'wallet'},
              ],
            },
          },
          'sequence': ['block.preferred', 'block.other'],
          'preferences': {
            'show_default_blocks': true,
          },
        },
      };
    } else if (method == 'netbanking') {
      final bankCode = _getRazorpayBankCode(selectedBank.value);
      return {
        'display': {
          'blocks': {
            'preferred': {
              'name': appL10n.walkiePlan_payViaNetBankingBank(
                  selectedBank.value.toUpperCase()),
              'instruments': [
                {
                  'method': 'netbanking',
                  'banks': [bankCode],
                },
              ],
            },
            'other': {
              'name': appL10n.walkiePlan_otherPaymentMethods,
              'instruments': [
                {'method': 'upi'},
                {'method': 'card'},
                {'method': 'wallet'},
              ],
            },
          },
          'sequence': ['block.preferred', 'block.other'],
          'preferences': {
            'show_default_blocks': true,
          },
        },
      };
    } else if (method == 'wallet') {
      final walletCode = _getRazorpayWalletCode(selectedWallet.value);
      return {
        'display': {
          'blocks': {
            'preferred': {
              'name': appL10n.walkiePlan_payViaDigitalWallet,
              'instruments': [
                {
                  'method': 'wallet',
                  'wallets': [walletCode],
                },
              ],
            },
            'other': {
              'name': appL10n.walkiePlan_otherPaymentMethods,
              'instruments': [
                {'method': 'upi'},
                {'method': 'card'},
                {'method': 'netbanking'},
              ],
            },
          },
          'sequence': ['block.preferred', 'block.other'],
          'preferences': {
            'show_default_blocks': true,
          },
        },
      };
    }
    return {};
  }

  @override
  void onClose() {
    _razorpay.clear();
    super.onClose();
  }

  void showTopWhiteMessage(String message) {
    if (Get.isSnackbarOpen) {
      Get.closeCurrentSnackbar();
    }
    Get.rawSnackbar(
      snackPosition: SnackPosition.TOP,
      backgroundColor: Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      borderRadius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      boxShadows: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.09),
          blurRadius: 18,
          offset: const Offset(0, 4),
        ),
      ],
      messageText: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              color: Color(0xFFF1F3FE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF5B4DF5),
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      duration: const Duration(seconds: 2),
      animationDuration: const Duration(milliseconds: 250),
    );
  }
}

// Backwards compatibility alias
typedef WalkieTalkiePaymentController = WalkieOrderSummaryController;
