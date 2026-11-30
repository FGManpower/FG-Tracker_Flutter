import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/views/attendance_subscription_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class AttendancePlansScreen extends StatefulWidget {
  const AttendancePlansScreen({super.key});

  @override
  State<AttendancePlansScreen> createState() => _AttendancePlansScreenState();
}

class _AttendancePlansScreenState extends State<AttendancePlansScreen> {
  late Razorpay _razorpay;
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String _currency = 'INR';
  List<AttendancePlanModel> _plans = [];
  AttendanceMyPlanModel? _myPlan;
  AttendancePaymentOrderModel? _pendingOrder;
  int _previewMembers = 10;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onRazorpaySuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _onRazorpayError);
    _loadData();
  }

  @override
  void dispose() {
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
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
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
      _pendingOrder = order;
      _razorpay.open({
        'key': order.razorpayKeyId,
        'order_id': order.razorpayOrderId,
        'amount': order.amountMinor,
        'currency': order.currency,
        'name': 'FG MANPOWER LLP',
        'description': 'Renew ${sub.planName} (${sub.purchasedSeats} seats)',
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
        setState(() => _busy = false);
        Fluttertoast.showToast(msg: e.toString());
      }
    }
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
        Fluttertoast.showToast(msg: 'Attendance subscription renewed!');
        _loadData();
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
    final isInr = _currency.toUpperCase() == 'INR';
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: const Text('Attendance Plans & Pricing'),
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        elevation: 0,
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
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView(
                    padding: EdgeInsets.all(16.w),
                    children: [
                      _buildTrialBanner(),
                      if ((_myPlan?.myAssignedPlans.isNotEmpty ?? false)) ...[
                        SizedBox(height: 14.h),
                        Text(
                          'My Assigned Attendance Plans',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        ..._myPlan!.myAssignedPlans.map(_buildAssignedSeatCard),
                      ],
                      if ((_myPlan?.myOwnedSubscriptions.isNotEmpty ??
                          false)) ...[
                        SizedBox(height: 14.h),
                        Text(
                          'My Purchased Subscriptions',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15.sp,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        ..._myPlan!.myOwnedSubscriptions
                            .map(_buildOwnedSubCard),
                      ],
                      SizedBox(height: 16.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Available Packages ($_currency)',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15.sp,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () async {
                              final bought =
                                  await showAttendanceSubscriptionSheet(
                                context: context,
                                groupId: null,
                              );
                              if (bought == true) _loadData();
                            },
                            icon: const Icon(Icons.shopping_cart_checkout,
                                size: 18),
                            label: const Text('Buy Plan'),
                          ),
                        ],
                      ),
                      SizedBox(height: 8.h),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 14.w, vertical: 8.h),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Estimate for members:',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.sp,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _previewMembers > 1
                                  ? () => setState(() => _previewMembers--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                            ),
                            Text(
                              '$_previewMembers',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.sp,
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  setState(() => _previewMembers++),
                              icon: const Icon(Icons.add_circle_outline),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 12.h),
                      if (_plans.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                                'No Attendance packages configured right now.'),
                          ),
                        )
                      else
                        ..._plans.map((plan) {
                          final subtotal =
                              plan.pricePerMember * _previewMembers;
                          return Container(
                            margin: EdgeInsets.only(bottom: 12.h),
                            padding: EdgeInsets.all(14.w),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14.r),
                              border: Border.all(color: Colors.grey.shade200),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        plan.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 15.sp,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                          horizontal: 8.w, vertical: 3.h),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFEEF2FF),
                                        borderRadius:
                                            BorderRadius.circular(8.r),
                                      ),
                                      child: Text(
                                        '${plan.billingInterval.toUpperCase()} (${plan.durationMonths}m)',
                                        style: TextStyle(
                                          color: const Color(0xFF4F46E5),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 11.sp,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (plan.description != null &&
                                    plan.description!.isNotEmpty) ...[
                                  SizedBox(height: 4.h),
                                  Text(
                                    plan.description!,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ],
                                SizedBox(height: 10.h),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${formatAttendanceCurrency(plan.pricePerMember, plan.currency)} / member',
                                      style: TextStyle(
                                        color: const Color(0xFF4F46E5),
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15.sp,
                                      ),
                                    ),
                                    Text(
                                      'Est. $_previewMembers seats: ${formatAttendanceCurrency(subtotal, plan.currency)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.sp,
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 6.h),
                                Text(
                                  'Seats: ${plan.minMembers}–${plan.maxMembers?.toString() ?? 'Unlimited'} • ${isInr ? '+18% GST' : '0% Export GST'} • Coupons supported',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 11.sp,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }

  Widget _buildTrialBanner() {
    final trialActive = _myPlan?.trialStatus == 'active';
    final days = _myPlan?.trialDaysRemaining ?? 0;
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: trialActive
              ? const [Color(0xFF4F46E5), Color(0xFF7C3AED)]
              : const [Color(0xFF475569), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trialActive
                ? '7-Day Free Trial Active ($days days left)'
                : 'Group Attendance Subscription',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 15.sp,
            ),
          ),
          SizedBox(height: 4.h),
          Text(
            trialActive
                ? 'You can create Attendance as Admin and mark Attendance as a member during your 7-day trial.'
                : 'Your 7-day trial has ended. Buy a member-wise plan or get assigned a seat by your Group Admin.',
            style: TextStyle(color: Colors.white70, fontSize: 12.sp),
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
            SizedBox(height: 8.h),
            Text(
              seat.status == 'removed'
                  ? 'Your seat was revoked by the Group Admin.'
                  : 'Plan expired. Contact ${seat.assignedByName} to renew or buy your own plan.',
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
