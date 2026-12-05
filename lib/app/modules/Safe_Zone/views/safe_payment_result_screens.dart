import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Data/Repositories/safe_module_repo.dart';
import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safety_a4_widgets.dart';
import 'package:fgtracker/app/modules/Safe_Zone/controller/safety_dashboard_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

/// Shared Safety A4 payment receipt card used by Success / Pending / Failed screens.
class _SafePaymentReceiptCard extends StatelessWidget {
  final List<({String label, String value})> rows;

  const _SafePaymentReceiptCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: SafetyA4Colors.surface,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: SafetyA4Colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PAYMENT DETAILS',
            style: TextStyle(
              fontFamily: FontFamily.interBold,
              fontSize: 10.5.sp.clamp(10.0, 11.5),
              letterSpacing: 0.5,
              fontWeight: FontWeight.w700,
              color: SafetyA4Colors.textSecondary,
            ),
          ),
          SizedBox(height: 10.h),
          for (int i = 0; i < rows.length; i++) ...[
            Padding(
              padding: EdgeInsets.symmetric(vertical: 7.h),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110.w,
                    child: Text(
                      rows[i].label,
                      style: TextStyle(
                        fontFamily: FontFamily.interMedium,
                        fontSize: 12.sp.clamp(11.0, 13.0),
                        color: SafetyA4Colors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 12.5.sp.clamp(11.5, 13.5),
                        fontWeight: FontWeight.w700,
                        color: SafetyA4Colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1)
              const Divider(height: 1, color: SafetyA4Colors.divider),
          ],
        ],
      ),
    );
  }
}

class SafePaymentSuccessScreen extends StatelessWidget {
  final String planTitle;
  final String featureLabel;
  final bool isGroup;
  final int seats;
  final num amountPaid;
  final String currency;
  final String? orderId;
  final String? paymentId;
  final String transactionTime;

