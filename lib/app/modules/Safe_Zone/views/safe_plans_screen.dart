import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/app/modules/Safe_Zone/models/safe_module_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class SafePlansScreen extends StatefulWidget {
  final String initialFeatureType; // 'safe_zone' | 'safe_route'

  const SafePlansScreen({
    super.key,
    this.initialFeatureType = 'safe_zone',
  });

  @override
  State<SafePlansScreen> createState() => _SafePlansScreenState();
}

class _SafePlansScreenState extends State<SafePlansScreen> {
  late String _featureType;
  String _planType = 'single';
  int _seats = 2;
  bool _isLoading = true;
  bool _isPaying = false;
  List<SafePlanModel> _plans = [];
  String? _error;

  late Razorpay _razorpay;

  @override
  void initState() {
    super.initState();
    _featureType = widget.initialFeatureType;
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (_) {});
    _loadPlans();
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await SafeModuleRepo.getPlans(
        featureType: _featureType,
        planType: _planType,
      );
      if (!mounted) return;
      setState(() {
        _plans = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startFreeTrial() async {
    try {
      await SafeModuleRepo.startTrial(featureType: _featureType);
      Get.snackbar('Trial Started', '7-day free trial activated for $_featureType.');
      if (Get.isRegistered<SafetyDashboardController>()) {
        Get.find<SafetyDashboardController>().loadDashboardData();
      }
    } catch (e) {
      Get.snackbar('Free Trial', e.toString());
    }
  }

  Future<void> _checkoutPlan(SafePlanModel plan) async {
    if (_isPaying) return;
    setState(() => _isPaying = true);
    try {
      final orderData = await SafeModuleRepo.createOrder(
        planId: plan.id,
        purchasedSeats: plan.planType == 'single' ? 1 : _seats,
      );
      final keyId = (orderData['keyId'] ?? '').toString();
      final orderId = (orderData['orderId'] ?? '').toString();
      final amount = (orderData['amount'] as num?)?.toInt() ?? 0;
      final currency = (orderData['currency'] ?? plan.currency).toString();

      _razorpay.open({
        'key': keyId,
        'amount': amount,
        'currency': currency,
        'order_id': orderId,
        'name': 'FG Tracker',
        'description': plan.name,
      });
    } catch (e) {
      setState(() => _isPaying = false);
      Get.snackbar('Checkout Error', e.toString());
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
      Get.snackbar('Subscription Active', 'Your Safe Zone / Safe Route plan is now active.');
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
    return Scaffold(
      backgroundColor: SafeColors.bg,
      appBar: const SafeAppBar(
        title: 'Safe Plans & Pricing',
        subtitle: 'Choose Single or Group monitoring plan',
      ),
      body: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          children: [
            _buildFeatureToggle(),
            SizedBox(height: 12.h),
            _buildPlanTypeToggle(),
            if (_planType == 'group') ...[
              SizedBox(height: 12.h),
              _buildSeatSelector(),
            ],
            SizedBox(height: 14.h),
            _buildTrialBanner(),
            SizedBox(height: 14.h),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.red, fontSize: 13.sp),
                          ),
                        )
                      : _plans.isEmpty
                          ? Center(
                              child: Text(
                                'No plans available for this selection.',
                                style: TextStyle(color: Colors.grey.shade600, fontSize: 13.sp),
                              ),
                            )
                          : ListView.separated(
                              itemCount: _plans.length,
                              separatorBuilder: (_, __) => SizedBox(height: 12.h),
                              itemBuilder: (_, idx) => _buildPlanCard(_plans[idx]),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureToggle() {
    return Row(
      children: [
        Expanded(
          child: _segmentChip(
            label: 'Safe Zone',
            selected: _featureType == 'safe_zone',
            onTap: () {
              if (_featureType != 'safe_zone') {
                setState(() => _featureType = 'safe_zone');
                _loadPlans();
              }
            },
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: _segmentChip(
            label: 'Safe Route',
            selected: _featureType == 'safe_route',
            onTap: () {
              if (_featureType != 'safe_route') {
                setState(() => _featureType = 'safe_route');
                _loadPlans();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildPlanTypeToggle() {
    return Row(
      children: [
        Expanded(
          child: _segmentChip(
            label: 'Single User',
            selected: _planType == 'single',
            onTap: () {
              if (_planType != 'single') {
                setState(() => _planType = 'single');
                _loadPlans();
              }
            },
          ),
        ),
        SizedBox(width: 10.w),
        Expanded(
          child: _segmentChip(
            label: 'Group Plan',
            selected: _planType == 'group',
            onTap: () {
              if (_planType != 'group') {
                setState(() => _planType = 'group');
                _loadPlans();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _segmentChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 11.h),
        decoration: BoxDecoration(
          color: selected ? SafeColors.primary : Colors.white,
          borderRadius: BorderRadius.circular(12.r),
          border: Border.all(
            color: selected ? SafeColors.primary : SafeColors.border,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w600,
              fontSize: 13.sp,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSeatSelector() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: SafeColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Group Members (Seats)',
            style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              IconButton(
                onPressed: _seats > 2 ? () => setState(() => _seats--) : null,
                icon: const Icon(Icons.remove_circle_outline),
              ),
              Text(
                '$_seats',
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
              ),
              IconButton(
                onPressed: () => setState(() => _seats++),
                icon: const Icon(Icons.add_circle_outline),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTrialBanner() {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE9FE),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          const Icon(Icons.verified_outlined, color: SafeColors.primary),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              'Try ${_featureType == 'safe_zone' ? 'Safe Zone' : 'Safe Route'} free for 7 days',
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
            ),
          ),
          TextButton(
            onPressed: _startFreeTrial,
            child: const Text('Start Trial'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanCard(SafePlanModel plan) {
    final seats = plan.planType == 'single' ? 1 : _seats;
    final total = (plan.pricePerMember * seats).toStringAsFixed(2);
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  plan.name,
                  style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${plan.currency} $total',
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: SafeColors.primary,
                ),
              ),
            ],
          ),
          if (plan.description != null) ...[
            SizedBox(height: 6.h),
            Text(
              plan.description!,
              style: TextStyle(fontSize: 12.sp, color: Colors.grey.shade600),
            ),
          ],
          SizedBox(height: 10.h),
          Wrap(
            spacing: 6.w,
            runSpacing: 6.h,
            children: plan.features
                .map(
                  (f) => Chip(
                    label: Text(f, style: TextStyle(fontSize: 11.sp)),
                    backgroundColor: SafeColors.searchBg,
                  ),
                )
                .toList(),
          ),
          SizedBox(height: 12.h),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isPaying ? null : () => _checkoutPlan(plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: SafeColors.primary,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 12.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(_isPaying ? 'Processing...' : 'Buy Now'),
            ),
          ),
        ],
      ),
    );
  }
}
