import 'dart:async';
import 'dart:io';

import 'package:fgtracker/app/Data/Services/Payment/apple_iap_service.dart';
import 'package:fgtracker/app/Data/Services/Payment/platform_razorpay_gateway.dart';
import 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_mobile.dart'
    if (dart.library.html) 'package:fgtracker/app/Data/Services/Payment/razorpay_gateway_stub.dart';

import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/util/currency_format.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Data/Repositories/otp_charge_repo.dart';
import 'package:fgtracker/app/Model/otp_charge_model.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:fgtracker/l10n/l10n.dart';

import 'package:fgtracker/app/Core/util/app_log.dart';
/// What the screen can show about the price
enum OtpRateState { loading, charged, free, unknown }

/// Opened from login when /v2/send-otp returns SHOW_OTP_CHARGE_SCREEN.
/// Pay → create-order → Razorpay → payment-success (backend sends the OTP)
/// → OTP screen. Opened without a charge token (side menu) it is info only.
class OtpChargesController extends GetxController {
  RxString phoneNumber = ''.obs;
  RxString countryCode = 'IN'.obs;
  RxString dialCode = '+91'.obs;
  RxString countryName = 'India'.obs;
  RxBool isVerified = true.obs;

  // Base charge + GST shown in the breakup; total comes from the backend
  RxDouble otpCharge = 2.00.obs;
  RxDouble gstPercent = 18.0.obs;
  final RxnDouble _backendTotal = RxnDouble();

  // Charge currency from send-otp (foreign prefixes can be USD → PayPal)
  RxString currency = 'INR'.obs;

  /// GST row is only shown when there is GST to show
  bool get isDomestic => CurrencyFormat.isInr(currency.value);

  bool get hasGst => gstPercent.value > 0;

  String get taxTitle {
    final gst = gstPercent.value;
    final pct = gst == gst.roundToDouble()
        ? gst.toInt().toString()
        : gst.toStringAsFixed(1);
    return isDomestic
        ? appL10n.otpCharges_gstTitle(pct)
        : appL10n.otpCharges_vatTitle(pct);
  }

  /// Login path is always `charged`; the side menu loads it from my-rate
  final Rx<OtpRateState> rateState = OtpRateState.charged.obs;

  RxBool isLoading = false.obs;

  String? _otpChargeToken;
  String? _orderId;
  String? _email;
  OtpResendInfo? _otpResend; // handed on to the OTP screen
  late final PlatformRazorpayGateway _razorpay;

  // OTP-charge gateway (own test/live mode, never the Walkie key)
  OtpChargeConfig? _gatewayConfig;
  Future<void>? _configLoad;
  final RxBool isPaymentEnabled = true.obs;

  // Backend token lives 30 min; expire it here a bit earlier
  static const Duration _tokenLifetime = Duration(minutes: 25);
  Timer? _expiryTimer;
  bool _tokenExpired = false;

  /// Only a login with a charge token can pay
  bool get canPay => _otpChargeToken != null && _otpChargeToken!.isNotEmpty;

  double get totalPerOtp =>
      _backendTotal.value ?? otpCharge.value + otpCharge.value * gstPercent.value / 100;

  double get gstAmount => totalPerOtp - otpCharge.value;

  /// "+91 98765 43210"
  String get formattedPhone {
    final digits = phoneNumber.value.replaceAll(RegExp(r'\D'), '');
    final dialDigits = dialCode.value.replaceAll('+', '');
    // Stored number may already include the country code
    final local = digits.length > 10 && digits.startsWith(dialDigits)
        ? digits.substring(dialDigits.length)
        : digits;
    if (local.length == 10) {
      return '${dialCode.value} ${local.substring(0, 5)} ${local.substring(5)}'
          .trim();
    }
    return local.isEmpty ? dialCode.value : '${dialCode.value} $local'.trim();
  }

  String money(double v) =>
      '${CurrencyFormat.symbol(currency.value)}${v.toStringAsFixed(2)}';

  String spokenMoney(double v) => CurrencyFormat.spoken(v, currency.value);