  const SafePaymentSuccessScreen({
    super.key,
    required this.planTitle,
    required this.featureLabel,
    required this.isGroup,
    required this.seats,
    required this.amountPaid,
    required this.currency,
    this.orderId,
    this.paymentId,
    required this.transactionTime,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String value})>[
      (label: 'Plan', value: planTitle),
      (label: 'Protection', value: featureLabel),
      (
        label: 'Plan Type',
        value: isGroup ? 'Group ($seats seats)' : 'Single User',
      ),
      (label: 'Amount Paid', value: CurrencyFormat.format(amountPaid, currency)),
      if (paymentId != null && paymentId!.isNotEmpty)
        (label: 'Payment ID', value: paymentId!),
      if (orderId != null && orderId!.isNotEmpty)
        (label: 'Order ID', value: orderId!),
      (label: 'Date & Time', value: transactionTime),
    ];

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16.w, 28.h, 16.w, 16.h),
                    child: Column(
                      children: [
                        Container(
                          width: 72.w.clamp(64.0, 80.0),
                          height: 72.w.clamp(64.0, 80.0),
                          decoration: const BoxDecoration(
                            color: SafetyA4Colors.success,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Payment Successful!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 20.sp.clamp(18.0, 23.0),
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          '$planTitle is now active on your account.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 13.sp.clamp(12.0, 14.5),
                            color: SafetyA4Colors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        _SafePaymentReceiptCard(rows: rows),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48.h.clamp(44.0, 52.0),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafetyA4Colors.primaryDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Done',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 14.sp.clamp(13.0, 15.5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SafePaymentPendingScreen extends StatefulWidget {
  final String planTitle;
  final String featureLabel;
  final bool isGroup;
  final int seats;
  final num amountPaid;
  final String currency;
  final String? orderId;
  final String? paymentId;
  final String? signature;
  final String transactionTime;

  const SafePaymentPendingScreen({
    super.key,
    required this.planTitle,
    required this.featureLabel,
    required this.isGroup,
    required this.seats,
    required this.amountPaid,
    required this.currency,
    this.orderId,
    this.paymentId,
    this.signature,
    required this.transactionTime,
  });

  @override
  State<SafePaymentPendingScreen> createState() =>
      _SafePaymentPendingScreenState();
}

class _SafePaymentPendingScreenState extends State<SafePaymentPendingScreen> {
  bool _isChecking = false;

  Future<void> _recheckStatus() async {
    if (_isChecking) return;
    if ((widget.orderId ?? '').isEmpty || (widget.paymentId ?? '').isEmpty) {
      Get.snackbar(
        'Payment Pending',
        'Awaiting confirmation from Razorpay. Please check again shortly.',
      );
      return;
    }
    setState(() => _isChecking = true);
    try {
      await SafeModuleRepo.verifyPayment(
        razorpayOrderId: widget.orderId!,
        razorpayPaymentId: widget.paymentId!,
        razorpaySignature: widget.signature ?? '',
      );
      if (Get.isRegistered<SafetyDashboardController>()) {
        await Get.find<SafetyDashboardController>().loadDashboardData();
      }
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SafePaymentSuccessScreen(
            planTitle: widget.planTitle,
            featureLabel: widget.featureLabel,
            isGroup: widget.isGroup,
            seats: widget.seats,
            amountPaid: widget.amountPaid,
            currency: widget.currency,
            orderId: widget.orderId,
            paymentId: widget.paymentId,
            transactionTime: widget.transactionTime,
          ),
        ),
      );
    } catch (e) {
      Get.snackbar('Still Pending', e.toString());
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String value})>[
      (label: 'Plan', value: widget.planTitle),
      (label: 'Protection', value: widget.featureLabel),
      (
        label: 'Plan Type',
        value: widget.isGroup ? 'Group (${widget.seats} seats)' : 'Single User',
      ),
      (
        label: 'Amount',
        value: CurrencyFormat.format(widget.amountPaid, widget.currency),
      ),
      if (widget.orderId != null && widget.orderId!.isNotEmpty)
        (label: 'Order ID', value: widget.orderId!),
      (label: 'Date & Time', value: widget.transactionTime),
    ];

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                  child: Row(
                    children: [
                      AppBackButton(
                        onTap: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
                    child: Column(
                      children: [
                        Container(
                          width: 72.w.clamp(64.0, 80.0),
                          height: 72.w.clamp(64.0, 80.0),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade600,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.hourglass_top_rounded,
                            color: Colors.white,
                            size: 36,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Payment Pending',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 20.sp.clamp(18.0, 23.0),
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          'Your payment is being processed by your bank or UPI app. You can re-check status below.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 13.sp.clamp(12.0, 14.5),
                            color: SafetyA4Colors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        _SafePaymentReceiptCard(rows: rows),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 48.h.clamp(44.0, 52.0),
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(context).pop(false),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: SafetyA4Colors.textPrimary,
                              side: const BorderSide(
                                color: SafetyA4Colors.border,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: Text(
                              'Back',
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 13.5.sp.clamp(12.5, 15.0),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 10.w),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 48.h.clamp(44.0, 52.0),
                          child: ElevatedButton(
                            onPressed: _isChecking ? null : _recheckStatus,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: SafetyA4Colors.primaryDark,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14.r),
                              ),
                            ),
                            child: _isChecking
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    'Check Status',
                                    style: TextStyle(
                                      fontFamily: FontFamily.interBold,
                                      fontSize: 13.5.sp.clamp(12.5, 15.0),
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SafePaymentFailedScreen extends StatelessWidget {
  final String planTitle;
  final String featureLabel;
  final bool isGroup;
  final int seats;
  final num amountPaid;
  final String currency;
  final String? orderId;
  final String transactionTime;
  final String errorMessage;

  const SafePaymentFailedScreen({
    super.key,
    required this.planTitle,
    required this.featureLabel,
    required this.isGroup,
    required this.seats,
    required this.amountPaid,
    required this.currency,
    this.orderId,
    required this.transactionTime,
    required this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <({String label, String value})>[
      (label: 'Plan', value: planTitle),
      (label: 'Protection', value: featureLabel),
      (
        label: 'Plan Type',
        value: isGroup ? 'Group ($seats seats)' : 'Single User',
      ),
      (label: 'Amount', value: CurrencyFormat.format(amountPaid, currency)),
      if (orderId != null && orderId!.isNotEmpty)
        (label: 'Order ID', value: orderId!),
      (label: 'Date & Time', value: transactionTime),
    ];

    return Scaffold(
      backgroundColor: SafetyA4Colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 0),
                  child: Row(
                    children: [
                      AppBackButton(
                        onTap: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 16.h),
                    child: Column(
                      children: [
                        Container(
                          width: 72.w.clamp(64.0, 80.0),
                          height: 72.w.clamp(64.0, 80.0),
                          decoration: const BoxDecoration(
                            color: SafetyA4Colors.danger,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 38,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          'Payment Failed',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interBold,
                            fontSize: 20.sp.clamp(18.0, 23.0),
                            fontWeight: FontWeight.w700,
                            color: SafetyA4Colors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          errorMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: FontFamily.interRegular,
                            fontSize: 13.sp.clamp(12.0, 14.5),
                            color: SafetyA4Colors.danger,
                            height: 1.4,
                          ),
                        ),
                        SizedBox(height: 20.h),
                        _SafePaymentReceiptCard(rows: rows),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 16.h),
                  child: SizedBox(
                    width: double.infinity,
                    height: 48.h.clamp(44.0, 52.0),
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: SafetyA4Colors.primaryDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14.r),
                        ),
                      ),
                      child: Text(
                        'Try Again',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 14.sp.clamp(13.0, 15.5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
