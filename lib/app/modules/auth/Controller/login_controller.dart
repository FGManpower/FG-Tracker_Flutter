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
import 'package:get/get.dart';

class Login_Controller extends GetxController {
  final mobNoController = TextEditingController();
  final loginKey = GlobalKey<FormState>();

  RxBool isLoading = false.obs;
  final selectedDialCode = '+91'.obs;
  final selectedCountryIso = 'IN'.obs;
  final selectedCountryName = 'India'.obs;

  final mobileErrorText = ''.obs;
  late FocusNode phoneFocusNode;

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
    if (!validateMobile()) return;
    if (!loginKey.currentState!.validate()) return;

    await _performLogin();
  }

  Future<void> _performLogin() async {
    try {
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
    _detectInitialCountry();
  }

  /// Auto-detects the user's country from the device locale (no permission needed),
  /// falling back to India (+91) if unavailable.
  void _detectInitialCountry([String? overrideIso]) {
    try {
      final rawIso = overrideIso ??
          WidgetsBinding.instance.platformDispatcher.locale.countryCode;
      final iso = rawIso?.trim().toUpperCase();
      if (iso != null && iso.isNotEmpty) {
        final match = codes.cast<Map<String, String>?>().firstWhere(
              (c) => c?['code']?.toUpperCase() == iso,
              orElse: () => null,
            );
        if (match != null) {
          selectedCountryIso.value = match['code'] ?? 'IN';
          selectedDialCode.value = match['dial_code'] ?? '+91';
          selectedCountryName.value = CountrySearchHelper.englishName(match);
          return;
        }
      }
    } catch (_) {}

    selectedCountryIso.value = 'IN';
    selectedDialCode.value = '+91';
    selectedCountryName.value = 'India';
  }

  /// Exposed for unit testing locale-based country detection.
  void detectCountryForTesting(String? iso) =>
      _detectInitialCountry(iso ?? '');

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