import 'dart:async';
import 'dart:io';

import 'package:country_code_picker/country_code_picker.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/modules/auth/Auth_Widget/english_country_picker.dart';
import 'package:fgtracker/app/Core/theme/AppText.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/loading.dart';
import 'package:fgtracker/app/Core/util/app_log.dart';
import 'package:fgtracker/app/Data/Repositories/otp_charge_repo.dart';
import 'package:fgtracker/app/Model/otp_charge_model.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';

class Login_Controller extends GetxController {
  final mobNoController = TextEditingController();
  final loginKey = GlobalKey<FormState>();

  RxBool isLoading = false.obs;
  final selectedDialCode = '+91'.obs;
  final selectedCountryIso = 'IN'.obs;
  final selectedCountryName = 'India'.obs;
  bool _hasManualSelection = false;

  final mobileErrorText = ''.obs;
  final isTermsAccepted = false.obs;
  final termsErrorText = ''.obs;
  late FocusNode phoneFocusNode;

  void toggleTermsAccepted(bool? value) {
    isTermsAccepted.value = value ?? false;
    if (isTermsAccepted.value && termsErrorText.value.isNotEmpty) {
      termsErrorText.value = '';
    }
  }

  void checkAndDismissKeyboard(String value) {
    if (mobileErrorText.value.isNotEmpty) {
      mobileErrorText.value = '';
    }
    if (selectedDialCode.value == '+91' && value.trim().length >= 10) {
      phoneFocusNode.unfocus();
    } else if (value.trim().length >= 12) {
      phoneFocusNode.unfocus();
    }
  }

  bool validateMobile() {
    String number = mobNoController.text.trim();

    if (number.isEmpty) {
      mobileErrorText.value = AppText.mobNOIsRqrd;
      return false;
    }

    if (selectedDialCode.value == '+91') {
      if (number.length != 10) {
        mobileErrorText.value = "Please enter a valid 10-digit mobile number";
        return false;
      }
    } else {
      if (number.length < 7 || number.length > 15) {
        mobileErrorText.value = "Please enter a valid mobile number";
        return false;
      }
    }

    mobileErrorText.value = '';
    return true;
  }

  Future<void> login() async {
    final isMobileValid = validateMobile();
    final isFormValid = loginKey.currentState!.validate();
    if (!isTermsAccepted.value) {
      termsErrorText.value =
          "Please accept the Terms & Conditions and Privacy Policy";
    } else {
      termsErrorText.value = '';
    }

    if (!isMobileValid || !isFormValid || !isTermsAccepted.value) return;

    await _performLogin();
  }

