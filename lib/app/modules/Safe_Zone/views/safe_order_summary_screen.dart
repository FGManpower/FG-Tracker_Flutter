import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class SafeOrderSummaryScreen extends StatefulWidget {
  final SafePlanModel plan;
  final int initialSeats;
  final int? groupId;

  const SafeOrderSummaryScreen({
    super.key,
    required this.plan,
    this.initialSeats = 1,
    this.groupId,
  });

  @override
  State<SafeOrderSummaryScreen> createState() => _SafeOrderSummaryScreenState();
}

class _SafeOrderSummaryScreenState extends State<SafeOrderSummaryScreen> {
  late int _seats;
  final TextEditingController _couponController = TextEditingController();
  String? _appliedCoupon;
  SafeOrderSummaryModel? _summary;
  bool _isLoading = true;
  bool _isPaying = false;
  String? _couponError;

  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _seats = widget.plan.planType == 'single'
        ? 1
        : widget.initialSeats.clamp(widget.plan.minMembers, widget.plan.maxMembers ?? 100);
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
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
      final res = await SafeModuleRepo.getOrderSummary(
        planId: widget.plan.id,
        purchasedSeats: _seats,
        couponCode: couponOverride ?? _appliedCoupon,
      );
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
          Get.snackbar('Order Summary', e.toString());
        }
      });
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _couponError = 'Please enter a coupon code');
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
      final amount = (orderData['amount'] as num?)?.toInt() ?? 0;
      final currency = (orderData['currency'] ?? widget.plan.currency).toString();

      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'order_id': orderId,
        'name': 'FG Tracker',
        'description': widget.plan.name,
      });
    } catch (e) {
      if (mounted) setState(() => _isPaying = false);
      Get.snackbar('Payment Error', e.toString());
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    try {
      await SafeModuleRepo.verifyPayment(
        razorpayOrderId: response.orderId ?? '',
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      Get.snackbar('Payment Successful', '${widget.plan.name} is now active.');
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      Get.snackbar('Verification Failed', e.toString());
    } finally {
      if (mounted) setState(() => _isPaying = false);
    }
  }

  void _onPaymentError(PaymentFailureResponse response) {
    if (mounted) setState(() => _isPaying = false);
    Get.snackbar('Payment Cancelled', response.message ?? 'Payment failed');
  }

  @override
  Widget build(BuildContext context) {
    final s = _summary;
    final cur = s?.currency ?? widget.plan.currency;

    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: const SafeAppBar(
        title: 'Order Summary',
        subtitle: 'Apply coupon & review GST before payment',
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildPlanHeaderCard(),
            if (widget.plan.planType == 'group') ...[
              SizedBox(height: 14.h),
              _buildSeatSelector(),
            ],
            SizedBox(height: 14.h),
            _buildCouponCard(),
            SizedBox(height: 14.h),
            _buildPriceBreakdownCard(s, cur),
            SizedBox(height: 22.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_isLoading || _isPaying || s == null) ? null : _proceedToPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SafeColors.primary,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14.h),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.r)),
                ),
                child: Text(
                  _isPaying
                      ? 'Opening Payment...'
                      : s != null
                          ? 'Proceed to Pay ($cur ${s.finalAmount.toStringAsFixed(2)})'
                          : 'Loading...',
                  style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanHeaderCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  '${widget.plan.featureType == 'safe_zone' ? 'SAFE ZONE' : 'SAFE ROUTE'} • ${widget.plan.planType.toUpperCase()}',
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontWeight: FontWeight.bold,
                    color: SafeColors.primary,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(widget.plan.name, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold)),
          if (widget.plan.description != null) ...[
            SizedBox(height: 4.h),
            Text(widget.plan.description!, style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600)),
          ],
        ],
      ),
    );
  }

  Widget _buildSeatSelector() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Group Members (Seats)', style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600)),
          Row(
            children: [
              IconButton(
                onPressed: _seats > widget.plan.minMembers
                    ? () {
                        setState(() => _seats--);
                        _fetchSummary();
                      }
                    : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text('$_seats', style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold)),
              IconButton(
                onPressed: (widget.plan.maxMembers == null || _seats < widget.plan.maxMembers!)
                    ? () {
                        setState(() => _seats++);
                        _fetchSummary();
                      }
                    : null,
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCouponCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Coupon Code', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 10.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  enabled: _appliedCoupon == null,
                  decoration: InputDecoration(
                    hintText: 'Enter promo / coupon code',
                    filled: true,
                    fillColor: SafeColors.searchBg,
                    contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              if (_appliedCoupon == null)
                ElevatedButton(
                  onPressed: _isLoading ? null : _applyCoupon,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SafeColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10.r)),
                  ),
                  child: const Text('Apply'),
                )
              else
                TextButton(
                  onPressed: _removeCoupon,
                  child: const Text('Remove', style: TextStyle(color: Colors.red)),
                ),
            ],
          ),
          if (_appliedCoupon != null) ...[
            SizedBox(height: 6.h),
            Text(
              'Coupon $_appliedCoupon applied!',
              style: TextStyle(fontSize: 12.sp, color: Colors.green.shade700, fontWeight: FontWeight.w600),
            ),
          ],
          if (_couponError != null) ...[
            SizedBox(height: 6.h),
            Text(_couponError!, style: TextStyle(fontSize: 12.sp, color: Colors.red)),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceBreakdownCard(SafeOrderSummaryModel? s, String cur) {
    if (_isLoading && s == null) {
      return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
    }
    if (s == null) return const SizedBox.shrink();

    Widget row(String label, String val, {bool bold = false, Color? valColor}) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 5.h),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: bold ? 15.sp : 13.sp,
                fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                color: bold ? Colors.black87 : Colors.grey.shade700,
              ),
            ),
            Text(
              val,
              style: TextStyle(
                fontSize: bold ? 16.sp : 13.sp,
                fontWeight: bold ? FontWeight.bold : FontWeight.w600,
                color: valColor ?? (bold ? SafeColors.primary : Colors.black87),
              ),
            ),
          ],
        ),
      );
    }

    final isSingle = s.plan.planType == 'single';
    final unitPrice = s.plan.pricePerMember > 0
        ? s.plan.pricePerMember
        : (s.purchasedSeats > 0 ? (s.subtotal / s.purchasedSeats) : s.subtotal);
    final taxableAmount = (s.subtotal - s.discountAmount).clamp(0.0, double.infinity);

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Price Summary', style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.bold)),
          SizedBox(height: 8.h),
          row(
            isSingle ? 'Single User Plan Price' : 'Price per Member',
            '$cur ${unitPrice.toStringAsFixed(2)}',
          ),
          row(
            isSingle ? 'Monitored Users' : 'Selected Members',
            isSingle ? '1 User' : '${s.purchasedSeats} Members',
          ),
          row(
            isSingle
                ? 'Subtotal (1 User)'
                : 'Subtotal (${s.purchasedSeats} × $cur ${unitPrice.toStringAsFixed(2)})',
            '$cur ${s.subtotal.toStringAsFixed(2)}',
          ),
          if (s.discountAmount > 0) ...[
            row('Coupon Discount', '- $cur ${s.discountAmount.toStringAsFixed(2)}', valColor: Colors.green.shade700),
            row('Amount After Discount', '$cur ${taxableAmount.toStringAsFixed(2)}'),
          ],
          row('GST (${s.gstPercent.toStringAsFixed(0)}%)', '$cur ${s.gstAmount.toStringAsFixed(2)}'),
          const Divider(),
          row('Total Payable', '$cur ${s.finalAmount.toStringAsFixed(2)}', bold: true),
        ],
      ),
    );
  }
}