  @override
  void onInit() {
    super.onInit();
    _razorpay = createPlatformRazorpayGateway();
    _razorpay.init(
      onSuccess: _handlePaymentSuccess,
      onError: _handlePaymentError,
      onExternalWallet: () => isLoading.value = false,
    );

    final args = Get.arguments;
    if (args is Map && args['otpCharge'] is OtpChargeInfo) {
      _loadFromLogin(args);
    } else {
      // Side menu: number saved by getProfileData / register flow; the price
      // for that number comes from my-rate
      phoneNumber.value =
          Global.storageServices.get(PrefConst.userPhone)?.toString() ?? '';
      _loadMyRate();
    }
  }

  /// Side menu only: price for the logged-in user's own number
  Future<void> _loadMyRate() async {
    rateState.value = OtpRateState.loading;
    // Unknown until my-rate sends the prefix (don't assume India / +91)
    dialCode.value = '';
    countryCode.value = '';
    countryName.value = '';
    try {
      final rate = await OtpChargeRepo.getMyRate();
      if (rate.status != true) {
        rateState.value = OtpRateState.unknown;
        return;
      }
      if (rate.prefix != null && rate.prefix!.isNotEmpty) {
        dialCode.value = '+${rate.prefix!.replaceAll('+', '')}';
        // No ISO code from my-rate; the badge shows the dial code instead
        countryCode.value = dialCode.value;
      }
      if (rate.country != null && rate.country!.isNotEmpty) {
        countryName.value = rate.country!;
      }
      if (rate.required == false) {
        rateState.value = OtpRateState.free;
        return;
      }
      final total = rate.total;
      if (rate.required != true || total == null) {
        rateState.value = OtpRateState.unknown;
        return;
      }
      // Same rules as the login path (_loadFromLogin)
      currency.value = CurrencyFormat.code(rate.currency);
      _backendTotal.value = total;
      gstPercent.value = rate.gstPercent ??
          (CurrencyFormat.isInr(currency.value) ? gstPercent.value : 0);
      otpCharge.value = rate.baseAmount ??
          (total / (1 + gstPercent.value / 100) * 100).roundToDouble() / 100;
      rateState.value = OtpRateState.charged;
      await _applyIosOtpStorePrice();
    } catch (e) {
      if (kDebugMode) AppLog.d('[OtpCharges] my-rate failed: $e');
      rateState.value = OtpRateState.unknown;
    }
  }

  void _loadFromLogin(Map args) {
    final charge = args['otpCharge'] as OtpChargeInfo;
    final loginInfo = args['loginInfo'] as LoginInfo?;

    phoneNumber.value = args['mobNo']?.toString() ?? '';
    dialCode.value = args['countryCode']?.toString() ?? dialCode.value;
    final iso = args['countryIso']?.toString() ?? '';
    countryCode.value = iso.isNotEmpty ? iso : (charge.prefix ?? '');
    countryName.value = (charge.country?.isNotEmpty ?? false)
        ? charge.country!
        : args['countryName']?.toString() ?? '';

    _otpChargeToken = charge.otpChargeToken;
    _otpResend = args['otpResend'] as OtpResendInfo?;
    // Backend amount is the final GST-inclusive price
    final total = charge.amountMinor > 0
        ? charge.amountMinor / 100
        : charge.amount;
    _backendTotal.value = total;
    currency.value = CurrencyFormat.code(charge.currency);
    if (charge.gstPercent != null) {
      gstPercent.value = charge.gstPercent!;
    } else if (!CurrencyFormat.isInr(currency.value)) {
      // Indian GST only applies to INR charges; with no split sent, the
      // foreign-currency total is the whole charge
      gstPercent.value = 0;
    }
    // Use the backend split when sent, otherwise work it out from the total
    otpCharge.value = charge.baseAmount ??
        (total / (1 + gstPercent.value / 100) * 100).roundToDouble() / 100;
    _expiryTimer = Timer(_tokenLifetime, _onTokenExpired);

    final masked = loginInfo?.maskedEmail;
    _email = (masked == null || masked.contains('*')) ? null : masked;

    _configLoad = _loadGatewayConfig();
    _applyIosOtpStorePrice();
  }

