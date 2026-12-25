import 'dart:io';
import 'package:dio/dio.dart';
import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Data/Repositories/walkie_plan_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Model/walkie_plan_model.dart';
import 'package:fgtracker/app/Model/walkie_coupon_model.dart';
import 'package:fgtracker/app/Model/walkie_payment_order_model.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_order_summary_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/l10n/l10n.dart';
class WalkieTalkiePlanController extends GetxController {
  // 0 = Individual, 1 = Team Plan
  final RxInt selectedTab = 0.obs;

  // Loading states
  final RxBool isLoadingIndividual = false.obs;
  final RxBool isLoadingGroup = false.obs;
  final RxBool isLoadingCoupons = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxString errorMessage = ''.obs;

  // Plans lists from API
  final RxList<WalkiePlanItem> individualPlans = <WalkiePlanItem>[].obs;
  final RxList<WalkiePlanItem> groupPlans = <WalkiePlanItem>[].obs;

  // Coupons from API
  final RxList<WalkieCouponItem> eligibleCoupons = <WalkieCouponItem>[].obs;
  final Rxn<WalkieCouponItem> selectedCoupon = Rxn<WalkieCouponItem>();
  final Rxn<WalkieAppliedCouponData> appliedCouponData =
      Rxn<WalkieAppliedCouponData>();
  final RxBool isApplyingCoupon = false.obs;
  final RxnString applyingCouponCode = RxnString();

  // Selected plan indices
  final RxInt selectedIndividualPlan = 0.obs;
  final RxInt selectedTeamDuration = 0.obs; // Index in groupPlans or fallback

