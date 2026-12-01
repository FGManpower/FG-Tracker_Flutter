import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// UI-only v2 presentation body for Attendance Order Summary (Screenshot 04).
class AttendanceOrderSummaryV2Body extends StatelessWidget {
  final bool loading;
  final bool paying;
  final AttendancePlanModel plan;
  final int purchasedSeats;
  final AttendanceOrderSummaryModel? summary;
  final TextEditingController couponController;
  final VoidCallback onApplyCoupon;
  final VoidCallback onProceedToPay;

  const AttendanceOrderSummaryV2Body({
    super.key,
    required this.loading,
    required this.paying,
    required this.plan,
    required this.purchasedSeats,
    required this.summary,
    required this.couponController,
    required this.onApplyCoupon,
    required this.onProceedToPay,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AttendanceV2Theme.pageBg,
      appBar: SafeAppBar(
        title: 'Order Summary',
        subtitle: 'Review before paying',
        backgroundColor: AttendanceV2Theme.pageBg,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      body: Stack(
        children: [
          loading || summary == null
              ? _buildSkeleton()
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Column(
                      children: [
                        Expanded(
                          child: ListView(
                            physics: const BouncingScrollPhysics(),
                            padding:
                                EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
                            children: [
                              AttendanceV2Entrance(
                                child: _buildTicketCard(),
                              ),
                              SizedBox(height: 14.h),
                              AttendanceV2Entrance(
                                delay: const Duration(milliseconds: 60),
                                child: _buildPaymentMethodsTrust(),
                              ),
                            ],
                          ),
                        ),
                        _buildBottomBar(),
                      ],
                    ),
                  ),
                ),
          if (paying)
            Positioned.fill(
              child: AbsorbPointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.28),
                  child: Center(
                    child: Container(
                      padding: EdgeInsets.symmetric(
                          horizontal: 24.w, vertical: 20.h),
                      decoration: AttendanceV2Theme.cardDecoration(radius: 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: AttendanceV2Theme.primary,
                            strokeWidth: 2.8,
                          ),
                          SizedBox(height: 14.h),
                          Text(
                            'Processing payment...',
                            style: TextStyle(
                              fontSize: 13.5.sp,
                              fontWeight: FontWeight.w600,
                              color: AttendanceV2Theme.textPrimary,
                            ),
                          ),
                        ],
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

  Widget _buildSkeleton() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Skeletonizer(
          enabled: true,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16.w, 6.h, 16.w, 20.h),
            children: [
              Container(
                height: 300.h,
                decoration: AttendanceV2Theme.cardDecoration(),
              ),
              SizedBox(height: 14.h),
              Container(
                height: 64.h,
                decoration: AttendanceV2Theme.cardDecoration(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard() {
    final pricing = summary!.pricing;
    final curr = summary!.currency;

    return Container(
      decoration: AttendanceV2Theme.cardDecoration(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: EdgeInsets.all(16.w),
            decoration: const BoxDecoration(
              gradient: AttendanceV2Theme.heroPurpleGradient,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Attendance',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  plan.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 8.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 5.h),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  child: Text(
                    '${plan.billingInterval.toUpperCase()} (${plan.durationMonths} months) • $purchasedSeats member seats',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.all(16.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Price Breakdown',
                  style: TextStyle(
                    fontSize: 14.5.sp,
                    fontWeight: FontWeight.w600,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
                SizedBox(height: 10.h),
                _row(
                  'Subtotal ($purchasedSeats × ${formatAttendanceCurrency(pricing.pricePerMember, curr)})',
                  formatAttendanceCurrency(pricing.subtotal, curr),
                ),
                if (pricing.discountAmount > 0)
                  _row(
                    'Coupon Discount',
                    '-${formatAttendanceCurrency(pricing.discountAmount, curr)}',
                    valueColor: AttendanceV2Theme.successHero,
                  ),
                _row(
                  '${pricing.taxName} (${pricing.gstPercent.toStringAsFixed(0)}%)',
                  formatAttendanceCurrency(pricing.gstAmount, curr),
                ),
                SizedBox(height: 10.h),
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: AttendanceV2Theme.tint,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: AttendanceV2Theme.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_offer_outlined,
                        size: 16.sp,
                        color: AttendanceV2Theme.primary,
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: TextField(
                          controller: couponController,
                          textCapitalization: TextCapitalization.characters,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w500,
                            color: AttendanceV2Theme.textPrimary,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter promo / coupon code',
                            hintStyle: TextStyle(
                              fontSize: 12.5.sp,
                              color: AttendanceV2Theme.textSecondary,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: onApplyCoupon,
                        style: TextButton.styleFrom(
                          foregroundColor: AttendanceV2Theme.primary,
                          padding: EdgeInsets.symmetric(
                              horizontal: 12.w, vertical: 6.h),
                        ),
                        child: Text(
                          'Apply',
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: const Divider(
                    height: 1,
                    color: AttendanceV2Theme.cardBorder,
                  ),
                ),
                _row(
                  'Total Payable',
                  formatAttendanceCurrency(pricing.finalAmount, curr),
                  bold: true,
                  valueColor: AttendanceV2Theme.primary,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(
    String k,
    String v, {
    bool bold = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              k,
              style: TextStyle(
                fontSize: bold ? 14.sp : 13.sp,
                fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
                color: bold
                    ? AttendanceV2Theme.textPrimary
                    : AttendanceV2Theme.textSecondary,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            v,
            style: TextStyle(
              fontSize: bold ? 16.sp : 13.sp,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AttendanceV2Theme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodsTrust() {
    Widget badge(IconData icon, String label) {
      return Expanded(
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
          decoration: AttendanceV2Theme.cardDecoration(radius: 14),
          child: Column(
            children: [
              Icon(icon, size: 18.sp, color: AttendanceV2Theme.textSecondary),
              SizedBox(height: 4.h),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.sp,
                  fontWeight: FontWeight.w500,
                  color: AttendanceV2Theme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            badge(Icons.qr_code_2_rounded, 'UPI'),
            SizedBox(width: 10.w),
            badge(Icons.credit_card_rounded, 'Card'),
            SizedBox(width: 10.w),
            badge(Icons.account_balance_rounded, 'Netbanking'),
          ],
        ),
        SizedBox(height: 10.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 14.sp,
              color: AttendanceV2Theme.textSecondary,
            ),
            SizedBox(width: 5.w),
            Text(
              '100% secure payment',
              style: TextStyle(
                fontSize: 11.5.sp,
                color: AttendanceV2Theme.textSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    final total =
        formatAttendanceCurrency(summary!.pricing.finalAmount, summary!.currency);
    return AttendanceV2BottomBar(
      child: SizedBox(
        width: double.infinity,
        child: AttendanceV2PrimaryButton(
          leadingIcon: paying ? null : Icons.lock_outline_rounded,
          label: paying ? 'Processing...' : 'Proceed to Pay $total',
          onPressed: paying ? null : onProceedToPay,
        ),
      ),
    );
  }
}
