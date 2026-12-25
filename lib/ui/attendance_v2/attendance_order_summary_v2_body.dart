import 'dart:io';
import 'package:fgtracker/app/modules/Attendance/models/attendance_subscription_models.dart';
import 'package:fgtracker/app/modules/Safe_Zone/Widgets/safe_common_widgets.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/ui/attendance_v2/attendance_v2_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:url_launcher/url_launcher.dart';

/// UI-only v2 presentation body for Attendance Order Summary (Screenshot 04).
class AttendanceOrderSummaryV2Body extends StatelessWidget {
  final bool loading;
  final bool paying;
  final AttendancePlanModel plan;
  final int purchasedSeats;
  final AttendanceOrderSummaryModel? summary;
  final List<AttendanceCouponModel> eligibleCoupons;
  final bool includeSafeZone;
  final bool safeZoneCompulsory;
  final ValueChanged<bool>? onToggleSafeZone;
  final TextEditingController couponController;
  final VoidCallback onApplyCoupon;
  final ValueChanged<String>? onSelectCoupon;
  final VoidCallback? onRemoveCoupon;
  final VoidCallback? onRestorePurchases;
  final String? appleStorePrice;
  final VoidCallback onProceedToPay;

  const AttendanceOrderSummaryV2Body({
    super.key,
    required this.loading,
    required this.paying,
    required this.plan,
    required this.purchasedSeats,
    required this.summary,
    this.eligibleCoupons = const [],
    this.includeSafeZone = false,
    this.safeZoneCompulsory = false,
    this.onToggleSafeZone,
    required this.couponController,
    required this.onApplyCoupon,
    this.onSelectCoupon,
    this.onRemoveCoupon,
    this.onRestorePurchases,
    this.appleStorePrice,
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
                              if (Platform.isIOS) ...[
                                SizedBox(height: 14.h),
                                _buildAppleIapCard(context),
                              ],
                              SizedBox(height: 14.h),
                            ],
                          ),
                        ),
                        _buildBottomBar(context),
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
                    '${plan.billingInterval.toUpperCase()} (${plan.durationFullLabel}) • $purchasedSeats member seats',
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
                if (Platform.isIOS && appleStorePrice != null) ...[
                  _row(
                    'App Store Price ($purchasedSeats ${purchasedSeats == 1 ? 'seat' : 'seats'})',
                    appleStorePrice!,
                  ),
                ],
                if (!Platform.isIOS) ...[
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
                    'Seats ($purchasedSeats × ${formatAttendanceCurrency(pricing.pricePerMember, curr)})',
                    formatAttendanceCurrency(
                        pricing.pricePerMember * purchasedSeats, curr),
                  ),
                if (safeZoneCompulsory) ...[
                  SizedBox(height: 8.h),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                    decoration: BoxDecoration(
                      color: AttendanceV2Theme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(color: AttendanceV2Theme.primary),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.radar_rounded,
                          size: 18.sp,
                          color: AttendanceV2Theme.primary,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Safe Zone Geofence Included',
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AttendanceV2Theme.textPrimary,
                                ),
                              ),
                              Text(
                                plan.safeZoneAddonPrice > 0
                                    ? 'Compulsory with this bundle (+${formatAttendanceCurrency(plan.safeZoneAddonPrice, curr)}/member)'
                                    : 'Compulsory with this bundle',
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  color: AttendanceV2Theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: 8.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: AttendanceV2Theme.primary,
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Text(
                            'INCLUDED',
                            style: TextStyle(
                              fontSize: 9.5.sp,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 6.h),
                ] else if (plan.safeZoneAddonEnabled &&
                    plan.safeZoneAddonPrice > 0 &&
                    onToggleSafeZone != null) ...[
                  SizedBox(height: 8.h),
                  Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                    decoration: BoxDecoration(
                      color: includeSafeZone
                          ? AttendanceV2Theme.primary.withValues(alpha: 0.08)
                          : AttendanceV2Theme.tint,
                      borderRadius: BorderRadius.circular(12.r),
                      border: Border.all(
                        color: includeSafeZone
                            ? AttendanceV2Theme.primary
                            : AttendanceV2Theme.cardBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.radar_rounded,
                          size: 18.sp,
                          color: AttendanceV2Theme.primary,
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Safe Zone Geofence Add-On',
                                style: TextStyle(
                                  fontSize: 12.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: AttendanceV2Theme.textPrimary,
                                ),
                              ),
                              Text(
                                'Restrict attendance marking to a radius (+${formatAttendanceCurrency(plan.safeZoneAddonPrice, curr)}/member)',
                                style: TextStyle(
                                  fontSize: 10.5.sp,
                                  color: AttendanceV2Theme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: includeSafeZone,
                          activeThumbColor: Colors.white,
                          activeTrackColor: AttendanceV2Theme.primary,
                          onChanged: onToggleSafeZone,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 6.h),
                ],
                if (pricing.safeZoneAddonAmount > 0)
                  _row(
                    'Safe Zone Add-On ($purchasedSeats × ${formatAttendanceCurrency(plan.safeZoneAddonPrice, curr)})',
                    formatAttendanceCurrency(pricing.safeZoneAddonAmount, curr),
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
                ],
                if (!Platform.isIOS) ...[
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
                      if (summary!.couponApplied && onRemoveCoupon != null)
                        TextButton(
                          onPressed: onRemoveCoupon,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red.shade600,
                            padding: EdgeInsets.symmetric(
                                horizontal: 8.w, vertical: 6.h),
                          ),
                          child: Text(
                            'Remove',
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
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
                if (eligibleCoupons.isNotEmpty) ...[
                  SizedBox(height: 10.h),
                  Text(
                    'Available Coupons',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w600,
                      color: AttendanceV2Theme.textSecondary,
                    ),
                  ),
                  SizedBox(height: 6.h),
                  for (final c in eligibleCoupons)
                    _buildCouponItem(c, curr),
                  ],
                ],
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 12.h),
                  child: const Divider(
                    height: 1,
                    color: AttendanceV2Theme.cardBorder,
                  ),
                ),
                _row(
                  'Total Payable',
                  (Platform.isIOS && appleStorePrice != null)
                      ? appleStorePrice!
                      : formatAttendanceCurrency(pricing.finalAmount, curr),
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

  Widget _buildCouponItem(AttendanceCouponModel c, String curr) {
    final isApplied = summary?.couponApplied == true &&
        (summary?.couponCode ?? '').toUpperCase() == c.code.toUpperCase();
    final discountLabel = c.discountType == 'percentage'
        ? '${c.discountValue.toStringAsFixed(0)}% OFF'
        : '${formatAttendanceCurrency(c.discountValue, curr)} OFF';

    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: isApplied
            ? AttendanceV2Theme.primary.withValues(alpha: 0.06)
            : Colors.white,
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: isApplied
              ? AttendanceV2Theme.primary
              : AttendanceV2Theme.cardBorder,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
            decoration: BoxDecoration(
              color: AttendanceV2Theme.tint,
              borderRadius: BorderRadius.circular(8.r),
            ),
            child: Text(
              c.code,
              style: TextStyle(
                fontSize: 11.5.sp,
                fontWeight: FontWeight.w700,
                color: AttendanceV2Theme.primary,
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$discountLabel${c.estimatedDiscount > 0 ? ' • Save ${formatAttendanceCurrency(c.estimatedDiscount, curr)}' : ''}',
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.w600,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
                if (!c.isEligible && c.ineligibleReason != null)
                  Text(
                    c.ineligibleReason!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5.sp,
                      color: Colors.orange.shade700,
                    ),
                  )
                else if (c.description != null && c.description!.isNotEmpty)
                  Text(
                    c.description!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: AttendanceV2Theme.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          TextButton(
            onPressed: !c.isEligible
                ? null
                : (isApplied
                    ? onRemoveCoupon
                    : () => onSelectCoupon?.call(c.code)),
            style: TextButton.styleFrom(
              foregroundColor:
                  isApplied ? Colors.red.shade600 : AttendanceV2Theme.primary,
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              !c.isEligible
                  ? 'Ineligible'
                  : (isApplied ? 'Applied ×' : 'Apply'),
              style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w700),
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

  Widget _buildAppleIapCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.w),
      decoration: AttendanceV2Theme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.apple_rounded, size: 24.sp, color: Colors.black87),
              SizedBox(width: 10.w),
              Expanded(
                child: Text(
                  context.l10n.walkiePlan_appleIap,
                  style: TextStyle(
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w600,
                    color: AttendanceV2Theme.textPrimary,
                  ),
                ),
              ),
              if (onRestorePurchases != null)
                TextButton(
                  onPressed: paying ? null : onRestorePurchases,
                  child: Text(context.l10n.walkiePlan_restorePurchases),
                ),
            ],
          ),
          SizedBox(height: 6.h),
          Text(
            context.l10n.walkiePlan_appleIapDisclaimer,
            style: TextStyle(
              fontSize: 12.sp,
              color: AttendanceV2Theme.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openTerms() async {
    try {
      final uri = Uri.parse('https://fgtracker.fgmanpower.com/terms/');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Widget _buildBottomBar(BuildContext context) {
    final total = (Platform.isIOS && appleStorePrice != null)
        ? appleStorePrice!
        : formatAttendanceCurrency(
            summary!.pricing.finalAmount, summary!.currency);
    return AttendanceV2BottomBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            child: AttendanceV2PrimaryButton(
              leadingIcon: paying ? null : Icons.lock_outline_rounded,
              label: paying ? 'Processing...' : 'Proceed to Pay $total',
              onPressed: paying ? null : onProceedToPay,
            ),
          ),
          SizedBox(height: 8.h),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.l10n.walkiePlan_orderAgreePrefix,
                style: TextStyle(
                  fontSize: 10.5.sp,
                  color: AttendanceV2Theme.textSecondary,
                ),
              ),
              GestureDetector(
                onTap: _openTerms,
                child: Text(
                  context.l10n.walkiePlan_orderTermsConditions,
                  style: TextStyle(
                    fontSize: 10.5.sp,
                    fontWeight: FontWeight.w500,
                    color: AttendanceV2Theme.primary,
                    decoration: TextDecoration.underline,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
