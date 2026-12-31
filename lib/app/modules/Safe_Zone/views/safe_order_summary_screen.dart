import 'dart:io';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_pending_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../Widgets/safe_common_widgets.dart';

class SafeOrderSummaryScreen extends StatefulWidget {
  final SafePlanModel plan;
  final int initialSeats;
  final int? groupId;
  final bool skipSeatsStep;

  const SafeOrderSummaryScreen({
    super.key,
    required this.plan,
    this.initialSeats = 1,
    this.groupId,
    this.skipSeatsStep = false,
  });

  @override
  State<SafeOrderSummaryScreen> createState() => _SafeOrderSummaryScreenState();
}

class _SafeOrderSummaryScreenState extends State<SafeOrderSummaryScreen> {
  late int _seats;
  late int _checkoutStep; // 0: Seats (group), 1: Review & Pay
  final TextEditingController _couponController = TextEditingController();
  String? _appliedCoupon;
  SafeOrderSummaryModel? _summary;
  bool _isLoading = true;
  bool _isPaying = false;
  String? _couponError;
  String? _lastOrderId;

  late final PlatformRazorpayGateway _razorpay;

  bool get _isGroup => widget.plan.planType == 'group';
  String get _featureLabel => widget.plan.featureType == 'safe_route'
      ? context.l10n.safety_safeRouteProtection
      : context.l10n.safeZone_areaProtection;

  @override
  void initState() {
    super.initState();
    _seats = widget.plan.planType == 'single'
        ? 1
        : widget.initialSeats
            .clamp(widget.plan.minMembers, widget.plan.maxMembers ?? 100);
    _checkoutStep = (_isGroup && !widget.skipSeatsStep) ? 0 : 1;
    _razorpay = createPlatformRazorpayGateway();
    _razorpay.init(
      onSuccess: _onPaymentSuccess,
      onError: _onPaymentError,
    );
    _fetchSummary();
  }

  @override
  void dispose() {
    _razorpay.clear();
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _fetchSummary({String? couponOverride}) async {
    setState(() {
      _isLoading = true;
      _couponError = null;
    });
    try {
      var res = await SafeModuleRepo.getOrderSummary(
        planId: widget.plan.id,
        purchasedSeats: _seats,
        couponCode: Platform.isIOS ? null : (couponOverride ?? _appliedCoupon),
      );
      if (Platform.isIOS) {
        final productId = AppleIapService.instance.resolveSafeProductId(
          featureType: widget.plan.featureType,
          planType: widget.plan.planType,
          billingInterval: widget.plan.billingInterval,
        );
        final prod = await AppleIapService.instance.fetchProduct(productId);
        if (prod != null) {
          final int effectiveSeats = _isGroup ? _seats : 1;
          final double totalRaw = prod.rawPrice * effectiveSeats;
          res = SafeOrderSummaryModel(
            plan: res.plan,
            orderPurpose: res.orderPurpose,
            purchasedSeats: effectiveSeats,
            subtotal: totalRaw,
            discountAmount: 0,
            gstPercent: 0,
            gstAmount: 0,
            finalAmount: totalRaw,
            currency:
                prod.currencyCode.isNotEmpty ? prod.currencyCode : res.currency,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _summary = res;
        if (couponOverride != null && couponOverride.isNotEmpty) {
          _appliedCoupon = couponOverride;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (couponOverride != null) {
          _couponError = e.toString();
          _appliedCoupon = null;
        } else {
          SafeFeedbackDialog.showError(
              context.l10n.safety_orderSummaryTitle, e);
        }
      });
    }
  }

  Future<void> _applyCoupon() async {
    FocusScope.of(context).unfocus();
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _couponError = context.l10n.safety_enterCouponError);
      return;
    }
    await _fetchSummary(couponOverride: code);
  }

  Future<void> _removeCoupon() async {
    _couponController.clear();
    setState(() {
      _appliedCoupon = null;
      _couponError = null;
    });
    await _fetchSummary(couponOverride: '');
  }

  Future<void> _proceedToPayment() async {
    if (_isPaying || _summary == null) return;
    if (Platform.isIOS) {
      await _proceedWithAppleIap();
      return;
    }
    setState(() => _isPaying = true);
    try {
      final orderData = await SafeModuleRepo.createOrder(
        planId: widget.plan.id,
        groupId: widget.groupId,
        purchasedSeats: _seats,
        couponCode: _appliedCoupon,
      );
      final keyId = (orderData['keyId'] ?? '').toString();
      final orderId = (orderData['orderId'] ?? '').toString();
      _lastOrderId = orderId;
      final amount = (orderData['amount'] as num?)?.toInt() ?? 0;
      final currency =
          (orderData['currency'] ?? widget.plan.currency).toString();

      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'order_id': orderId,
        'name': 'FG Tracker',
        'description': widget.plan.name,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPaying = false);
      SafeFeedbackDialog.showError(context.l10n.safety_paymentErrorTitle, e);
    }
  }

