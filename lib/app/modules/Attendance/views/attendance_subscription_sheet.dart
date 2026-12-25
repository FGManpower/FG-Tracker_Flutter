import 'dart:io';
import 'package:fgtracker/app/Data/Repositories/attendance_subscription_repo.dart';
import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/starter_checkout_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Attendance/widgets/attendance_feedback_dialog.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/walkie_talkie_payment_failed_screen.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:skeletonizer/skeletonizer.dart';

Future<bool?> showAttendanceSubscriptionSheet({
  required BuildContext context,
  int? groupId,
  List<dynamic>? groupMembers,
  AttendanceSubscriptionStatusModel? initialStatus,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => AttendanceSubscriptionSheet(
      groupId: groupId,
      groupMembers: groupMembers,
      initialStatus: initialStatus,
    ),
  );
}

class AttendanceSubscriptionSheet extends StatefulWidget {
  final int? groupId;
  final List<dynamic>? groupMembers;
  final AttendanceSubscriptionStatusModel? initialStatus;

  const AttendanceSubscriptionSheet({
    super.key,
    this.groupId,
    this.groupMembers,
    this.initialStatus,
  });

  @override
  State<AttendanceSubscriptionSheet> createState() =>
      _AttendanceSubscriptionSheetState();
}

class _AttendanceSubscriptionSheetState
    extends State<AttendanceSubscriptionSheet> {
  late final PlatformRazorpayGateway _razorpay;
  final TextEditingController _couponController = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  String? _error;

  AttendanceSubscriptionStatusModel? _status;
  String _currency = 'INR';
  List<AttendancePlanModel> _plans = [];
  AttendancePlanModel? _selectedPlan;
  int _seats = 1;
  AttendanceOrderSummaryModel? _summary;
  AttendancePaymentOrderModel? _pendingOrder;

  // Seat management state
  late Set<int> _assignedIds;
  int _topupSeats = 1;

  @override
  void initState() {
    super.initState();
    _assignedIds =
        Set<int>.from(widget.initialStatus?.assignedMemberIds ?? const []);
    _razorpay = createPlatformRazorpayGateway();
    _razorpay.init(
      onSuccess: _onRazorpaySuccess,
      onError: _onRazorpayError,
    );
    _loadData();
  }

  @override
  void dispose() {
    _razorpay.clear();
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      AttendanceSubscriptionStatusModel? status = widget.initialStatus;
      if (status == null && widget.groupId != null) {
        status = await AttendanceSubscriptionRepo.getSubscriptionStatus(
            widget.groupId!);
      }
      final plansRes = await AttendanceSubscriptionRepo.getPlans();
      var loadedPlans = plansRes.plans;
      var loadedCurrency = plansRes.currency;

      if (Platform.isIOS && loadedPlans.isNotEmpty) {
        final idByPlanId = <int, String>{};
        for (final p in loadedPlans) {
          idByPlanId[p.id] = AppleIapService.instance.resolveAttendanceProductId(
            billingInterval: p.billingInterval,
            durationMonths: p.durationMonths,
            includeSafeZone: p.safeZoneAddonEnabled,
          );
        }
        final storeProducts =
            await AppleIapService.instance.fetchProducts(idByPlanId.values.toSet());
        if (storeProducts.isNotEmpty) {
          loadedPlans = loadedPlans.map((p) {
            final prod = storeProducts[idByPlanId[p.id]];
            if (prod == null) return p;
            if (prod.currencyCode.isNotEmpty) loadedCurrency = prod.currencyCode;
            return p.copyWithPrice(
              pricePerMember: prod.rawPrice,
              currency: prod.currencyCode.isNotEmpty ? prod.currencyCode : p.currency,
            );
          }).toList();
        }
      }

      if (!mounted) return;
      setState(() {
        _status = status;
        _assignedIds = Set<int>.from(status?.assignedMemberIds ?? const []);
        _currency = loadedCurrency;
        _plans = loadedPlans;
        if (_plans.isNotEmpty) {
          _selectedPlan = _plans.first;
          final minM = _selectedPlan!.minMembers;
          final maxM = _selectedPlan!.maxMembers;
          var initialSeats =
              (status?.groupMemberCount ?? 0) > 0 ? status!.groupMemberCount : 1;
          if (initialSeats < minM) initialSeats = minM;
          if (maxM != null && initialSeats > maxM) initialSeats = maxM;
          _seats = initialSeats;
        }
        _loading = false;
      });
      if (_selectedPlan != null && status?.hasActiveSubscription != true) {
        await _refreshSummary();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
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
      if (mounted) {
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_failedToLoadSummary,
          message: e,
        );
      }
    }
  }

  Future<void> _startFreeTrial() async {
    if (widget.groupId == null) return;
    setState(() => _busy = true);
    try {
      await AttendanceSubscriptionRepo.startTrial(widget.groupId!);
      if (mounted) {
        await AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: context.l10n.att_trialActivated,
          message: context.l10n.att_trialActivatedMessage,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_couldNotStartTrial,
          message: e,
        );
      }
    }
  }

  Future<void> _startCheckout({bool isTopup = false, bool isRenew = false}) async {
    if (Platform.isIOS) {
      setState(() => _busy = true);
      try {
        final plan = _selectedPlan;
        final seats = isTopup ? _topupSeats : (isRenew ? (_status?.purchasedSeats ?? _seats) : _seats);
        final purpose = isTopup ? 'topup_seats' : (isRenew ? 'renew_subscription' : 'new_subscription');
        final productId = AppleIapService.instance.resolveAttendanceProductId(
          billingInterval: plan?.billingInterval ?? 'monthly',
          durationMonths: plan?.durationMonths ?? 1,
          orderPurpose: purpose,
          purchasedSeats: seats,
        );
        await AppleIapService.instance.purchaseAndVerify(
          productId: productId,
          module: 'attendance',
          consumable: isTopup,
          quantity: 1,
          verifyPayload: {
            'planId': _status?.planId ?? plan?.id,
            'groupId': widget.groupId,
            'purchasedSeats': seats,
            'subscriptionId': _status?.subscriptionId,
            'orderPurpose': purpose,
          },
        );
        if (mounted) {
          setState(() => _busy = false);
          await AttendanceFeedbackDialog.showSuccess(
            context: context,
            title: context.l10n.att_subscriptionActivated,
            message: context.l10n.att_subscriptionActivatedMessage,
          );
          await _loadData();
        }
      } catch (e) {
        if (mounted) {
          setState(() => _busy = false);
          final plan = _selectedPlan;
          final seats = isTopup
              ? _topupSeats
              : (isRenew ? (_status?.purchasedSeats ?? _seats) : _seats);
          final amountPaid = (plan?.pricePerMember ?? 0) * seats;
          final retry = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => WalkieTalkiePaymentFailedScreen(
                source: 'attendance',
                isTeam: true,
                planTitle: plan?.name ?? 'Attendance Plan',
                durationName: plan?.billingInterval ?? 'monthly',
                memberCount: seats,
                amountPaid: amountPaid,
                currency: _currency,
                transactionTime:
                    DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now()),
                errorMessage: e
                    .toString()
                    .replaceFirst(RegExp(r'^Exception:\s*'), '')
                    .trim(),
              ),
            ),
          );
          if (retry == true && mounted) {
            _startCheckout(isTopup: isTopup, isRenew: isRenew);
          }
        }
      }
      return;
    }
    setState(() => _busy = true);
    try {
      final order = isTopup
          ? await AttendanceSubscriptionRepo.topupSeats(
              groupId: widget.groupId,
              additionalSeats: _topupSeats,
              subscriptionId: _status?.subscriptionId,
              planId: _status?.planId ?? _selectedPlan?.id,
            )
          : isRenew && _status?.subscriptionId != null
              ? await AttendanceSubscriptionRepo.renewSubscription(
                  groupId: widget.groupId,
                  subscriptionId: _status!.subscriptionId!,
                  planId: _status?.planId ?? _selectedPlan?.id,
                  purchasedSeats: _status?.purchasedSeats ?? _seats,
                  couponCode: _couponController.text.trim(),
                )
              : await AttendanceSubscriptionRepo.createOrder(
                  groupId: widget.groupId,
                  planId: _selectedPlan!.id,
                  purchasedSeats: _seats,
                  couponCode: _couponController.text.trim(),
                );

      _pendingOrder = order;
      final options = <String, dynamic>{
        'key': order.razorpayKeyId,
        'order_id': order.razorpayOrderId,
        'amount': order.amountMinor,
        'currency': order.currency,
        'name': 'FG MANPOWER LLP',
        'description': isTopup
            ? context.l10n.att_seatTopupDescription(_topupSeats)
            : '${_selectedPlan!.name} (${context.l10n.common_membersCount(_seats)})',
        'timeout': 300,
        'prefill': {
          'name': order.customerName,
          'email': order.customerEmail,
          'contact': order.customerContact,
        },
        'theme': {'color': '#4F46E5'},
      };
      _razorpay.open(options);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_paymentError,
          message: e,
        );
      }
    }
  }

  Future<void> _onRazorpaySuccess(PlatformPaymentSuccess response) async {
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
        await AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: context.l10n.att_subscriptionActivated,
          message: context.l10n.att_subscriptionActivatedMessage,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_verificationFailed,
          message: context.l10n.att_verificationFailedMessage('$e'),
        );
      }
    }
  }

  void _onRazorpayError(PlatformPaymentFailure response) {
    if (mounted) {
      setState(() => _busy = false);
      AttendanceFeedbackDialog.showError(
        context: context,
        title: context.l10n.att_paymentFailed,
        message: response.message ?? context.l10n.att_paymentCancelledOrFailed,
      );
    }
  }

  Future<void> _saveSeatAssignments() async {
    if (widget.groupId == null) return;
    setState(() => _busy = true);
    try {
      await AttendanceSubscriptionRepo.updateMemberSeats(
        groupId: widget.groupId!,
        subscriptionId: _status?.subscriptionId,
        replaceUserIds: _assignedIds.toList(),
      );
      if (mounted) {
        setState(() => _busy = false);
        await AttendanceFeedbackDialog.showSuccess(
          context: context,
          title: context.l10n.att_seatsUpdated,
          message: context.l10n.att_memberSeatsUpdated,
        );
        if (mounted) Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AttendanceFeedbackDialog.showError(
          context: context,
          title: context.l10n.att_updateFailed,
          message: e,
        );
      }
    }
  }

  int? _extractMemberId(dynamic m) {
    if (m is Map) {
      final raw = m['userId'] ?? m['UserId'] ?? m['id'];
      if (raw is num) return raw.toInt();
      if (raw != null) return int.tryParse(raw.toString());
    }
    return null;
  }

  String _extractMemberName(dynamic m) {
    if (m is Map) {
      return (m['Name'] ?? m['name'] ?? m['userName'] ?? context.l10n.att_member)
          .toString();
    }
    return context.l10n.att_member;
  }

  @override
  Widget build(BuildContext context) {
    final isManageMode = _status?.hasActiveSubscription == true &&
        _status?.accessType == 'subscription';

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 10.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(18.w, 14.h, 12.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isManageMode
                          ? context.l10n.att_manageAttendanceSeats
                          : context.l10n.att_attendanceSubscription,
                      style: TextStyle(
                        fontSize: 17.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: _loading
                  ? Skeletonizer(
                      enabled: true,
                      child: SingleChildScrollView(
                        physics: const NeverScrollableScrollPhysics(),
                        padding: EdgeInsets.all(16.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.all(16.w),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14.r),
                                border:
                                    Border.all(color: Colors.grey.shade200),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Monthly Attendance Plan',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(height: 6.h),
                                  Text(
                                    '10 seats · 30 days remaining',
                                    style: TextStyle(fontSize: 13.sp),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 14.h),
                            for (int i = 0; i < 3; i++) ...[
                              Container(
                                margin: EdgeInsets.only(bottom: 10.h),
                                padding: EdgeInsets.all(14.w),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12.r),
                                  border:
                                      Border.all(color: Colors.grey.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const CircleAvatar(radius: 18),
                                    SizedBox(width: 12.w),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Team Member Name',
                                            style: TextStyle(
                                              fontSize: 14.sp,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          SizedBox(height: 4.h),
                                          Text(
                                            'Assigned seat',
                                            style: TextStyle(fontSize: 12.sp),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : _error != null
                      ? Padding(
                          padding: EdgeInsets.all(24.w),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(_error!, textAlign: TextAlign.center),
                              SizedBox(height: 12.h),
                              ElevatedButton(
                                onPressed: _loadData,
                                child: Text(context.l10n.common_retry),
                              ),
                            ],
                          ),
                        )
                      : SingleChildScrollView(
                          padding: EdgeInsets.all(16.w),
                          child: isManageMode
                              ? _buildManageSeatsBody()
                              : _buildPurchaseBody(),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildManageSeatsBody() {
    final maxSeats = _status?.purchasedSeats ?? 1;
    final members = widget.groupMembers ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(12.w),
          decoration: BoxDecoration(
            color: const Color(0xFFEEF2FF),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _status?.planName ?? context.l10n.att_activePlan,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
              ),
              Text(
                context.l10n.att_seatsUsedOfMax(_assignedIds.length, maxSeats),
                style: TextStyle(
                  color: const Color(0xFF4F46E5),
                  fontWeight: FontWeight.w600,
                  fontSize: 13.sp,
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14.h),
        Text(
          context.l10n.att_assignMembers,
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
        ),
        SizedBox(height: 8.h),
        if (members.isEmpty)
          Text(context.l10n.att_noGroupMembersPassed)
        else
          ...members.map((m) {
            final uid = _extractMemberId(m);
            if (uid == null) return const SizedBox.shrink();
            final checked = _assignedIds.contains(uid);
            return CheckboxListTile(
              dense: true,
              value: checked,
              title: Text(_extractMemberName(m)),
              onChanged: (val) {
                setState(() {
                  if (val == true) {
                    if (_assignedIds.length >= maxSeats) {
                      AttendanceFeedbackDialog.showWarning(
                        context: context,
                        title: context.l10n.att_seatLimitReached,
                        message:
                            context.l10n.att_seatLimitReachedTopup(maxSeats),
                      );
                      return;
                    }
                    _assignedIds.add(uid);
                  } else {
                    _assignedIds.remove(uid);
                  }
                });
              },
            );
          }),
        SizedBox(height: 12.h),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _busy ? null : _saveSeatAssignments,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4F46E5),
              foregroundColor: Colors.white,
              disabledBackgroundColor: const Color(0xFFE2E0EC),
              disabledForegroundColor: const Color(0xFF7B778F),
            ),
            child: Text(_busy
                ? context.l10n.att_saving
                : context.l10n.att_saveSeatAssignments),
          ),
        ),
        SizedBox(height: 18.h),
        const Divider(),
        SizedBox(height: 10.h),
        Text(
          context.l10n.att_groupGrownBuySeats,
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
        ),
        SizedBox(height: 8.h),
        Row(
          children: [
            IconButton(
              onPressed: _topupSeats > 1
                  ? () => setState(() => _topupSeats--)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text(
              context.l10n.att_seatsCount(_topupSeats),
              style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w600),
            ),
            IconButton(
              onPressed: () => setState(() => _topupSeats++),
              icon: const Icon(Icons.add_circle_outline),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _busy ? null : () => _startCheckout(isTopup: true),
              child: Text(context.l10n.att_topUp),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPurchaseBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_status?.isExpired == true) ...[
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: const Color(0xFFFCA5A5)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.att_attendancePlanExpired,
                  style: TextStyle(
                    color: const Color(0xFFDC2626),
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  context.l10n.att_planExpiredMessage(
                    _status?.planName ?? context.l10n.attendance_title,
                    _status?.purchasedSeats ?? 1,
                  ),
                  style: TextStyle(
                    color: Colors.grey.shade800,
                    fontSize: 12.sp,
                  ),
                ),
                SizedBox(height: 10.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed:
                        _busy ? null : () => _startCheckout(isRenew: true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFDC2626),
                      foregroundColor: Colors.white,
                    ),
                    child: Text(_busy
                        ? context.l10n.att_processing
                        : context.l10n.att_renewSamePlanSeats(
                            _status?.purchasedSeats ?? 1)),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 14.h),
        ],
        if (_status?.starterOffer.eligible == true || _status?.canStartTrial == true) ...[
          Container(
            padding: EdgeInsets.all(14.w),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
              ),
              borderRadius: BorderRadius.circular(14.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _status?.starterOffer.eligible == true
                            ? '1st Month @ ${_status!.starterOffer.formattedPrice}'
                            : context.l10n.att_freeTrialAvailable,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14.sp,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        _status?.starterOffer.eligible == true
                            ? 'Start Attendance (1 seat) for 1 month, then renew monthly.'
                            : context.l10n.att_tryGroupAttendanceFree,
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 12.sp,
                        ),
                      ),
                    ],
                  ),
                ),
                ElevatedButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          if (_status?.starterOffer.eligible == true) {
                            await StarterCheckoutService.instance
                                .startFirstMonthStarter(
                              module: 'attendance',
                              offer: _status!.starterOffer,
                              groupId: widget.groupId,
                              context: context,
                            );
                            await _loadData();
                          } else {
                            await _startFreeTrial();
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF4F46E5),
                  ),
                  child: Text(
                    _status?.starterOffer.eligible == true
                        ? _status!.starterOffer.badgeLabel
                        : context.l10n.att_startTrial,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 16.h),
        ],
        if (_plans.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(context.l10n.att_noPackagesConfigured),
            ),
          )
        else ...[
          Text(
            context.l10n.att_selectPackageCurrency(_currency),
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
          ),
          SizedBox(height: 8.h),
          ..._plans.map((plan) {
            final isSelected = _selectedPlan?.id == plan.id;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedPlan = plan;
                  if (_seats < plan.minMembers) _seats = plan.minMembers;
                  if (plan.maxMembers != null && _seats > plan.maxMembers!) {
                    _seats = plan.maxMembers!;
                  }
                });
                _refreshSummary();
              },
              child: Container(
                margin: EdgeInsets.only(bottom: 10.h),
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF4F46E5)
                        : Colors.grey.shade300,
                    width: isSelected ? 2 : 1,
                  ),
                  color: isSelected
                      ? const Color(0xFFF5F3FF)
                      : Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          plan.name,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.sp,
                          ),
                        ),
                        Text(
                          plan.billingInterval == 'days' &&
                                  (plan.durationDays ?? 0) > 0
                              ? '${plan.billingInterval.toUpperCase()} (${plan.durationFullLabel})'
                              : context.l10n.att_billingIntervalDuration(
                                  plan.billingInterval.toUpperCase(),
                                  plan.durationMonths,
                                ),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12.sp,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      context.l10n.att_pricePerMember(
                        formatAttendanceCurrency(
                            plan.pricePerMember, plan.currency),
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF4F46E5),
                        fontSize: 13.sp,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
          SizedBox(height: 10.h),
          Row(
            children: [
              Text(
                context.l10n.att_memberSeatsLabel,
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.sp),
              ),
              const Spacer(),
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
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700),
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
          SizedBox(height: 8.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: context.l10n.att_couponCodeHint,
                    isDense: true,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              OutlinedButton(
                onPressed: _refreshSummary,
                child: Text(context.l10n.att_apply),
              ),
            ],
          ),
          if (_summary != null) ...[
            SizedBox(height: 14.h),
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  _priceRow(
                    context.l10n.att_subtotalSeats(
                      _seats,
                      formatAttendanceCurrency(
                          _summary!.pricing.pricePerMember, _summary!.currency),
                    ),
                    formatAttendanceCurrency(
                        _summary!.pricing.subtotal, _summary!.currency),
                  ),
                  if (_summary!.pricing.discountAmount > 0)
                    _priceRow(
                      context.l10n.att_couponDiscount,
                      '-${formatAttendanceCurrency(_summary!.pricing.discountAmount, _summary!.currency)}',
                    ),
                  _priceRow(
                    '${_summary!.pricing.taxName} (${_summary!.pricing.gstPercent.toStringAsFixed(0)}%)',
                    formatAttendanceCurrency(
                        _summary!.pricing.gstAmount, _summary!.currency),
                  ),
                  const Divider(),
                  _priceRow(
                    context.l10n.att_totalPayable,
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
              height: 46.h,
              child: ElevatedButton(
                onPressed: _busy ? null : () => _startCheckout(isTopup: false),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4F46E5),
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFE2E0EC),
                  disabledForegroundColor: const Color(0xFF7B778F),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                ),
                child: Text(
                  _busy
                      ? context.l10n.att_processing
                      : context.l10n.att_payAndActivate(
                          formatAttendanceCurrency(
                              _summary!.pricing.finalAmount, _summary!.currency),
                        ),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.sp,
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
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
}
