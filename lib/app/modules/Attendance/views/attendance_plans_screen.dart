import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class AttendancePlansScreen extends StatefulWidget {
  const AttendancePlansScreen({super.key});

  @override
  State<AttendancePlansScreen> createState() => _AttendancePlansScreenState();
}

class _AttendancePlansScreenState extends State<AttendancePlansScreen>
    with SingleTickerProviderStateMixin {
  late Razorpay _razorpay;
  late TabController _tabController;
  final TextEditingController _couponController = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  String? _error;
  String _currency = 'INR';
  List<AttendancePlanModel> _plans = [];
  AttendancePlanModel? _selectedPlan;
  int _seats = 5;
  AttendanceOrderSummaryModel? _summary;
  AttendanceMyPlanModel? _myPlan;
  AttendancePaymentOrderModel? _pendingOrder;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _couponController.dispose();
    _razorpay.clear();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        AttendanceSubscriptionRepo.getPlans(),
        AttendanceSubscriptionRepo.getMyPlan(),
      ]);
      final plansRes =
          results[0] as ({String currency, List<AttendancePlanModel> plans});
      final myPlan = results[1] as AttendanceMyPlanModel;
      if (!mounted) return;
      setState(() {
        _currency = plansRes.currency;
        _plans = plansRes.plans;
        _myPlan = myPlan;
        if (_plans.isNotEmpty) {
          _selectedPlan = _plans.first;
          _seats = _clampSeats(_selectedPlan!, _seats);
        }
        _loading = false;
      });
      if (_selectedPlan != null) {
        await _refreshSummary();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  int _clampSeats(AttendancePlanModel plan, int current) {
    var s = current < plan.minMembers ? plan.minMembers : current;
    if (plan.maxMembers != null && s > plan.maxMembers!) {
      s = plan.maxMembers!;
    }
    return s;
  }

  Future<void> _refreshSummary() async {
    if (_selectedPlan == null) return;
    try {
      final summary = await AttendanceSubscriptionRepo.getOrderSummary(
        planId: _selectedPlan!.id,
        purchasedSeats: _seats,
        couponCode: _couponController.text.trim(),
      );
      if (mounted) {
        setState(() => _summary = summary);
      }
    } catch (e) {
      if (mounted) Fluttertoast.showToast(msg: e.toString());
    }
  }

  Future<void> _buySelectedPlan() async {
    if (_selectedPlan == null) return;
    setState(() => _busy = true);
    try {
      final order = await AttendanceSubscriptionRepo.createOrder(
        planId: _selectedPlan!.id,
        purchasedSeats: _seats,
        couponCode: _couponController.text.trim(),
      );
      _openRazorpay(order, '${_selectedPlan!.name} ($_seats members)');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  Future<void> _renewOwnedSubscription(
      AttendanceOwnedSubscriptionModel sub) async {
    setState(() => _busy = true);
    try {
      final order = await AttendanceSubscriptionRepo.renewSubscription(
        groupId: sub.groupId,
        subscriptionId: sub.id,
        planId: sub.planId,
        purchasedSeats: sub.purchasedSeats,
      );
      _openRazorpay(order, 'Renew ${sub.planName} (${sub.purchasedSeats} seats)');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
  }

  void _openRazorpay(AttendancePaymentOrderModel order, String description) {
    _pendingOrder = order;
    _razorpay.open({
      'key': order.razorpayKeyId,
      'order_id': order.razorpayOrderId,
      'amount': order.amountMinor,
      'currency': order.currency,
      'name': 'FG MANPOWER LLP',
      'description': description,
      'timeout': 300,
      'prefill': {
        'name': order.customerName,
        'email': order.customerEmail,
        'contact': order.customerContact,
      },
      'theme': {'color': '#4F46E5'},
    });
  }

  Future<void> _onRazorpaySuccess(PaymentSuccessResponse response) async {
    final pending = _pendingOrder;
    if (pending == null) return;
    try {
      await AttendanceSubscriptionRepo.verifyPayment(
        paymentId: pending.paymentId,
        razorpayOrderId: response.orderId ?? pending.razorpayOrderId,
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
      if (mounted) {
        setState(() => _busy = false);
        Fluttertoast.showToast(msg: 'Attendance subscription activated!');
        await _loadData();
        _tabController.animateTo(1);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        Fluttertoast.showToast(msg: 'Verification failed: $e');
      }
    }
  }

  void _onRazorpayError(PaymentFailureResponse response) {
    if (mounted) {
      setState(() => _busy = false);
      Fluttertoast.showToast(
        msg: response.message ?? 'Payment cancelled or failed',
      );
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'active':
        return const Color(0xFF16A34A);
      case 'expiring_soon':
        return const Color(0xFFD97706);
      case 'expired':
      case 'removed':
        return const Color(0xFFDC2626);
      default:
        return Colors.grey;
    }
  }

  String _statusLabel(String status, int daysRemaining) {
    switch (status) {
      case 'active':
        return 'Active • $daysRemaining days left';
      case 'expiring_soon':
        return 'Expiring Soon • $daysRemaining days left';
      case 'expired':
        return 'Expired';
      case 'removed':
        return 'Revoked by Admin';
      default:
        return status.toUpperCase();
    }
  }

  String _formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '-';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return iso;
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text('Attendance Plans & Pricing'),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Buy Plans'),
            Tab(text: 'My Plans & Seats'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        SizedBox(height: 12.h),
                        ElevatedButton(
                          onPressed: _loadData,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    _buildTopStatusBanner(),
                    Expanded(
                      child: TabBarView(
                        controller: _tabController,
                        children: [
                          _buildBuyPlansTab(),
                          _buildMyPlansTab(),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildTopStatusBanner() {
    final activeOwned = (_myPlan?.myOwnedSubscriptions ?? const [])
        .where((s) => s.status == 'active' || s.status == 'expiring_soon')
        .toList();
    final activeAssigned = (_myPlan?.myAssignedPlans ?? const [])
        .where((s) => s.status == 'active' || s.status == 'expiring_soon')
        .toList();
    final trialActive = _myPlan?.trialStatus == 'active';
    final trialDays = _myPlan?.trialDaysRemaining ?? 0;

    String title;
    String subtitle;
    List<Color> colors;

    if (activeOwned.isNotEmpty) {
      final s = activeOwned.first;
      title = '${s.planName} Active (${s.daysRemaining}d left)';
      subtitle =
          '${s.seatsUsed}/${s.purchasedSeats} seats assigned. Manage or renew in "My Plans & Seats".';
      colors = const [Color(0xFF15803D), Color(0xFF16A34A)];
    } else if (activeAssigned.isNotEmpty) {
      final a = activeAssigned.first;
      title = 'Assigned Plan Active (${a.daysRemaining}d left)';
      subtitle = 'Assigned by ${a.assignedByName} in ${a.groupName}.';
      colors = const [Color(0xFF0F766E), Color(0xFF14B8A6)];
    } else if (trialActive) {
      title = '7-Day Free Trial Active ($trialDays days left)';
      subtitle =
          'Create Attendance as Admin & mark Attendance as Member free during your trial.';
      colors = const [Color(0xFF4F46E5), Color(0xFF7C3AED)];
    } else {
      title = 'No Active Attendance Plan';
      subtitle =
          'Your 7-day trial ended. Choose a package below or ask your Group Admin for a seat.';
      colors = const [Color(0xFF475569), Color(0xFF334155)];
    }

    return Container(
      width: double.infinity,
      margin: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 4.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14.5.sp,
            ),
          ),
          SizedBox(height: 3.h),
          Text(
            subtitle,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontSize: 12.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildBuyPlansTab() {
    if (_plans.isEmpty) {
      return const Center(
        child: Text('No Attendance packages configured right now.'),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          _stepTitle('1', 'Select a Package ($_currency)'),
          SizedBox(height: 8.h),
          ..._plans.map((plan) {
            final isSelected = _selectedPlan?.id == plan.id;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPlan = plan;
                  _seats = _clampSeats(plan, _seats);
                });
                _refreshSummary();
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 10.h),
                padding: EdgeInsets.all(14.w),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFF5F3FF) : Colors.white,
                  borderRadius: BorderRadius.circular(14.r),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4F46E5)
                        : Colors.grey.shade200,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected
                          ? const Color(0xFF4F46E5)
                          : Colors.grey.shade400,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            plan.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14.5.sp,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            '${plan.billingInterval.toUpperCase()} (${plan.durationMonths}m) • ${plan.minMembers}–${plan.maxMembers?.toString() ?? '∞'} seats',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 11.5.sp,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${formatAttendanceCurrency(plan.pricePerMember, plan.currency)}\n/ member',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: const Color(0xFF4F46E5),
                        fontWeight: FontWeight.w700,
                        fontSize: 13.sp,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: 12.h),
          _stepTitle('2', 'Choose Member Seats'),
          SizedBox(height: 8.h),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Members to cover',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5.sp,
                        ),
                      ),
                      Text(
                        'Assign seats to any group members after purchase',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: (_selectedPlan != null &&
                          _seats > _selectedPlan!.minMembers)
                      ? () {
                          setState(() => _seats--);
                          _refreshSummary();
                        }
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$_seats',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16.sp,
                  ),
                ),
                IconButton(
                  onPressed: (_selectedPlan != null &&
                          (_selectedPlan!.maxMembers == null ||
                              _seats < _selectedPlan!.maxMembers!))
                      ? () {
                          setState(() => _seats++);
                          _refreshSummary();
                        }
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
          _stepTitle('3', 'Summary & Checkout'),
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Coupon code (optional)',
                    isDense: true,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              OutlinedButton(
                onPressed: _refreshSummary,
                child: const Text('Apply'),
              ),
            ],
          ),
          if (_summary != null) ...[
            SizedBox(height: 12.h),
            Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _priceRow(
                    'Subtotal ($_seats × ${formatAttendanceCurrency(_summary!.pricing.pricePerMember, _summary!.currency)})',
                    formatAttendanceCurrency(
                        _summary!.pricing.subtotal, _summary!.currency),
                  ),
                  if (_summary!.pricing.discountAmount > 0)
                    _priceRow(
                      'Coupon Discount',
                      '-${formatAttendanceCurrency(_summary!.pricing.discountAmount, _summary!.currency)}',
                    ),
                  _priceRow(
                    '${_summary!.pricing.taxName} (${_summary!.pricing.gstPercent.toStringAsFixed(0)}%)',
                    formatAttendanceCurrency(
                        _summary!.pricing.gstAmount, _summary!.currency),
                  ),
                  const Divider(),
                  _priceRow(
                    'Total Payable',
                    formatAttendanceCurrency(
                        _summary!.pricing.finalAmount, _summary!.currency),
                    bold: true,
                  ),
                ],
              ),
            ),
            SizedBox(height: 14.h),
            SizedBox(
              width: double.infinity,
              height: 48.h,
              child: ElevatedButton(
                onPressed: _busy ? null : _buySelectedPlan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  _busy
                      ? 'Processing...'
                      : 'Pay ${formatAttendanceCurrency(_summary!.pricing.finalAmount, _summary!.currency)} & Activate',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5.sp,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMyPlansTab() {
    final owned = _myPlan?.myOwnedSubscriptions ?? const [];
    final assigned = _myPlan?.myAssignedPlans ?? const [];

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Text(
            'Plans I Purchased (Admin)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5.sp),
          ),
          SizedBox(height: 8.h),
          if (owned.isEmpty)
            _emptyCard('You have not purchased any Attendance plan yet.')
          else
            ...owned.map(_buildOwnedSubCard),
          SizedBox(height: 16.h),
          Text(
            'Plans Assigned to Me (Member)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5.sp),
          ),
          SizedBox(height: 8.h),
          if (assigned.isEmpty)
            _emptyCard('No Group Admin has assigned you an Attendance seat yet.')
          else
            ...assigned.map(_buildAssignedSeatCard),
        ],
      ),
    );
  }

  Widget _stepTitle(String step, String title) {
    return Row(
      children: [
        CircleAvatar(
          radius: 11.r,
          backgroundColor: const Color(0xFF4F46E5),
          child: Text(
            step,
            style: TextStyle(
              color: Colors.white,
              fontSize: 11.sp,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
        ),
      ],
    );
  }

  Widget _emptyCard(String msg) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Text(
        msg,
        style: TextStyle(color: Colors.grey.shade600, fontSize: 12.5.sp),
      ),
    );
  }

  Widget _priceRow(String label, String value, {bool bold = false}) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 3.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.sp,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssignedSeatCard(AttendanceAssignedSeatModel seat) {
    final color = _statusColor(seat.status);
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${seat.planName} • ${seat.groupName}',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5.sp),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  _statusLabel(seat.status, seat.daysRemaining),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Assigned by ${seat.assignedByName} • Valid until ${_formatDate(seat.expiresAt)}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12.sp),
          ),
          if (seat.status == 'expired' || seat.status == 'removed') ...[
            SizedBox(height: 6.h),
            Text(
              seat.status == 'removed'
                  ? 'Access was revoked by the Group Admin.'
                  : 'Plan expired. Contact ${seat.assignedByName} to renew or buy your own plan in "Buy Plans".',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 11.5.sp,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOwnedSubCard(AttendanceOwnedSubscriptionModel sub) {
    final color = _statusColor(sub.status);
    final showRenew = sub.status == 'expired' || sub.status == 'expiring_soon';
    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${sub.planName} (${sub.groupName})',
                  style:
                      TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5.sp),
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Text(
                  _statusLabel(sub.status, sub.daysRemaining),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 11.sp,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            'Seats: ${sub.seatsUsed} / ${sub.purchasedSeats} assigned • Expires ${_formatDate(sub.expiresAt)}',
            style: TextStyle(color: Colors.grey.shade700, fontSize: 12.sp),
          ),
          if (showRenew) ...[
            SizedBox(height: 8.h),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : () => _renewOwnedSubscription(sub),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                ),
                child: Text(_busy ? 'Processing...' : 'Renew Plan'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