  Future<void> _applyIosOtpStorePrice() async {
    if (!Platform.isIOS) return;
    try {
      final prod = await AppleIapService.instance
          .fetchProduct('com.fg.fgtracker.otp.charge');
      if (prod != null) {
        if (prod.currencyCode.isNotEmpty) {
          currency.value = CurrencyFormat.code(prod.currencyCode);
        }
        gstPercent.value = 0;
        _backendTotal.value = prod.rawPrice;
        otpCharge.value = prod.rawPrice;
      }
    } catch (_) {}
  }

  /// Fetched when the screen opens, before payment can start
  Future<void> _loadGatewayConfig() async {
    try {
      final config = await OtpChargeRepo.getConfig();
      if (config.status != true) return;
      _gatewayConfig = config;
      isPaymentEnabled.value = Platform.isIOS ? true : config.isPaymentEnabled;
      if (kDebugMode) {
        AppLog.d('[OtpCharges] gateway mode=${config.mode} live=${config.isLive}');
      }
    } catch (e) {
      // create-order still returns the active key, so payment can go ahead
      if (kDebugMode) AppLog.d('[OtpCharges] config failed: $e');
    }
  }

  void _onTokenExpired() {
    _tokenExpired = true;
    // Mid-payment: let it finish, payment-success reports a dead token itself
    if (!isLoading.value) _showSessionExpired();
  }

  /// Token is gone; only a fresh send-otp from the login screen gives a new one
  void _showSessionExpired([String? message]) {
    _expiryTimer?.cancel();
    _tokenExpired = true;
    CommonDialog.errorMessage(
      message ?? appL10n.otpCharges_sessionExpired,
      onDismiss: () {
        Get.back(); // dialog
        onBack(); // to login
      },
    );
  }

  static bool _isTokenError(String? message) {
    final m = message?.toLowerCase() ?? '';
    return m.contains('expired') || m.contains('invalid or expired');
  }

  Future<void> onPay() async {
    if (isLoading.value || !canPay) return;
    if (_tokenExpired) {
      _showSessionExpired();
      return;
    }
    if (Platform.isIOS) {
      await _payWithAppleIap();
      return;
    }
    isLoading.value = true;
    try {
      await _configLoad;
      if (!isPaymentEnabled.value) {
        isLoading.value = false;
        CommonDialog.errorMessage(
            appL10n.otpCharges_paymentsUnavailable);
        return;
      }

      final order = await OtpChargeRepo.createOrder(_otpChargeToken!);
      if (order.status != true || order.orderId.isEmpty) {
        isLoading.value = false;
        if (_isTokenError(order.message)) {
          _showSessionExpired(order.message);
          return;
        }
        CommonDialog.errorMessage(
            order.message ?? appL10n.otpCharges_paymentStartFailed);
        return;
      }
      _orderId = order.orderId;

      // create-order key matches the config; config only fills a missing one
      final key =
          order.keyId.isNotEmpty ? order.keyId : _gatewayConfig?.keyId ?? '';
      if (key.isEmpty) {
        isLoading.value = false;
        CommonDialog.errorMessage(
            appL10n.otpCharges_paymentStartFailed);
        return;
      }

      final rawPhone = phoneNumber.value.replaceAll(RegExp(r'\D'), '');
      final isDomesticInr = CurrencyFormat.isInr(order.currency);
      final isUsd = order.currency.toUpperCase() == 'USD';
      final options = <String, dynamic>{
        'key': key,
        'amount': order.amount, // already in paise
        'currency': order.currency,
        'order_id': order.orderId,
        'name': 'FG MANPOWER LLP',
        'description': 'International OTP Verification Fee',
        'timeout': 180,
        'theme': {'color': '#704AFA'},
        'prefill': {
          if (rawPhone.isNotEmpty) 'contact': '${dialCode.value}$rawPhone',
          if (_email != null) 'email': _email,
        },
        'notes': {'purpose': 'otp_charge'},
        // Country & Currency filtering:
        // International payments hide UPI, Netbanking, domestic wallets, EMI, PayLater
        if (!isDomesticInr)
          'method': {
            'netbanking': false,
            'card': true,
            'upi': false,
            'wallet': isUsd,
            'emi': false,
            'paylater': false,
          },
      };
      _razorpay.open(options);
    } catch (e) {
      if (kDebugMode) AppLog.d('[OtpCharges] open failed: $e');
      isLoading.value = false;
      CommonDialog.errorMessage(e.toString());
    }
  }

