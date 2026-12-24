import 'dart:io';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_pending_screen.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_purchase_success_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_order_summary_v2_body.dart';
import 'package:flutter/material.dart';

class AttendanceOrderSummaryScreen extends StatefulWidget {
  final AttendancePlanModel plan;
  final int purchasedSeats;
  final int? groupId;
  final int? subscriptionId;
  final String orderPurpose;
  final bool initialIncludeSafeZone;
  final bool lockSafeZone;

  const AttendanceOrderSummaryScreen({
    super.key,
    required this.plan,
    required this.purchasedSeats,
    this.groupId,
    this.subscriptionId,
    this.orderPurpose = 'new_subscription',
    this.initialIncludeSafeZone = false,
    this.lockSafeZone = false,
  });

  @override
  State<AttendanceOrderSummaryScreen> createState() =>
      _AttendanceOrderSummaryScreenState();
}

class _AttendanceOrderSummaryScreenState
    extends State<AttendanceOrderSummaryScreen> {
  late final PlatformRazorpayGateway _razorpay;
  final TextEditingController _couponController = TextEditingController();

  bool _loading = true;
  bool _paying = false;
  bool _includeSafeZone = false;
  String? _appleStorePrice;
  double? _appleStoreRawPrice;
  String? _appleStoreCurrency;
  AttendanceOrderSummaryModel? _summary;
  List<AttendanceCouponModel> _eligibleCoupons = [];
  AttendancePaymentOrderModel? _pendingOrder;

  @override
  void initState() {
    super.initState();
    _includeSafeZone = widget.orderPurpose == 'topup_safezone' ||
        widget.initialIncludeSafeZone;
    _razorpay = createPlatformRazorpayGateway();
    _razorpay.init(
      onSuccess: _onRazorpaySuccess,
      onError: _onRazorpayError,
      onExternalWallet: () {
        if (mounted) setState(() => _paying = false);
      },
    );
    _loadSummary();
    if (Platform.isIOS) {
      _loadAppleStorePrice();
    }
  }

  Future<void> _loadAppleStorePrice() async {
    try {
      final productId = AppleIapService.instance.resolveAttendanceProductId(
        billingInterval: widget.plan.billingInterval,
        durationMonths: widget.plan.durationMonths,
        orderPurpose: widget.orderPurpose,
        includeSafeZone: _includeSafeZone,
        purchasedSeats: widget.purchasedSeats,
      );
      final prod = await AppleIapService.instance.fetchProduct(productId);
      if (mounted && prod != null && prod.price.trim().isNotEmpty) {
        final isConsumableTopup = widget.orderPurpose == 'topup_seats';
        final qty = (isConsumableTopup && widget.purchasedSeats > 1)
            ? widget.purchasedSeats
            : 1;
        setState(() {
          _appleStorePrice =
              qty > 1 ? '${prod.price} × $qty' : prod.price;
          _appleStoreRawPrice = prod.rawPrice * qty;
          _appleStoreCurrency = prod.currencyCode;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _razorpay.clear();
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _loadSummary() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        AttendanceSubscriptionRepo.getOrderSummary(
          planId: widget.plan.id,
          purchasedSeats: widget.purchasedSeats,
          couponCode: _couponController.text.trim(),
          orderPurpose: widget.orderPurpose,
          includeSafeZone: _includeSafeZone,
        ),
        AttendanceSubscriptionRepo.getEligibleCoupons(
          planId: widget.plan.id,
          purchasedSeats: widget.purchasedSeats,
        ).catchError((_) => <AttendanceCouponModel>[]),
      ]);
      if (mounted) {
        setState(() {
          _summary = results[0] as AttendanceOrderSummaryModel;
          _eligibleCoupons = results[1] as List<AttendanceCouponModel>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: 'Order Summary Error',
          message: e,
        );
      }
    }
  }

  void _selectCoupon(String code) {
    _couponController.text = code;
    _loadSummary();
    if (Platform.isIOS) {
      _loadAppleStorePrice();
    }
  }

  Future<void> _loadAppleStorePrice() async {
    try {
      final productId = AppleIapService.instance.resolveAttendanceProductId(
        billingInterval: widget.plan.billingInterval,
        durationMonths: widget.plan.durationMonths,
        orderPurpose: widget.orderPurpose,
        includeSafeZone: _includeSafeZone,
        purchasedSeats: widget.purchasedSeats,
      );
      final prod = await AppleIapService.instance.fetchProduct(productId);
      if (mounted && prod != null && prod.price.trim().isNotEmpty) {
        final isConsumableTopup = widget.orderPurpose == 'topup_seats';
        final qty = (isConsumableTopup && widget.purchasedSeats > 1)
            ? widget.purchasedSeats
            : 1;
        setState(() {
          _appleStorePrice =
              qty > 1 ? '${prod.price} × $qty' : prod.price;
          _appleStoreRawPrice = prod.rawPrice * qty;
          _appleStoreCurrency = prod.currencyCode;
        });
      }
    } catch (_) {}
  }

  void _removeCoupon() {
    _couponController.clear();
    _loadSummary();
    if (Platform.isIOS) {
      _loadAppleStorePrice();
    }
  }

  Future<void> _loadAppleStorePrice() async {
    try {
      final productId = AppleIapService.instance.resolveAttendanceProductId(
        billingInterval: widget.plan.billingInterval,
        durationMonths: widget.plan.durationMonths,
        orderPurpose: widget.orderPurpose,
        includeSafeZone: _includeSafeZone,
        purchasedSeats: widget.purchasedSeats,
      );
      final prod = await AppleIapService.instance.fetchProduct(productId);
      if (mounted && prod != null && prod.price.trim().isNotEmpty) {
        final isConsumableTopup = widget.orderPurpose == 'topup_seats';
        final qty = (isConsumableTopup && widget.purchasedSeats > 1)
            ? widget.purchasedSeats
            : 1;
        setState(() {
          _appleStorePrice =
              qty > 1 ? '${prod.price} × $qty' : prod.price;
          _appleStoreRawPrice = prod.rawPrice * qty;
          _appleStoreCurrency = prod.currencyCode;
        });
      }
    } catch (_) {}
  }

  Future<void> _proceedToPay() async {
    if (Platform.isIOS) {
      await _proceedWithAppleIap();
      return;
    }
    setState(() => _paying = true);
    try {
      final order = widget.orderPurpose == 'topup_seats'
          ? await AttendanceSubscriptionRepo.topupSeats(
              groupId: widget.groupId,
              additionalSeats: widget.purchasedSeats,
              subscriptionId: widget.subscriptionId,
              planId: widget.plan.id,
              couponCode: _couponController.text.trim(),
            )
          : widget.orderPurpose == 'renew_subscription' &&
                  widget.subscriptionId != null
              ? await AttendanceSubscriptionRepo.renewSubscription(
                  groupId: widget.groupId,
                  subscriptionId: widget.subscriptionId!,
                  planId: widget.plan.id,
                  purchasedSeats: widget.purchasedSeats,
                  couponCode: _couponController.text.trim(),
                  includeSafeZone: _includeSafeZone,
                )
              : await AttendanceSubscriptionRepo.createOrder(
                  groupId: widget.groupId,
                  planId: widget.plan.id,
                  purchasedSeats: widget.purchasedSeats,
                  couponCode: _couponController.text.trim(),
                  includeSafeZone: _includeSafeZone,
                );

      _pendingOrder = order;
      _razorpay.open({
        'key': order.razorpayKeyId,
        'order_id': order.razorpayOrderId,
        'amount': order.amountMinor,
        'currency': order.currency,
        'name': 'FG MANPOWER LLP',
        'description': '${widget.plan.name} (${widget.purchasedSeats} members)',
        'timeout': 300,
        'prefill': {
          'name': order.customerName,
          'email': order.customerEmail,
          'contact': order.customerContact,
        },
        'theme': {'color': '#4F46E5'},
      });
    } catch (e) {
      if (mounted) {
        setState(() => _paying = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: 'Payment Error',
          message: e,
        );
      }
    }
  }

  String _nowFormatted() =>
      appDateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

  bool _isPendingMessage(String? msg) {
    final lower = (msg ?? '').toLowerCase();
    return (lower.contains('pending') ||
            lower.contains('awaiting') ||
            lower.contains('processing')) &&
        !lower.contains('fail') &&
        !lower.contains('decline') &&
        !lower.contains('error') &&
        !lower.contains('rejected');
  }

  Future<void> _openSuccessFromSubscription(
    AttendancePaymentOrderModel pending,
    Map? subData, {
    String? razorpayPaymentId,
  }) async {
    final subId = (subData?['id'] as num?)?.toInt() ?? widget.subscriptionId;
    final expiresAt = subData?['expiresAt']?.toString() ?? '';
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WalkieTalkiePurchaseSuccessScreen(
          source: 'attendance',
          isTeam: true,
          planTitle: widget.plan.name,
          memberCount: widget.purchasedSeats,
          validTill: expiresAt,
          paymentId: razorpayPaymentId,
          orderId: pending.orderId,
          amountPaid: pending.pricing.finalAmount,
          paymentMethod: appL10n.walkiePlan_payMethodRazorpay,
          transactionTime: _nowFormatted(),
          currency: pending.currency,
          groupId: widget.groupId,
          subscriptionId: subId,
        ),
      ),
    );
    if (mounted) Navigator.pop(context, done == true);
  }

  Future<void> _openPendingScreen(
    AttendancePaymentOrderModel pending, {
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpaySignature,
  }) async {
    final result = await Navigator.of(context).push<dynamic>(
      MaterialPageRoute<dynamic>(
        builder: (_) => WalkieTalkiePaymentPendingScreen(
          source: 'attendance',
          isTeam: true,
          planTitle: widget.plan.name,
          durationName: widget.plan.billingInterval,
          memberCount: widget.purchasedSeats,
          amountPaid: pending.pricing.finalAmount,
          transactionTime: _nowFormatted(),
          orderId: pending.orderId,
          currency: pending.currency,
          attendancePaymentId: pending.paymentId,
          razorpayOrderId: razorpayOrderId ?? pending.razorpayOrderId,
          razorpayPaymentId: razorpayPaymentId,
          razorpaySignature: razorpaySignature,
          groupId: widget.groupId,
          subscriptionId: widget.subscriptionId,
        ),
      ),
    );
    if (!mounted) return;
    if (result == true) {
      Navigator.pop(context, true);
    } else if (result == 'retry') {
      _proceedToPay();
    }
  }

  Future<void> _openFailedScreen(
    AttendancePaymentOrderModel pending,
    String reason,
  ) async {
    final retry = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WalkieTalkiePaymentFailedScreen(
          source: 'attendance',
          isTeam: true,
          planTitle: widget.plan.name,
          durationName: widget.plan.billingInterval,
          memberCount: widget.purchasedSeats,
          amountPaid: pending.pricing.finalAmount,
          transactionTime: _nowFormatted(),
          errorMessage: reason,
          orderId: pending.orderId,
          currency: pending.currency,
        ),
      ),
    );
    if (retry == true && mounted) {
      _proceedToPay();
    }
  }

  Future<void> _restoreApplePurchases() async {
    if (!Platform.isIOS || _paying) return;
    setState(() => _paying = true);
    try {
      final restored = await AppleIapService.instance.restorePurchases();
      if (!mounted) return;
      setState(() => _paying = false);
      if (restored.isEmpty) {
        AttendanceFeedbackDialog.showWarning(
          context: context,
          title: 'Restore Purchases',
          message: 'No previous App Store purchases found.',
        );
      } else {
        await AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: 'Restore Purchases',
          message: 'Purchases restored successfully.',
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _paying = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: 'Restore Failed',
          message: e,
        );
      }
    }
  }

  Future<void> _proceedWithAppleIap() async {
    setState(() => _paying = true);
    try {
      final productId = AppleIapService.instance.resolveAttendanceProductId(
        billingInterval: widget.plan.billingInterval,
        durationMonths: widget.plan.durationMonths,
        orderPurpose: widget.orderPurpose,
        includeSafeZone: _includeSafeZone,
        purchasedSeats: widget.purchasedSeats,
      );
      final bool isConsumableTopup = widget.orderPurpose == 'topup_seats';
      final int qty =
          (isConsumableTopup && widget.purchasedSeats > 1)
              ? widget.purchasedSeats
              : 1;
      final res = await AppleIapService.instance.purchaseAndVerify(
        productId: productId,
        module: 'attendance',
        consumable: isConsumableTopup,
        quantity: qty,
        verifyPayload: {
          'planId': widget.plan.id,
          'groupId': widget.groupId,
          'purchasedSeats': widget.purchasedSeats,
          'subscriptionId': widget.subscriptionId,
          'orderPurpose': widget.orderPurpose,
          'includeSafeZone': _includeSafeZone,
        },
      );
      if (!mounted) return;
      setState(() => _paying = false);
      final subData = res['data']?['subscription'] as Map?;
      final subId = (subData?['id'] as num?)?.toInt() ?? widget.subscriptionId;
      final expiresAt = subData?['expiresAt']?.toString() ?? '';
      final txId = res['data']?['transactionId']?.toString() ?? '';
      final done = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WalkieTalkiePurchaseSuccessScreen(
            source: 'attendance',
            isTeam: true,
            planTitle: widget.plan.name,
            memberCount: widget.purchasedSeats,
            validTill: expiresAt,
            paymentId: txId,
            orderId: txId,
            amountPaid: _appleStoreRawPrice ??
                _summary?.pricing.finalAmount ??
                widget.plan.pricePerMember,
            paymentMethod: 'Apple In-App Purchase',
            transactionTime: _nowFormatted(),
            currency: _appleStoreCurrency ?? _summary?.currency ?? 'INR',
            groupId: widget.groupId,
            subscriptionId: subId,
          ),
        ),
      );
      if (mounted) Navigator.pop(context, done == true);
    } catch (e) {
      if (mounted) {
        setState(() => _paying = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: 'Purchase Failed',
          message: e,
        );
      }
    }
  }

  Future<void> _onRazorpaySuccess(PlatformPaymentSuccess response) async {
    final pending = _pendingOrder;
    if (pending == null) return;
    try {
      final res = await AttendanceSubscriptionRepo.verifyPayment(
        paymentId: pending.paymentId,
        razorpayOrderId: response.orderId ?? pending.razorpayOrderId,
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (!mounted) return;
      setState(() => _paying = false);
      final subData = (res['data'] as Map?)?['subscription'] as Map?;
      await _openSuccessFromSubscription(
        pending,
        subData,
        razorpayPaymentId: response.paymentId,
      );
    } catch (e) {
      // Real-time authoritative status check from Backend Razorpay API
      try {
        final rt = await AttendanceSubscriptionRepo.getPaymentStatus(
            pending.paymentId);
        if (!mounted) return;
        setState(() => _paying = false);
        final statusStr = (rt['status'] ?? '').toString().toLowerCase();
        if (statusStr == 'paid') {
          await _openSuccessFromSubscription(
            pending,
            rt['subscription'] as Map?,
            razorpayPaymentId: response.paymentId,
          );
          return;
        }
        if (statusStr == 'pending' ||
            statusStr == 'created' ||
            statusStr == 'processing' ||
            _isPendingMessage(e.toString())) {
          await _openPendingScreen(
            pending,
            razorpayOrderId: response.orderId ?? pending.razorpayOrderId,
            razorpayPaymentId: response.paymentId,
            razorpaySignature: response.signature,
          );
          return;
        }
        await _openFailedScreen(
          pending,
          (rt['failureReason'] ?? e.toString()).toString(),
        );
      } catch (_) {
        if (mounted) {
          setState(() => _paying = false);
          await _openPendingScreen(
            pending,
            razorpayOrderId: response.orderId ?? pending.razorpayOrderId,
            razorpayPaymentId: response.paymentId,
            razorpaySignature: response.signature,
          );
        }
      }
    }
  }

  Future<void> _onRazorpayError(PlatformPaymentFailure response) async {
    final pending = _pendingOrder;
    if (pending == null) {
      if (mounted) setState(() => _paying = false);
      return;
    }
    try {
      final rt = await AttendanceSubscriptionRepo.recordPaymentFailure(
        paymentId: pending.paymentId,
        errorCode: response.code?.toString(),
        errorDescription: response.message,
      );
      if (!mounted) return;
      setState(() => _paying = false);
      final statusStr = (rt['status'] ?? '').toString().toLowerCase();
      if (statusStr == 'paid') {
        await _openSuccessFromSubscription(
            pending, rt['subscription'] as Map?);
        return;
      }
      if (statusStr == 'pending' ||
          statusStr == 'processing' ||
          _isPendingMessage(response.message)) {
        await _openPendingScreen(pending);
        return;
      }
      await _openFailedScreen(
        pending,
        (rt['failureReason'] ??
                response.message ??
                'Payment cancelled or failed')
            .toString(),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _paying = false);
        if (_isPendingMessage(response.message)) {
          await _openPendingScreen(pending);
        } else {
          await _openFailedScreen(
            pending,
            response.message ?? 'Payment cancelled or failed',
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AttendanceOrderSummaryV2Body(
      loading: _loading,
      paying: _paying,
      plan: widget.plan,
      purchasedSeats: widget.purchasedSeats,
      summary: _summary,
      eligibleCoupons: _eligibleCoupons,
      includeSafeZone: _includeSafeZone,
      safeZoneCompulsory: widget.lockSafeZone && _includeSafeZone,
      onToggleSafeZone:
          (widget.orderPurpose == 'topup_seats' || widget.lockSafeZone)
              ? null
              : (val) {
                  setState(() => _includeSafeZone = val);
                  _loadSummary();
                  if (Platform.isIOS) _loadAppleStorePrice();
                },
      appleStorePrice: _appleStorePrice,
      couponController: _couponController,
      onApplyCoupon: _loadSummary,
      onSelectCoupon: _selectCoupon,
      onRemoveCoupon: _removeCoupon,
      onRestorePurchases: Platform.isIOS ? _restoreApplePurchases : null,
      onProceedToPay: _proceedToPay,
    );
  }
}