  Future<void> _performLogin() async {
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      Loading().showloading();
      final mobNo = mobNoController.text.trim();
      dynamic param = {
        "MobileNo": mobNo,
        "countryCode": selectedDialCode.value,
        "Platform": Platform.isAndroid ? "android" : "ios",
      };

      var result = await OtpChargeRepo.sendOtp(param);
      Loading().dismissloading();
      if (result.status != true) {
        CommonDialog.errorMessage(result.message);
        return;
      }

      // Let the loading dialog finish popping before sliding in the next screen.
      await Future<void>.delayed(const Duration(milliseconds: 60));

      // Non-India number, 2nd login onwards: no SMS sent yet, pay first
      if (result.nextStep == OtpNextStep.showOtpChargeScreen &&
          result.otpCharge?.otpChargeToken != null) {
        Get.toNamed(Routes.OTP_CHARGES, arguments: {
          "mobNo": mobNo,
          "countryCode": selectedDialCode.value,
          "countryIso": selectedCountryIso.value,
          "countryName": selectedCountryName.value,
          "otpCharge": result.otpCharge,
          "loginInfo": result.loginInfo,
          "otpResend": result.otpResend,
        });
        return;
      }

      Get.toNamed(Routes.OTPScreen, arguments: {
        "mobNo": mobNo,
        "countryCode": selectedDialCode.value,
        "otpResend": result.otpResend,
      });
    } catch (e, stack) {
      AppLog.e("Login error: $e", error: e, stackTrace: stack);
      Loading().dismissloading();
      CommonDialog.errorMessage(e.toString());
    }
  }

  @override
  void onInit() {
    super.onInit();
    phoneFocusNode = FocusNode();
    _initCountrySelection();
  }

  /// Applies a country entry from `country_code_picker` by ISO code.
  /// Returns `true` if a matching country was found and applied.
  bool _applyCountryByIso(String? rawIso) {
    final iso = rawIso?.trim().toUpperCase();
    if (iso == null || iso.isEmpty) return false;
    final match = codes.cast<Map<String, String>?>().firstWhere(
          (c) => c?['code']?.toUpperCase() == iso,
          orElse: () => null,
        );
    if (match == null) return false;
    selectedCountryIso.value = match['code'] ?? 'IN';
    selectedDialCode.value = match['dial_code'] ?? '+91';
    selectedCountryName.value = CountrySearchHelper.englishName(match);
    return true;
  }

  void _setDefaultIndia() {
    selectedCountryIso.value = 'IN';
    selectedDialCode.value = '+91';
    selectedCountryName.value = 'India';
  }

  /// Persists the user's manual country selection and prevents any
  /// background location/locale detection from overriding it.
  void selectCountry(Map<String, String> country) {
    _hasManualSelection = true;
    selectedDialCode.value = country['dial_code'] ?? '+91';
    selectedCountryIso.value = country['code'] ?? 'IN';
    selectedCountryName.value = CountrySearchHelper.englishName(country);
    try {
      Global.storageServices.setString(
        PrefConst.loginCountryIso,
        selectedCountryIso.value,
      );
    } catch (_) {}
  }

  /// Initializes country code without any IP/network lookup:
  /// 1. Saved manual selection (never auto-overridden)
  /// 2. Device GPS/network location (via Geolocator + geocoding, VPN-immune)
  /// 3. Device locale fallback
  /// 4. India (+91) fallback
  Future<void> _initCountrySelection() async {
    try {
      final savedIso =
          Global.storageServices.get(PrefConst.loginCountryIso)?.toString();
      if (_applyCountryByIso(savedIso)) {
        _hasManualSelection = true;
        return;
      }
    } catch (_) {}

    // Start with India (+91) immediately while location is resolved.
    _setDefaultIndia();

    final locationIso = await _fetchCountryIsoFromLocation();
    if (_hasManualSelection) return;
    if (_applyCountryByIso(locationIso)) return;

    _detectInitialCountry();
  }

  Future<String?> _fetchCountryIsoFromLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled()
          .timeout(const Duration(seconds: 2));
      if (!serviceEnabled || _hasManualSelection) return null;

      var permission = await Geolocator.checkPermission()
          .timeout(const Duration(seconds: 2));
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission()
            .timeout(const Duration(seconds: 10));
      }
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return null;
      }
      if (_hasManualSelection) return null;

      Position? position = await Geolocator.getLastKnownPosition()
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      position ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 4),
        ),
      );
      if (_hasManualSelection) return null;

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      ).timeout(const Duration(seconds: 3));

      if (placemarks.isNotEmpty) {
        final iso = placemarks.first.isoCountryCode?.trim();
        if (iso != null && iso.isNotEmpty) return iso;
      }
    } catch (e) {
      AppLog.d('Location country detection skipped: $e');
    }
    return null;
  }

  /// Auto-detects the user's country from the device locale (no IP lookup),
  /// falling back to India (+91) if unavailable.
  void _detectInitialCountry([String? overrideIso]) {
    if (_hasManualSelection) return;
    try {
      final rawIso = overrideIso ??
          WidgetsBinding.instance.platformDispatcher.locale.countryCode;
      if (_applyCountryByIso(rawIso)) return;
    } catch (_) {}

    _setDefaultIndia();
  }

  /// Exposed for unit testing locale-based country detection.
  void detectCountryForTesting(String? iso) =>
      _detectInitialCountry(iso ?? '');

  /// Exposed for unit testing manual selection + auto-detect guard.
  bool get hasManualCountrySelection => _hasManualSelection;

  @override
  void dispose() {
    mobNoController.dispose();
    phoneFocusNode.dispose();
    super.dispose();
  }
}

class AuthController extends GetxController {
  var isAcceptedTerm = false.obs;

  void loadAcceptance(String phone) {
    String? val = Global.storageServices.get("${PrefConst.AcceptPolicy}_$phone");
    isAcceptedTerm.value = (val == "true");
  }

  void setAcceptance(String phone, bool value) {
    Global.storageServices.setString(
        "${PrefConst.AcceptPolicy}_$phone", value ? "true" : "false");
    isAcceptedTerm.value = value;
  }
}