  Future<void> _payWithAppleIap() async {
    isLoading.value = true;
    try {
      await AppleIapService.instance.purchaseAndVerify(
        productId: 'com.fg.fgtracker.otp.charge',
        module: 'otp_charge',
        consumable: true,
        isOtpCharge: true,
        verifyPayload: {
          'otpChargeToken': _otpChargeToken ?? '',
        },
      );
      _expiryTimer?.cancel();
      isLoading.value = false;
      _goToOtpScreen();
    } catch (e) {
      isLoading.value = false;
      final msg = e.toString().replaceFirst('Exception: ', '');
      CommonDialog.errorMessage(
        msg.isNotEmpty ? msg : appL10n.otpCharges_paymentFailed,
      );
    }
  }

  Future<void> _handlePaymentSuccess(PlatformPaymentSuccess response) async {
    _expiryTimer?.cancel();
    // payment-success is idempotent, so retry network failures. If it never
    // gets through, the Razorpay webhook still sends the OTP.
    OtpChargePaymentResponse? result;
    for (var attempt = 1; attempt <= 3 && result == null; attempt++) {
      try {
        result = await OtpChargeRepo.paymentSuccess(
          razorpayOrderId: response.orderId ?? _orderId ?? '',
          razorpayPaymentId: response.paymentId ?? '',
          razorpaySignature: response.signature ?? '',
          otpChargeToken: _otpChargeToken ?? '',
        );
      } catch (e) {
        if (kDebugMode) AppLog.d('[OtpCharges] verify attempt $attempt: $e');
        if (attempt < 3) await Future.delayed(Duration(seconds: attempt * 2));
      }
    }
    isLoading.value = false;

    if (result == null) {
      Utils().fluttertoast(
          appL10n.otpCharges_paymentReceived);
      _goToOtpScreen();
      return;
    }
    if (result.status != true) {
      CommonDialog.errorMessage(result.message ??
          appL10n.otpCharges_verificationFailed);
      return;
    }
    _goToOtpScreen();
  }

  /// OTP has been sent by the backend, same args as the free login path
  void _goToOtpScreen() {
    Get.offNamed(Routes.OTPScreen, arguments: {
      'mobNo': phoneNumber.value,
      'countryCode': dialCode.value,
      'otpResend': _otpResend,
    });
  }

  Future<void> _handlePaymentError(PlatformPaymentFailure response) async {
    isLoading.value = false;
    final message = _errorMessageFor(response);
    if (_orderId != null) {
      try {
        await OtpChargeRepo.paymentFailed(
          razorpayOrderId: _orderId!,
          failureReason: response.message?.isNotEmpty == true
              ? response.message!
              : 'Payment cancelled',
        );
      } catch (e) {
        if (kDebugMode) AppLog.d('[OtpCharges] payment-failed call: $e');
      }
    }
    // Token ran out while Razorpay was open: retrying would fail too
    if (_tokenExpired) {
      _showSessionExpired();
      return;
    }
    // Stay here; tapping Pay again creates a fresh order
    CommonDialog.errorMessage(message);
  }

  String _errorMessageFor(PlatformPaymentFailure response) {
    if (kDebugMode) {
      AppLog.d(
          '[OtpCharges] error code=${response.code} message=${response.message}');
    }
    switch (response.code) {
      case 2:
        return appL10n.otpCharges_paymentCancelled;
      case 0:
        return appL10n.otpCharges_noInternet;
      case 6:
      case 3:
        return appL10n.otpCharges_updateApp;
      case 4:
        return appL10n.otpCharges_tryAgainMoment;
      default:
        return appL10n.otpCharges_paymentFailed;
    }
  }

  /// Back to login = "Change Number"
  void onBack() => Get.back();

  @override
  void onClose() {
    _expiryTimer?.cancel();
    _razorpay.clear();
    super.onClose();
  }
}
