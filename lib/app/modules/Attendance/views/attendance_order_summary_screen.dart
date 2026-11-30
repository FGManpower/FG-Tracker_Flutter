import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_payment_failed_screen.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_purchase_success_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class AttendanceOrderSummaryScreen extends StatefulWidget {
  final AttendancePlanModel plan;
  final int purchasedSeats;
  final int? groupId;
  final int? subscriptionId;
  final String orderPurpose;

  const AttendanceOrderSummaryScreen({
    super.key,
    required this.plan,
    required this.purchasedSeats,
    this.groupId,
    this.subscriptionId,
    this.orderPurpose = 'new_subscription',
  });

  @override
  State<AttendanceOrderSummaryScreen> createState() =>
      _AttendanceOrderSummaryScreenState();
}

class _AttendanceOrderSummaryScreenState
    extends State<AttendanceOrderSummaryScreen> {
  late Razorpay _razorpay;
  final TextEditingController _couponController = TextEditingController();

  bool _loading = true;
  bool _paying = false;
  AttendanceOrderSummaryModel? _summary;
  AttendancePaymentOrderModel? _pendingOrder;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);
    _loadSummary();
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
      final summary = await AttendanceSubscriptionRepo.getOrderSummary(
        planId: widget.plan.id,
        purchasedSeats: widget.purchasedSeats,
        couponCode: _couponController.text.trim(),
        orderPurpose: widget.orderPurpose,
      );
      if (mounted) {
        setState(() {
          _summary = summary;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  Future<void> _proceedToPay() async {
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
                )
              : await AttendanceSubscriptionRepo.createOrder(
                  groupId: widget.groupId,
                  planId: widget.plan.id,
                  purchasedSeats: widget.purchasedSeats,
                  couponCode: _couponController.text.trim(),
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
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  Future<void> _openSuccessFromSubscription(
    AttendancePaymentOrderModel pending,
    Map? subData,
  ) async {
    final subId = (subData?['id'] as num?)?.toInt() ?? widget.subscriptionId;
    final expiresAt = subData?['expiresAt']?.toString();
    final done = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendancePurchaseSuccessScreen(
          planName: widget.plan.name,
          purchasedSeats: widget.purchasedSeats,
          amountPaid: pending.pricing.finalAmount,
          currency: pending.currency,
          orderId: pending.orderId,
          validTill: expiresAt,
          groupId: widget.groupId,
          subscriptionId: subId,
        ),
      ),
    );
    if (mounted) Navigator.pop(context, done == true);
  }

  Future<void> _openFailedScreen(
    AttendancePaymentOrderModel pending,
    String reason,
  ) async {
    final retry = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AttendancePaymentFailedScreen(
          planName: widget.plan.name,
          amount: pending.pricing.finalAmount,
          currency: pending.currency,
          orderId: pending.orderId,
          reason: reason,
        ),
      ),
    );
    if (retry == true && mounted) {
      _proceedToPay();
    }
  }

  Future<void> _onRazorpaySuccess(PaymentSuccessResponse response) async {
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
      await _openSuccessFromSubscription(pending, subData);
    } catch (e) {
      // Real-time authoritative status check from Backend Razorpay API
      try {
        final rt = await AttendanceSubscriptionRepo.getPaymentStatus(
            pending.paymentId);
        if (!mounted) return;
        setState(() => _paying = false);
        if (rt['status'] == 'paid') {
          await _openSuccessFromSubscription(
              pending, rt['subscription'] as Map?);
          return;
        }
        await _openFailedScreen(
          pending,
          (rt['failureReason'] ?? e.toString()).toString(),
        );
      } catch (_) {
        if (mounted) {
          setState(() => _paying = false);
          await _openFailedScreen(pending, e.toString());
        }
      }
    }
  }

  Future<void> _onRazorpayError(PaymentFailureResponse response) async {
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
      if (rt['status'] == 'paid') {
        await _openSuccessFromSubscription(
            pending, rt['subscription'] as Map?);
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
        await _openFailedScreen(
          pending,
          response.message ?? 'Payment cancelled or failed',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      appBar: AppBar(
        title: const Text('Order Summary'),
        backgroundColor: AppColors.primaryDarkblue,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading || _summary == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.all(16.w),
                    children: [
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.textbordercolor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.plan.name,
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.w800,
                                color: AppColors.authTextNavy,
                              ),
                            ),
                            SizedBox(height: 4.h),
                            Text(
                              '${widget.plan.billingInterval.toUpperCase()} (${widget.plan.durationMonths} months) • ${widget.purchasedSeats} member seats',
                              style: TextStyle(
                                fontSize: 12.5.sp,
                                color: AppColors.primarySecondaryElementText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Container(
                        padding: EdgeInsets.all(14.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.textbordercolor),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _couponController,
                                textCapitalization:
                                    TextCapitalization.characters,
                                decoration: const InputDecoration(
                                  hintText: 'Enter promo / coupon code',
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            ElevatedButton(
                              onPressed: _loadSummary,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primaryDarkblue,
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Apply'),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 14.h),
                      Container(
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16.r),
                          border: Border.all(color: AppColors.textbordercolor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Price Breakdown',
                              style: TextStyle(
                                fontSize: 14.5.sp,
                                fontWeight: FontWeight.w700,
                                color: AppColors.authTextNavy,
                              ),
                            ),
                            SizedBox(height: 10.h),
                            _row(
                              'Subtotal (${widget.purchasedSeats} × ${formatAttendanceCurrency(_summary!.pricing.pricePerMember, _summary!.currency)})',
                              formatAttendanceCurrency(
                                  _summary!.pricing.subtotal,
                                  _summary!.currency),
                            ),
                            if (_summary!.pricing.discountAmount > 0)
                              _row(
                                'Coupon Discount',
                                '-${formatAttendanceCurrency(_summary!.pricing.discountAmount, _summary!.currency)}',
                              ),
                            _row(
                              '${_summary!.pricing.taxName} (${_summary!.pricing.gstPercent.toStringAsFixed(0)}%)',
                              formatAttendanceCurrency(
                                  _summary!.pricing.gstAmount,
                                  _summary!.currency),
                            ),
                            const Divider(height: 20),
                            _row(
                              'Total Payable',
                              formatAttendanceCurrency(
                                  _summary!.pricing.finalAmount,
                                  _summary!.currency),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.all(16.w),
                  color: Colors.white,
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      width: double.infinity,
                      height: 48.h,
                      child: ElevatedButton(
                        onPressed: _paying ? null : _proceedToPay,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryDarkblue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        child: Text(
                          _paying
                              ? 'Processing...'
                              : 'Proceed to Pay ${formatAttendanceCurrency(_summary!.pricing.finalAmount, _summary!.currency)}',
                          style: TextStyle(
                            fontSize: 14.5.sp,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _row(String k, String v, {bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            k,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
              color: bold
                  ? AppColors.authTextNavy
                  : AppColors.primarySecondaryElementText,
            ),
          ),
          Text(
            v,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: AppColors.authTextNavy,
            ),
          ),
        ],
      ),
    );
  }
}