  Future<void> _restoreApplePurchases() async {
    if (!Platform.isIOS || _isPaying) return;
    setState(() => _isPaying = true);
    try {
      final restored = await AppleIapService.instance.restorePurchases();
      if (!mounted) return;
      setState(() => _isPaying = false);
      if (restored.isEmpty) {
        await SafeFeedbackDialog.showError(
          'Restore Purchases',
          'No previous App Store purchases found.',
        );
      } else {
        await SafeFeedbackDialog.showSuccess(
          'Restore Purchases',
          'Purchases restored successfully.',
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPaying = false);
        await SafeFeedbackDialog.showError('Restore Failed', e);
      }
    }
  }

  Future<void> _proceedWithAppleIap() async {
    setState(() => _isPaying = true);
    try {
      final productId = AppleIapService.instance.resolveSafeProductId(
        featureType: widget.plan.featureType,
        planType: widget.plan.planType,
        billingInterval: widget.plan.billingInterval,
      );
      final res = await AppleIapService.instance.purchaseAndVerify(
        productId: productId,
        module: 'safe',
        consumable: _isGroup,
        quantity: _isGroup ? _seats : 1,
        verifyPayload: {
          'planId': widget.plan.id,
          'groupId': widget.groupId,
          'purchasedSeats': _seats,
        },
      );
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>()
            .loadDashboardData()
            .catchError((_) {});
      }
      if (!mounted) return;
      setState(() => _isPaying = false);
      final data = res['data'] is Map ? res['data'] as Map : null;
      final txId = data?['transactionId']?.toString() ?? '';
      final num receiptAmount = (data?['amountPaid'] as num?) ??
          _summary?.finalAmount ??
          widget.plan.pricePerMember * _seats;
      final String receiptCurrency = data?['currency']?.toString() ??
          _summary?.currency ??
          widget.plan.currency;
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePurchaseSuccessScreen(
            source: 'safe_zone',
            isTeam: _isGroup,
            planTitle: widget.plan.name,
            memberCount: _seats,
            validTill: '',
            amountPaid: receiptAmount,
            currency: receiptCurrency,
            orderId: txId,
            paymentId: txId,
            transactionTime:
                DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
            bannerTitle: _featureLabel,
          ),
        ),
      );
      if (mounted && (done ?? false)) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPaying = false);
      final retry = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePaymentFailedScreen(
            source: 'safe_zone',
            isTeam: _isGroup,
            planTitle: widget.plan.name,
            durationName: widget.plan.billingInterval,
            memberCount: _seats,
            amountPaid:
                _summary?.finalAmount ?? widget.plan.pricePerMember * _seats,
            currency: _summary?.currency ?? widget.plan.currency,
            transactionTime:
                DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
            errorMessage: _cleanErrorMessage(e.toString(), null),
            retryResult: true,
            bannerTitle: _featureLabel,
          ),
        ),
      );
      if (retry == true && mounted) {
        _proceedWithAppleIap();
      }
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  bool _isPendingMessage(String msg) {
    final lowerMsg = msg.toLowerCase();
    return (lowerMsg.contains('pending') ||
            lowerMsg.contains('awaiting') ||
            lowerMsg.contains('processing')) &&
        !lowerMsg.contains('fail') &&
        !lowerMsg.contains('decline') &&
        !lowerMsg.contains('error') &&
        !lowerMsg.contains('rejected');
  }

  String _cleanErrorMessage(String? msg, int? code) {
    if (msg == null ||
        msg.trim().isEmpty ||
        msg.toLowerCase() == 'undefined' ||
        msg.toLowerCase() == 'null') {
      if (code == 2) {
        return context.l10n.safety_paymentCancelledMsg;
      } else if (code == 0) {
        return context.l10n.safety_paymentNetworkMsg;
      }
      return context.l10n.safety_paymentFailedMsg;
    }
    return msg.replaceFirst(RegExp(r'^Exception:\s*'), '').trim();
  }

  Future<void> _onPaymentSuccess(PlatformPaymentSuccess response) async {
    final nowFormatted =
        DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final amountPaid =
        _summary?.finalAmount ?? widget.plan.pricePerMember * _seats;
    final cur = _summary?.currency ?? widget.plan.currency;
    final orderId = (response.orderId?.isNotEmpty ?? false)
        ? response.orderId
        : _lastOrderId;

    try {
      await SafeModuleRepo.verifyPayment(
        razorpayOrderId: orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      if (!mounted) return;
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePurchaseSuccessScreen(
            source: 'safe_zone',
            isTeam: _isGroup,
            planTitle: widget.plan.name,
            memberCount: _seats,
            validTill: '',
            amountPaid: amountPaid,
            currency: cur,
            orderId: orderId,
            paymentId: response.paymentId,
            transactionTime: nowFormatted,
            bannerTitle: _featureLabel,
          ),
        ),
      );
      if (mounted && (done ?? false)) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      if (_isPendingMessage(msg)) {
        final done = await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => WalkieTalkiePaymentPendingScreen(
              source: 'safe_zone',
              isTeam: _isGroup,
              planTitle: widget.plan.name,
              durationName: widget.plan.billingInterval,
              memberCount: _seats,
              amountPaid: amountPaid,
              currency: cur,
              orderId: orderId,
              razorpayOrderId: orderId,
              razorpayPaymentId: response.paymentId,
              razorpaySignature: response.signature,
              transactionTime: nowFormatted,
              bannerTitle: _featureLabel,
            ),
          ),
        );
        if (mounted && (done ?? false)) {
          Navigator.of(context).pop(true);
        }
      } else {
        await Navigator.of(context).push<bool>(
          MaterialPageRoute(
            builder: (_) => WalkieTalkiePaymentFailedScreen(
              source: 'safe_zone',
              isTeam: _isGroup,
              planTitle: widget.plan.name,
              durationName: widget.plan.billingInterval,
              memberCount: _seats,
              amountPaid: amountPaid,
              currency: cur,
              orderId: orderId,
              transactionTime: nowFormatted,
              errorMessage: _cleanErrorMessage(msg, null),
              retryResult: false,
              bannerTitle: _featureLabel,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  Future<void> _onPaymentError(PlatformPaymentFailure response) async {
    if (mounted) setState(() => _isPaying = false);
    if (!mounted) return;

    final nowFormatted =
        DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());
    final amountPaid =
        _summary?.finalAmount ?? widget.plan.pricePerMember * _seats;
    final cur = _summary?.currency ?? widget.plan.currency;
    final msg = response.message ?? '';
    final isExplicitlyPending = _isPendingMessage(msg);
    final cleanError = _cleanErrorMessage(msg, response.code);

    if (isExplicitlyPending) {
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePaymentPendingScreen(
            source: 'safe_zone',
            isTeam: _isGroup,
            planTitle: widget.plan.name,
            durationName: widget.plan.billingInterval,
            memberCount: _seats,
            amountPaid: amountPaid,
            currency: cur,
            orderId: _lastOrderId,
            transactionTime: nowFormatted,
            bannerTitle: _featureLabel,
          ),
        ),
      );
      if (mounted && (done ?? false)) {
        Navigator.of(context).pop(true);
      }
    } else {
      await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePaymentFailedScreen(
            source: 'safe_zone',
            isTeam: _isGroup,
            planTitle: widget.plan.name,
            durationName: widget.plan.billingInterval,
            memberCount: _seats,
            amountPaid: amountPaid,
            currency: cur,
            orderId: _lastOrderId,
            transactionTime: nowFormatted,
            errorMessage: cleanError,
            retryResult: false,
            bannerTitle: _featureLabel,
          ),
        ),
      );
    }
  }

  void _handleBack() {
    if (_checkoutStep == 1 && _isGroup) {
      setState(() => _checkoutStep = 0);
      return;
    }
    Navigator.of(context).pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    final cur = s?.currency ?? widget.plan.currency;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        backgroundColor: SafetyA4Colors.background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  _buildHeader(context),
                  _buildTwoStepStepper(),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        14.w.clamp(12.0, 20.0),
                        6.h,
                        14.w.clamp(12.0, 20.0),
                        16.h,
                      ),
                      child: _checkoutStep == 0
                          ? _buildSeatsStep(cur)
                          : _buildReviewAndPayStep(s, cur),
                    ),
                  ),
                  _buildBottomCta(s, cur),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        10.h,
        14.w.clamp(12.0, 20.0),
        8.h,
      ),
      child: Row(
        children: [
          AppBackButton(onTap: _handleBack),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.safety_checkout,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interBold,
                    fontSize: 18.sp.clamp(17.0, 20.0),
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.textPrimary,
                  ),
                ),
                SizedBox(height: 1.h),
                Text(
                  widget.plan.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: FontFamily.interRegular,
                    fontSize: 11.5.sp.clamp(10.5, 13.0),
                    color: SafetyA4Colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoStepStepper() {
    Widget node(int idx, String label) {
      final done = _checkoutStep > idx || (!_isGroup && idx == 0);
      final active = _checkoutStep == idx;
      final bg = done
          ? SafetyA4Colors.success
          : (active ? SafetyA4Colors.primary : SafetyA4Colors.surface);
      final border = done
          ? SafetyA4Colors.success
          : (active ? SafetyA4Colors.primary : SafetyA4Colors.border);

      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 22.w,
            height: 22.w,
            decoration: BoxDecoration(
              color: bg,
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 1.5),
            ),
            alignment: Alignment.center,
            child: done
                ? Icon(Icons.check_rounded, size: 13.sp, color: Colors.white)
                : Text(
                    '${idx + 1}',
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color:
                          active ? Colors.white : SafetyA4Colors.chevronMuted,
                    ),
                  ),
          ),
          SizedBox(width: 6.w),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.sp.clamp(11.0, 13.0),
              fontFamily: FontFamily.interSemiBold,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active || done
                  ? SafetyA4Colors.textPrimary
                  : SafetyA4Colors.chevronMuted,
            ),
          ),
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        2.h,
        14.w.clamp(12.0, 20.0),
        8.h,
      ),
      child: Row(
        children: [
          node(
              0,
              _isGroup
                  ? context.l10n.safety_stepSeats
                  : context.l10n.safety_stepPlan),
          Expanded(
            child: Container(
              height: 2,
              margin: EdgeInsets.symmetric(horizontal: 10.w),
              color: (_checkoutStep > 0 || !_isGroup)
                  ? SafetyA4Colors.success
                  : SafetyA4Colors.border,
            ),
          ),
          node(1, context.l10n.safety_stepReviewAndPay),
        ],
      ),
    );
  }

  Widget _buildSeatsStep(String cur) {
    final unit = (Platform.isIOS && _summary != null && _summary!.purchasedSeats > 0)
        ? (_summary!.finalAmount / _summary!.purchasedSeats)
        : widget.plan.pricePerMember;
    final quickSeats = [2, 5, 10, 20].where((q) {
      final minOk = q >= widget.plan.minMembers;
      final maxOk =
          widget.plan.maxMembers == null || q <= widget.plan.maxMembers!;
      return minOk && maxOk;
    }).toList();

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
          decoration: BoxDecoration(
            color: SafetyA4Colors.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Column(
            children: [
              Text(
                context.l10n.safety_howManyMembers,
                style: TextStyle(
                  fontSize: 13.sp.clamp(12.0, 14.0),
                  fontFamily: FontFamily.interMedium,
                  color: SafetyA4Colors.textSecondary,
                ),
              ),
              SizedBox(height: 16.h),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _circleStepBtn(
                    icon: Icons.remove_rounded,
                    enabled: _seats > widget.plan.minMembers,
                    onTap: () {
                      setState(() => _seats--);
                      _fetchSummary();
                    },
                  ),
                  SizedBox(width: 22.w),
                  Text(
                    '$_seats',
                    style: TextStyle(
                      fontSize: 30.sp.clamp(26.0, 34.0),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w800,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  SizedBox(width: 22.w),
                  _circleStepBtn(
                    icon: Icons.add_rounded,
                    enabled: widget.plan.maxMembers == null ||
                        _seats < widget.plan.maxMembers!,
                    onTap: () {
                      setState(() => _seats++);
                      _fetchSummary();
                    },
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              Text(
                '${formatSafeCurrencyPrefix(cur)}${unit.toStringAsFixed(0)} × $_seats = ${formatSafeCurrencyPrefix(cur)}${(unit * _seats).toStringAsFixed(0)} / ${widget.plan.billingInterval}',
                style: TextStyle(
                  fontSize: 12.sp.clamp(11.0, 13.0),
                  fontFamily: FontFamily.interSemiBold,
                  fontWeight: FontWeight.w600,
                  color: SafetyA4Colors.primary,
                ),
              ),
            ],
          ),
        ),
        if (quickSeats.isNotEmpty) ...[
          SizedBox(height: 12.h),
          Row(
            children: quickSeats
                .map(
                  (q) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: GestureDetector(
                        onTap: () {
                          if (_seats != q) {
                            setState(() => _seats = q);
                            _fetchSummary();
                          }
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 9.h),
                          decoration: BoxDecoration(
                            color: _seats == q
                                ? SafetyA4Colors.primarySoft
                                : SafetyA4Colors.surface,
                            borderRadius: BorderRadius.circular(12.r),
                            border: Border.all(
                              color: _seats == q
                                  ? SafetyA4Colors.primary
                                  : SafetyA4Colors.border,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              context.l10n.safety_seatsCount(q),
                              style: TextStyle(
                                fontSize: 12.sp.clamp(11.0, 13.0),
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                                color: _seats == q
                                    ? SafetyA4Colors.primaryDark
                                    : SafetyA4Colors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _circleStepBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? SafetyA4Colors.primarySoft : SafetyA4Colors.listTileBg,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: enabled ? onTap : null,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color:
                  enabled ? SafetyA4Colors.plansBorder : SafetyA4Colors.border,
            ),
          ),
          child: Icon(
            icon,
            size: 20.sp,
            color: enabled ? SafetyA4Colors.primary : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }

  Widget _buildReviewAndPayStep(SafeOrderSummaryModel? s, String cur) {
    final finalAmt = s != null
        ? s.finalAmount.toStringAsFixed(2)
        : (widget.plan.pricePerMember * _seats).toStringAsFixed(2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bold A4 Total Payable Hero Card
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: SafetyA4Colors.primaryDark,
            borderRadius: BorderRadius.circular(20.r),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                top: -26.h,
                right: -26.w,
                child: Container(
                  width: 100.w,
                  height: 100.w,
                  decoration: const BoxDecoration(
                    color: SafetyA4Colors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.safety_totalPayable,
                            style: TextStyle(
                              fontSize: 11.5.sp.clamp(10.5, 12.5),
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            '${formatSafeCurrencyPrefix(cur)}$finalAmt',
                            style: TextStyle(
                              fontSize: 24.sp.clamp(22.0, 28.0),
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            [
                              if (_appliedCoupon != null)
                                context.l10n
                                    .safety_couponApplied(_appliedCoupon!),
                              context.l10n.safety_gstIncluded,
                            ].join(' · '),
                            style: TextStyle(
                              fontSize: 11.sp.clamp(10.0, 12.0),
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_isGroup)
                      TextButton(
                        onPressed: () => setState(() => _checkoutStep = 0),
                        style: TextButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.w,
                            vertical: 8.h,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                        ),
                        child: Text(
                          context.l10n.safety_seatsEdit(_seats),
                          style: TextStyle(
                            fontSize: 11.sp.clamp(10.5, 12.0),
                            fontFamily: FontFamily.interSemiBold,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 12.h),
        if (!Platform.isIOS) _buildCouponCard(s, cur),
        SizedBox(height: 12.h),
        _buildPriceBreakdownCard(s, cur),
        if (Platform.isIOS) ...[
          SizedBox(height: 12.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: SafetyA4Colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.apple_rounded, size: 22.sp, color: Colors.black87),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        context.l10n.walkiePlan_appleIap,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontFamily: FontFamily.interSemiBold,
                          fontWeight: FontWeight.w600,
                          color: SafetyA4Colors.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _isPaying ? null : _restoreApplePurchases,
                      child: Text(context.l10n.walkiePlan_restorePurchases),
                    ),
                  ],
                ),
                SizedBox(height: 4.h),
                Text(
                  context.l10n.walkiePlan_appleIapDisclaimer,
                  style: TextStyle(
                    fontSize: 11.5.sp,
                    color: SafetyA4Colors.textSecondary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: 12.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 13.sp,
              color: SafetyA4Colors.textSecondary,
            ),
            SizedBox(width: 5.w),
            Text(
              Platform.isIOS
                  ? context.l10n.safety_securedAppleIap
                  : context.l10n.safety_securedRazorpay,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.0, 12.0),
                color: SafetyA4Colors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCouponCard(SafeOrderSummaryModel? s, String cur) {
    if (Platform.isIOS) return const SizedBox.shrink();
    if (_appliedCoupon != null) {
      final saved = s?.discountAmount ?? 0;
      return Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: const Color(0xFFE3F4EB),
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(
            color: SafetyA4Colors.success.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24.w,
              height: 24.w,
              decoration: const BoxDecoration(
                color: SafetyA4Colors.success,
                shape: BoxShape.circle,
              ),
              child:
                  Icon(Icons.check_rounded, size: 14.sp, color: Colors.white),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.safety_couponApplied(_appliedCoupon!),
                    style: TextStyle(
                      fontSize: 12.5.sp.clamp(11.5, 13.5),
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: SafetyA4Colors.textPrimary,
                    ),
                  ),
                  if (saved > 0)
                    Text(
                      context.l10n.safety_amountSaved(
                          '${formatSafeCurrencyPrefix(cur)}${saved.toStringAsFixed(2)}'),
                      style: TextStyle(
                        fontSize: 11.sp.clamp(10.5, 12.0),
                        fontFamily: FontFamily.interSemiBold,
                        color: SafetyA4Colors.success,
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: _removeCoupon,
              child: Text(
                context.l10n.common_remove,
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interSemiBold,
                  color: SafetyA4Colors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final hasError = _couponError != null && _couponError!.isNotEmpty;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(
          color: hasError ? SafetyA4Colors.danger : SafetyA4Colors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_offer_outlined,
                size: 16.sp,
                color: SafetyA4Colors.primary,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  style: TextStyle(
                    fontSize: 12.5.sp.clamp(12.0, 13.5),
                    fontFamily: FontFamily.interSemiBold,
                    color: SafetyA4Colors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: context.l10n.safety_promoCodeHint,
                    hintStyle: TextStyle(
                      fontSize: 12.sp.clamp(11.0, 13.0),
                      color: SafetyA4Colors.chevronMuted,
                    ),
                    isDense: true,
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 6.h),
                  ),
                ),
              ),
              TextButton(
                onPressed: _isLoading ? null : _applyCoupon,
                child: Text(
                  context.l10n.safety_apply,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontFamily: FontFamily.interBold,
                    fontWeight: FontWeight.w700,
                    color: SafetyA4Colors.primary,
                  ),
                ),
              ),
            ],
          ),
          if (hasError) ...[
            SizedBox(height: 4.h),
            Text(
              _couponError!,
              style: TextStyle(
                fontSize: 11.sp.clamp(10.5, 12.0),
                fontFamily: FontFamily.interMedium,
                color: SafetyA4Colors.danger,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceBreakdownCard(SafeOrderSummaryModel? s, String cur) {
    if (_isLoading && s == null) {
      return Skeletonizer(
        enabled: true,
        child: Container(
          padding: EdgeInsets.all(14.w),
          decoration: BoxDecoration(
            color: SafetyA4Colors.surface,
            borderRadius: BorderRadius.circular(18.r),
            border: Border.all(color: SafetyA4Colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Price Breakdown',
                style: TextStyle(
                  fontSize: 13.5.sp.clamp(12.5, 15.0),
                  fontFamily: FontFamily.interBold,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 10.h),
              for (int i = 0; i < 3; i++)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Plan subtotal item'),
                      Text('₹199.00'),
                    ],
                  ),
                ),
              const Divider(height: 18, color: SafetyA4Colors.divider),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Payable'),
                  Text('₹199.00'),
                ],
              ),
            ],
          ),
        ),
      );
    }
    if (s == null) return const SizedBox.shrink();

    Widget row(String label, String val, {bool bold = false, Color? valColor}) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 4.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize:
                    bold ? 13.5.sp.clamp(12.5, 15.0) : 12.sp.clamp(11.0, 13.0),
                fontFamily:
                    bold ? FontFamily.interBold : FontFamily.interMedium,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                color: bold
                    ? SafetyA4Colors.textPrimary
                    : SafetyA4Colors.textSecondary,
              ),
            ),
            Text(
              val,
              style: TextStyle(
                fontSize:
                    bold ? 14.5.sp.clamp(13.5, 16.0) : 12.sp.clamp(11.0, 13.0),
                fontFamily:
                    bold ? FontFamily.interBold : FontFamily.interSemiBold,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: valColor ?? SafetyA4Colors.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    final isSingle = s.plan.planType == 'single';
    final isCombo = s.plan.featureType == 'combo';
    final isRoute = s.plan.featureType == 'safe_route';
    final featureLabel = isRoute ? 'Safe Routes' : 'Safe Zones';
    final effectiveMax = s.plan.effectiveMaxCreations ??
        (isRoute
            ? (widget.plan.maxRoutes ?? widget.plan.maxMonitors)
            : (widget.plan.maxZones ?? widget.plan.maxMonitors));
    final limitVal = effectiveMax != null && effectiveMax > 0
        ? 'Up to $effectiveMax'
        : 'Unlimited';
    final durationLabel = s.plan.billingInterval.isNotEmpty
        ? '${s.plan.billingInterval[0].toUpperCase()}${s.plan.billingInterval.substring(1)}'
        : '${s.plan.durationMonths} Month${s.plan.durationMonths == 1 ? '' : 's'}';
    final seatUnitAmt =
        s.purchasedSeats > 0 ? (s.finalAmount / s.purchasedSeats) : s.finalAmount;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        children: [
          row('Plan', '${s.plan.name} (${isSingle ? 'Single' : 'Group'})'),
          row('Billing Cycle', durationLabel),
          if (isCombo) ...[
            row(
              'Max Safe Zones',
              (s.plan.maxZones ?? widget.plan.maxZones ?? s.plan.maxMonitors) != null &&
                      (s.plan.maxZones ?? widget.plan.maxZones ?? s.plan.maxMonitors)! > 0
                  ? 'Up to ${s.plan.maxZones ?? widget.plan.maxZones ?? s.plan.maxMonitors}'
                  : 'Unlimited',
            ),
            row(
              'Max Safe Routes',
              (s.plan.maxRoutes ?? widget.plan.maxRoutes ?? s.plan.maxMonitors) != null &&
                      (s.plan.maxRoutes ?? widget.plan.maxRoutes ?? s.plan.maxMonitors)! > 0
                  ? 'Up to ${s.plan.maxRoutes ?? widget.plan.maxRoutes ?? s.plan.maxMonitors}'
                  : 'Unlimited',
            ),
          ] else
            row('Max $featureLabel', limitVal),
          if (!isSingle)
            row(
              'Seats',
              '$_seats member${_seats == 1 ? '' : 's'}',
            ),
          if (Platform.isIOS && !isSingle && _seats > 1)
            row(
              'App Store Rate',
              '$_seats × ${formatSafeCurrencyPrefix(cur)}${seatUnitAmt.toStringAsFixed(2)}',
            ),
          if (!Platform.isIOS) ...[
            row(
              isSingle
                  ? context.l10n.safety_subtotalSingle
                  : context.l10n.safety_subtotalSeats(s.purchasedSeats),
              '${formatSafeCurrencyPrefix(cur)}${s.subtotal.toStringAsFixed(2)}',
            ),
            if (s.discountAmount > 0)
              row(
                context.l10n.safety_couponLabel(_appliedCoupon ?? '').trim(),
                '- ${formatSafeCurrencyPrefix(cur)}${s.discountAmount.toStringAsFixed(2)}',
                valColor: SafetyA4Colors.success,
              ),
            row(
              context.l10n.safety_gstPercent(s.gstPercent.toStringAsFixed(0)),
              '${formatSafeCurrencyPrefix(cur)}${s.gstAmount.toStringAsFixed(2)}',
            ),
          ],
          const Divider(height: 14, color: SafetyA4Colors.divider),
          row(context.l10n.safety_total,
              '${formatSafeCurrencyPrefix(cur)}${s.finalAmount.toStringAsFixed(2)}',
              bold: true),
        ],
      ),
    );
  }

  Widget _buildBottomCta(SafeOrderSummaryModel? s, String cur) {
    final finalAmt = s != null
        ? s.finalAmount.toStringAsFixed(2)
        : (widget.plan.pricePerMember * _seats).toStringAsFixed(2);

    String label;
    VoidCallback? onPressed;

    if (_checkoutStep == 0) {
      label = context.l10n.safety_nextReviewPay;
      onPressed = () {
        setState(() => _checkoutStep = 1);
        _fetchSummary();
      };
    } else {
      label = _isPaying
          ? context.l10n.safety_openingPayment
          : context.l10n
              .safety_payAmount('${formatSafeCurrencyPrefix(cur)}$finalAmt');
      onPressed =
          (_isLoading || _isPaying || s == null) ? null : _proceedToPayment;
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        14.w.clamp(12.0, 20.0),
        8.h,
        14.w.clamp(12.0, 20.0),
        14.h,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 48.h.clamp(46.0, 52.0),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: SafetyA4Colors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.r),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5.sp.clamp(12.5, 15.0),
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