  // Team Plan State
  final RxInt teamMemberCount = 1.obs;
  final RxnString appliedPromoCode = RxnString();
  final RxDouble promoDiscountPercent = 0.0.obs;
  final RxDouble fixedDiscountAmount = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    fetchBothPlans();
  }

  // Quick Getters
  bool get isTeam => selectedTab.value == 1;

  bool get isLoading =>
      isTeam ? isLoadingGroup.value : isLoadingIndividual.value;

  List<WalkiePlanItem> get currentPlans =>
      isTeam ? groupPlans : individualPlans;

  bool get hasPlans => currentPlans.isNotEmpty;

  WalkiePlanItem? get activeIndividualPlan {
    if (individualPlans.isEmpty) return null;
    final idx =
        selectedIndividualPlan.value.clamp(0, individualPlans.length - 1);
    return individualPlans[idx];
  }

  WalkiePlanItem? get activeGroupPlan {
    if (groupPlans.isEmpty) return null;
    final idx = selectedTeamDuration.value.clamp(0, groupPlans.length - 1);
    return groupPlans[idx];
  }

  WalkiePlanItem? get activePlan =>
      isTeam ? activeGroupPlan : activeIndividualPlan;

  // English stable value (order model, Razorpay notes); shown through
  // walkieDurationText()
  String get durationName {
    final plan = activePlan;
    if (plan != null) {
      return plan.durationLabel;
    }
    final idx =
        isTeam ? selectedTeamDuration.value : selectedIndividualPlan.value;
    switch (idx) {
      case 0:
        return "Monthly";
      case 1:
        return "Quarterly";
      case 2:
        return "Yearly";
      default:
        return "Monthly";
    }
  }

  num get ratePerMember {
    final plan = activePlan;
    if (plan != null) {
      return plan.safePrice;
    }
    final idx =
        isTeam ? selectedTeamDuration.value : selectedIndividualPlan.value;
    switch (idx) {
      case 0:
        return 500;
      case 1:
        return 2400;
      case 2:
        return 4020;
      default:
        return 500;
    }
  }

  num get originalTotal => teamMemberCount.value * ratePerMember;

  num get currentSubtotal {
    if (appliedCouponData.value?.pricing?.subtotal != null) {
      return appliedCouponData.value!.pricing!.subtotal!;
    }
    return isTeam ? originalTotal : (activeIndividualPlan?.safePrice ?? 0);
  }

  // double get teamSavingsRate => 0.20; // commented out
  double get teamSavingsRate => 0.0;

  num get couponDiscountAmount {
    if (appliedCouponData.value?.pricing?.discountAmount != null) {
      return appliedCouponData.value!.pricing!.discountAmount!;
    }
    if (selectedCoupon.value != null) {
      final coupon = selectedCoupon.value!;
      if (coupon.isFixed) {
        return (coupon.discountValue ?? 0).clamp(0, currentSubtotal);
      } else if (coupon.isPercentage) {
        final pct = (coupon.discountValue ?? 0) / 100.0;
        num discount = (currentSubtotal * pct);
        if (coupon.maxDiscountAmount != null &&
            discount > coupon.maxDiscountAmount!) {
          discount = coupon.maxDiscountAmount!;
        }
        return discount.clamp(0, currentSubtotal);
      } else if (coupon.estimatedDiscount != null &&
          coupon.estimatedDiscount! > 0) {
        return coupon.estimatedDiscount!.clamp(0, currentSubtotal);
      }
    }
    if (promoDiscountPercent.value > 0) {
      return (currentSubtotal * promoDiscountPercent.value)
          .clamp(0, currentSubtotal);
    }
    if (fixedDiscountAmount.value > 0) {
      return fixedDiscountAmount.value.clamp(0, currentSubtotal);
    }
    return 0;
  }

  num get discountedTotal {
    if (appliedCouponData.value?.pricing?.finalAmount != null) {
      return appliedCouponData.value!.pricing!.finalAmount!;
    }
    final num base =
        isTeam ? (originalTotal * (1 - teamSavingsRate)) : currentSubtotal;
    final num total = base - couponDiscountAmount;
    return total < 0 ? 0 : total;
  }

  String get buttonText {
    if (isLoading) {
      return appL10n.walkiePlan_ctrlLoadingPlans;
    }
    if (!hasPlans) {
      return appL10n.walkiePlan_detailsNoPlansTitle;
    }
    if (isTeam) {
      return appL10n.walkiePlan_ctrlContinueToPayment;
    }
    final plan = activeIndividualPlan;
    if (plan != null) {
      return appL10n.walkiePlan_ctrlContinueWith(plan.displayTitleText);
    }
    switch (selectedIndividualPlan.value) {
      case 0:
        return appL10n.walkiePlan_ctrlContinueWith(appL10n.walkiePlan_monthlyPlan);
      case 1:
        return appL10n.walkiePlan_ctrlContinueWith(appL10n.walkiePlan_quarterlyPlan);
      case 2:
        return appL10n.walkiePlan_ctrlContinueWith(appL10n.walkiePlan_yearlyPlan);
      default:
        return appL10n.walkiePlan_ctrlContinueWith(appL10n.walkiePlan_monthlyPlan);
    }
  }

  String get planTitle {
    if (isTeam) {
      return activeGroupPlan?.displayTitle ?? "Team Plan ($durationName)";
    }
    return activeIndividualPlan?.displayTitle ?? "Individual Plan";
  }

  int get effectiveMemberCount => isTeam ? teamMemberCount.value : 1;

  // Actions
  void setTab(int tab) {
    selectedTab.value = tab;
    if (tab == 0) {
      fetchIndividualPlans();
    } else if (tab == 1) {
      fetchGroupPlans();
    }
  }

  void setIndividualPlan(int index) {
    selectedIndividualPlan.value = index;
  }

  void setTeamDuration(int index) {
    selectedTeamDuration.value = index;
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
          color: Colors.black.withOpacity(0.09),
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

  void incrementMembers() {
    final max = activeGroupPlan?.safeMaxMembers ?? 99;
    if (teamMemberCount.value < max) {
      teamMemberCount.value++;
      _reapplyCouponIfActive();
    } else {
      showTopWhiteMessage(appL10n.walkiePlan_detailsMaxMembersReached(max));
    }
  }

  void decrementMembers() {
    final min = activeGroupPlan?.safeMinMembers ?? 1;
    if (teamMemberCount.value > min) {
      teamMemberCount.value--;
      _reapplyCouponIfActive();
    } else {
      showTopWhiteMessage(appL10n.walkiePlan_detailsMinTeamSize(min));
    }
  }

  void setMemberCount(int count) {
    final min = activeGroupPlan?.safeMinMembers ?? 1;
    final max = activeGroupPlan?.safeMaxMembers ?? 99;
    if (count >= min && count <= max) {
      teamMemberCount.value = count;
      _reapplyCouponIfActive();
    }
  }

  void _reapplyCouponIfActive() {
    if (appliedPromoCode.value != null && appliedPromoCode.value!.isNotEmpty) {
      applyCouponApi(appliedPromoCode.value!, isSilent: true);
    }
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

  Future<void> _applyIosStoreKitPrices(
      List<WalkiePlanItem> plans, String planType) async {
    if (!Platform.isIOS || plans.isEmpty) return;
    final idByPlan = <WalkiePlanItem, String>{};
    for (final p in plans) {
      idByPlan[p] = AppleIapService.instance.resolveWalkieProductId(
        planType: planType,
        billingInterval: p.billingInterval ?? 'monthly',
      );
    }
    final storeProducts =
        await AppleIapService.instance.fetchProducts(idByPlan.values.toSet());
    if (storeProducts.isEmpty) return;
    for (final p in plans) {
      final prod = storeProducts[idByPlan[p]];
      if (prod != null) {
        p.pricePerMember = prod.rawPrice;
        if (prod.currencyCode.isNotEmpty) {
          p.currency = prod.currencyCode;
        }
      }
    }
  }

  Future<void> fetchBothPlans() async {
    errorMessage.value = '';
    await Future.wait([
      fetchIndividualPlans(),
      fetchGroupPlans(),
    ]);
  }

  Future<void> fetchIndividualPlans() async {
    try {
      isLoadingIndividual.value = true;
      final res = await WalkiePlanRepo.getPlans(planType: "individual");
      if (res.status == true && res.data?.plans != null) {
        final plans = res.data!.plans!;
        await _applyIosStoreKitPrices(plans, "individual");
        individualPlans.assignAll(plans);
        if (selectedIndividualPlan.value >= individualPlans.length) {
          selectedIndividualPlan.value = 0;
        }
        if (errorMessage.value.isNotEmpty && individualPlans.isNotEmpty) {
          errorMessage.value = '';
        }
      } else {
        if (individualPlans.isEmpty) {
          errorMessage.value = res.message ?? appL10n.walkiePlan_ctrlUnableToLoadPlans;
        }
      }
    } catch (e) {
      AppLog.d("Error fetching individual plans: $e");
      if (individualPlans.isEmpty && (selectedTab.value == 0 || groupPlans.isEmpty)) {
        errorMessage.value = _parseErrorMessage(e);
      }
    } finally {
      isLoadingIndividual.value = false;
    }
  }

  Future<void> fetchGroupPlans() async {
    try {
      isLoadingGroup.value = true;
      final res = await WalkiePlanRepo.getPlans(planType: "group");
      if (res.status == true && res.data?.plans != null) {
        final plans = res.data!.plans!;
        await _applyIosStoreKitPrices(plans, "team");
        groupPlans.assignAll(plans);
        if (selectedTeamDuration.value >= groupPlans.length) {
          selectedTeamDuration.value = 0;
        }
        if (groupPlans.isNotEmpty) {
          final first = groupPlans.first;
          final min = first.safeMinMembers;
          final max = first.safeMaxMembers;
          if (teamMemberCount.value < min) {
            teamMemberCount.value = min;
          } else if (teamMemberCount.value > max) {
            teamMemberCount.value = max;
          }
        }
        if (errorMessage.value.isNotEmpty && groupPlans.isNotEmpty) {
          errorMessage.value = '';
        }
      } else {
        if (groupPlans.isEmpty && selectedTab.value == 1) {
          errorMessage.value = res.message ?? appL10n.walkiePlan_ctrlUnableToLoadPlans;
        }
      }
    } catch (e) {
      AppLog.d("Error fetching group plans: $e");
      if (groupPlans.isEmpty && (selectedTab.value == 1 || individualPlans.isEmpty)) {
        errorMessage.value = _parseErrorMessage(e);
      }
    } finally {
      isLoadingGroup.value = false;
    }
  }

  Future<void> fetchEligibleCoupons() async {
    if (isLoadingCoupons.value) return;
    try {
      isLoadingCoupons.value = true;
      final plan = activePlan;
      final planId = plan?.id ?? (isTeam ? 4 : 1);
      final seats = isTeam ? teamMemberCount.value : 1;

      final res = await WalkiePlanRepo.getEligibleCoupons(
        planId: planId,
        purchasedSeats: seats,
      );
      if (res.status == true && res.data != null) {
        eligibleCoupons.assignAll(res.data!.coupons);
      }
    } catch (e) {
      AppLog.d("Error fetching eligible coupons: $e");
    } finally {
      isLoadingCoupons.value = false;
    }
  }

  Future<bool> applyCouponApi(String code, {bool isSilent = false}) async {
    final cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      if (!isSilent) showTopWhiteMessage(appL10n.walkiePlan_detailsEnterValidCoupon);
      return false;
    }

    final plan = activePlan;
    final planId = plan?.id ?? (isTeam ? 4 : 1);
    final seats = isTeam ? teamMemberCount.value : 1;

    try {
      isApplyingCoupon.value = true;
      applyingCouponCode.value = cleanCode;
      final res = await WalkiePlanRepo.applyCoupon(
        planId: planId,
        purchasedSeats: seats,
        couponCode: cleanCode,
      );

      if (res.status == true && res.data != null) {
        appliedCouponData.value = res.data;
        appliedPromoCode.value = res.data?.coupon?.code ?? cleanCode;
        promoDiscountPercent.value = 0.0;
        fixedDiscountAmount.value = 0.0;

        final match = eligibleCoupons.firstWhereOrNull(
          (c) => (c.code ?? '').trim().toUpperCase() == cleanCode,
        );
        if (match != null) {
          selectedCoupon.value = match;
        }

        if (!isSilent) {
          final saved = res.data?.pricing?.amountSaved ??
              res.data?.pricing?.discountAmount;
          if (saved != null && saved > 0) {
            showTopWhiteMessage(
                appL10n.walkiePlan_ctrlCouponAppliedSave(money(saved)));
          } else {
            showTopWhiteMessage(res.message ?? appL10n.walkiePlan_ctrlCouponApplied);
          }
        }
        return true;
      } else {
        if (!isSilent) {
          showTopWhiteMessage(res.message ?? appL10n.walkiePlan_ctrlCouponFailed);
        }
        return false;
      }
    } catch (e) {
      AppLog.d("Error applying coupon: $e");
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
    if (coupon.eligible != true) {
      showTopWhiteMessage(coupon.formattedIneligibleReason);
      return false;
    }
    final String cleanCode = (coupon.code ?? '').trim().toUpperCase();
    final bool ok = await applyCouponApi(cleanCode, isSilent: false);
    if (ok) {
      appliedPromoCode.refresh();
      selectedCoupon.refresh();
      teamMemberCount.refresh();
      update();
      return true;
    }
    return false;
  }

  Future<bool> applyPromoCode(String code) async {
    final String cleanCode = code.trim().toUpperCase();
    if (cleanCode.isEmpty) {
      showTopWhiteMessage(appL10n.walkiePlan_detailsEnterValidCoupon);
      return false;
    }
    final match = eligibleCoupons.firstWhereOrNull(
      (c) => (c.code ?? '').trim().toUpperCase() == cleanCode,
    );
    if (match != null) {
      return applyCoupon(match);
    }
    return applyCouponApi(cleanCode);
  }

  void removePromoCode() {
    appliedCouponData.value = null;
    selectedCoupon.value = null;
    appliedPromoCode.value = null;
    promoDiscountPercent.value = 0.0;
    fixedDiscountAmount.value = 0.0;
    appliedCouponData.refresh();
    appliedPromoCode.refresh();
    selectedCoupon.refresh();
    teamMemberCount.refresh();
    update();
    showTopWhiteMessage(appL10n.walkiePlan_ctrlCouponRemoved);
  }

  /// Currency of the plan currently selected (team or individual)
  String get activeCurrency => CurrencyFormat.code(
      (isTeam ? activeGroupPlan : activeIndividualPlan)?.currency);

  /// "₹500" / "$10" — pass a plan's own currency for per-plan prices
  String money(num amount, [String? currency]) =>
      CurrencyFormat.format(amount, currency ?? activeCurrency);

  String formatCurrency(dynamic amount) {
    if (amount == null) return "0";
    if (amount is num) {
      if (amount % 1 == 0) {
        return _formatInt(amount.toInt());
      } else {
        final parts = amount.toStringAsFixed(2).split('.');
        return "${_formatInt(int.parse(parts[0]))}.${parts[1]}";
      }
    }
    final parsed = num.tryParse(amount.toString());
    if (parsed != null) return formatCurrency(parsed);
    return amount.toString();
  }

  String _formatInt(int amount) {
    final str = amount.toString();
    if (str.length <= 3) return str;
    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '$formattedRest,$lastThree';
  }

  String getValidTillDate([int? duration]) {
    int months = 1;
    final plan = activePlan;
    if (plan?.durationMonths != null && plan!.durationMonths! > 0) {
      months = plan.durationMonths!;
    } else if (duration != null) {
      months = duration == 0 ? 1 : (duration == 1 ? 3 : 12);
    }

    final now = DateTime.now();
    final expiryDate = DateTime(now.year, now.month + months, now.day);
    // Display only (order summary / success screens), not sent to the API
    return appDateFormat('d MMM yyyy').format(expiryDate);
  }

  void openPaymentScreen() {
    if (!hasPlans || isLoading) return;

    final bool hasAppliedCoupon = (appliedPromoCode.value != null &&
            appliedPromoCode.value!.trim().isNotEmpty) &&
        couponDiscountAmount > 0;

    final num effectivePlanAmount =
        isTeam ? originalTotal : (activeIndividualPlan?.safePrice ?? 0);

    final order = WalkiePaymentOrderModel(
      plan: activePlan,
      isTeam: isTeam,
      planTitle: planTitle,
      durationName: durationName,
      durationMonths: activePlan?.durationMonths ??
          (isTeam
              ? (selectedTeamDuration.value == 0
                  ? 1
                  : (selectedTeamDuration.value == 1 ? 3 : 12))
              : 1),
      memberCount: effectiveMemberCount,
      ratePerMember: ratePerMember,
      planAmount: effectivePlanAmount,
      couponDiscount: hasAppliedCoupon ? couponDiscountAmount : 0,
      appliedCouponCode:
          hasAppliedCoupon ? appliedPromoCode.value!.trim() : null,
      totalPayable: hasAppliedCoupon
          ? discountedTotal
          : (effectivePlanAmount < 0 ? 0 : effectivePlanAmount),
      validTill: getValidTillDate(),
    );

    Get.to(() => WalkieOrderSummaryScreen(order: order));
  }

  void openPurchaseSuccessScreen() {
    openPaymentScreen();
  }
}

// Aliases for flexible naming
typedef WalkiePlanController = WalkieTalkiePlanController;
typedef walkie_talkie_plan_controller = WalkieTalkiePlanController;
