import 'package:fgtracker/app/global_widget/app_back_button.dart';
import 'package:fgtracker/app/global_widget/payment_processing_overlay.dart';
import 'package:fgtracker/app/Core/values/colors.dart';
import 'package:fgtracker/app/modules/OtpCharges/Controller/otp_charges_controller.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

// Colors from the design that are not (exactly) in AppColors
const Color _warnBg = Color(0xFFFFF4DE);
const Color _warnBorder = Color(0xFFF2C46D);
const Color _warnIcon = Color(0xFF8A5A00);
const Color _warnText = Color(0xFF5C3D00);
const Color _rowLabel = Color(0xFF4A4A4A);
const Color _divider = Color(0xFFF1F1F4);
const Color _shadow = Color.fromRGBO(16, 16, 64, 0.06);

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

// Keeps the layout phone-sized on tablets / landscape
const double _maxContentWidth = 480;

class OtpChargesView extends GetView<OtpChargesController> {
  const OtpChargesView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primarySecondaryBackground,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
                  child: Column(
                    children: [
                      _header(),
                      SizedBox(height: 14.h),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Obx(
                            () => Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _numberCard(),
                                SizedBox(height: 14.h),
                                ..._rateSection(),
                                SizedBox(height: 14.h),
                              ],
                            ),
                          ),
                        ),
                      ),
                      _bottomBar(),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Obx(
            () => controller.isLoading.value
                ? const PaymentProcessingOverlay()
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Semantics(
          label: appL10n.common_back,
          button: true,
          excludeSemantics: true,
          child: AppBackButton(onTap: controller.onBack),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Text(
            appL10n.otpCharges_title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16.sp,
              fontFamily: FontFamily.interBold,
              fontWeight: FontWeight.w700,
              color: AppColors.darkText,
            ),
          ),
        ),
      ],
    );
  }

  /// Price section by state. Login is always `charged`; the side menu loads
  /// the user's own rate from my-rate.
  List<Widget> _rateSection() {
    switch (controller.rateState.value) {
      case OtpRateState.loading:
        return [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: const Center(
              child:
                  CircularProgressIndicator(color: AppColors.primaryDarkblue),
            ),
          ),
        ];
      case OtpRateState.free:
        return [
          _infoCard(
            icon: Icons.check_circle_rounded,
            title: appL10n.otpCharges_freeTitle,
            body: appL10n.otpCharges_freeBody,
          ),
        ];
      case OtpRateState.unknown:
        return [
          _infoCard(
            icon: Icons.info_outline_rounded,
            title: appL10n.otpCharges_unknownTitle,
            body: appL10n.otpCharges_unknownBody,
          ),
        ];
      case OtpRateState.charged:
        return [
          _priceBlock(),
          SizedBox(height: 14.h),
          _warningBox(),
          SizedBox(height: 14.h),
          _breakupCard(),
        ];
    }
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Semantics(
      container: true,
      child: Container(
        padding: EdgeInsets.all(16.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18.r),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 22.sp, color: AppColors.primaryDarkblue),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                      color: AppColors.darkText,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      fontFamily: FontFamily.interRegular,
                      height: 1.45,
                      color: _rowLabel,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _numberCard() {
    final country = controller.countryName.value;
    final dial = controller.dialCode.value;
    final countryLine =
        country.isEmpty ? dial : (dial.isEmpty ? country : '$country ($dial)');
    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.primaryDarkblue, width: 2),
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Row(
        children: [
          Container(
            width: 42.r,
            height: 42.r,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
                color: AppColors.primaryDarkblue, shape: BoxShape.circle),
            child: controller.countryCode.value.isEmpty
                ? Icon(Icons.phone_rounded, size: 18.sp, color: Colors.white)
                : Text(
                    controller.countryCode.value,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interExtraBold,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.rateState.value == OtpRateState.charged
                      ? appL10n.otpCharges_chargesApplyTo
                      : appL10n.otpCharges_yourNumber,
                  style: TextStyle(
                    fontSize: 11.sp,
                    fontFamily: FontFamily.interRegular,
                    color: AppColors.primarySecondaryElementText,
                  ),
                ),
                SizedBox(height: 2.h),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    controller.formattedPhone,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontFamily: FontFamily.interExtraBold,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: AppColors.darkText,
                      fontFeatures: _tabular,
                    ),
                  ),
                ),
                if (countryLine.isNotEmpty) ...[
                  SizedBox(height: 2.h),
                  Text(
                    countryLine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontFamily: FontFamily.interSemiBold,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primaryDarkblue,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceBlock() {
    final total = controller.money(controller.totalPerOtp);
    final gstLabel = _gstLabel();
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: controller.hasGst
          ? appL10n.otpCharges_eachOtpCostsSpokenGst(
              controller.spokenMoney(controller.totalPerOtp), gstLabel)
          : appL10n.otpCharges_eachOtpCostsSpoken(
              controller.spokenMoney(controller.totalPerOtp)),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Column(
          children: [
            Text(
              appL10n.otpCharges_eachOtpCosts,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.sp,
                fontFamily: FontFamily.interMedium,
                color: AppColors.primarySecondaryElementText,
              ),
            ),
            SizedBox(height: 6.h),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                total,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 40.sp,
                  fontFamily: FontFamily.interExtraBold,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  height: 1.1,
                  color: AppColors.darkText,
                  fontFeatures: _tabular,
                ),
              ),
            ),
            if (controller.hasGst) ...[
              SizedBox(height: 6.h),
              Text(
                controller.isDomestic
                    ? appL10n.otpCharges_includingGst(gstLabel)
                    : appL10n.otpCharges_includingTax(gstLabel),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5.sp,
                  fontFamily: FontFamily.interRegular,
                  color: AppColors.primarySecondaryElementText,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _warningBox() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 14.w),
      decoration: BoxDecoration(
        color: _warnBg,
        border: Border.all(color: _warnBorder),
        borderRadius: BorderRadius.circular(14.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 1.h),
            child: Icon(Icons.warning_amber_rounded,
                size: 16.sp, color: _warnIcon),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: TextStyle(
                  fontSize: 12.sp,
                  fontFamily: FontFamily.interRegular,
                  height: 1.5,
                  color: _warnText,
                ),
                children: [
                  TextSpan(
                    text: appL10n.otpCharges_firstLoginFree,
                    style: const TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextSpan(
                    text: ' ${appL10n.otpCharges_chargedNotice}',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakupCard() {
    final gstLabel = _gstLabel();
    // Rows take 16 side padding so the total row can sit 8 wider on each side
    return Container(
      padding: EdgeInsets.symmetric(vertical: 4.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18.r),
      ),
      child: Column(
        children: [
          _breakupRow(
              appL10n.otpCharges_otpCharge, controller.money(controller.otpCharge.value)),
          if (controller.hasGst)
            _breakupRow(
                controller.taxTitle, controller.money(controller.gstAmount)),
          Container(
            margin: EdgeInsets.symmetric(vertical: 8.h, horizontal: 8.w),
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 8.w),
            decoration: BoxDecoration(
              color: AppColors.authIconBgCircle,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    appL10n.otpCharges_totalPerOtp,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontFamily: FontFamily.interExtraBold,
                      fontWeight: FontWeight.w800,
                      color: AppColors.darkText,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  controller.money(controller.totalPerOtp),
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontFamily: FontFamily.interExtraBold,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDarkblue,
                    fontFeatures: _tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _breakupRow(String label, String value) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w),
      padding: EdgeInsets.symmetric(vertical: 12.h),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5.sp,
                fontFamily: FontFamily.interRegular,
                color: _rowLabel,
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Text(
            value,
            style: TextStyle(
              fontSize: 13.5.sp,
              fontFamily: FontFamily.interSemiBold,
              fontWeight: FontWeight.w600,
              color: AppColors.darkText,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    // Side menu has no charge token, nothing to pay for
    if (!controller.canPay) return const SizedBox.shrink();
    // Full-width Pay button with clear feedback if payments are paused
    return Padding(
      padding: EdgeInsets.only(top: 8.h),
      child: Obx(() {
        final loading = controller.isLoading.value;
        final paymentEnabled = controller.isPaymentEnabled.value;
        final enabled = !loading;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!paymentEnabled) ...[
              Container(
                margin: EdgeInsets.only(bottom: 8.h),
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(12.r),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: const Color(0xFFDC2626), size: 16.sp),
                    SizedBox(width: 8.w),
                    Expanded(
                      child: Text(
                        appL10n.otpCharges_paymentsPaused,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontFamily: FontFamily.interMedium,
                          color: const Color(0xFF991B1B),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            SizedBox(
              width: double.infinity,
              height: 52.h,
              child: ElevatedButton(
                onPressed: enabled ? controller.onPay : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: paymentEnabled
                      ? AppColors.primaryDarkblue
                      : const Color(0xFFDC2626),
                  disabledBackgroundColor: (paymentEnabled
                          ? AppColors.primaryDarkblue
                          : const Color(0xFFDC2626))
                      .withValues(alpha: 0.65),
                  disabledForegroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: 16.w),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16.r),
                  ),
                ),
                child: loading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 18.r,
                            height: 18.r,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 10.w),
                          Text(
                            'Processing...',
                            style: TextStyle(
                              fontSize: 14.5.sp,
                              fontFamily: FontFamily.interBold,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              paymentEnabled
                                  ? appL10n.otpCharges_pay(controller.money(controller.totalPerOtp))
                                  : appL10n.otpCharges_paymentPausedButton(controller.money(controller.totalPerOtp)),
                              style: TextStyle(
                                fontSize: 15.sp,
                                fontFamily: FontFamily.interBold,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                fontFeatures: _tabular,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Icon(
                                paymentEnabled
                                    ? Icons.arrow_forward_rounded
                                    : Icons.info_outline_rounded,
                                size: 18.sp,
                                color: Colors.white),
                          ],
                        ),
                      ),
              ),
            ),
          ],
        );
      }),
    );
  }

  /// 18.0 → "18", 12.5 → "12.5"
  String _gstLabel() {
    final gst = controller.gstPercent.value;
    return gst == gst.roundToDouble()
        ? gst.toInt().toString()
        : gst.toStringAsFixed(1);
  }
}
