import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Core/values/Dialog/Common_dialog.dart';
import 'package:fgtracker/app/Core/values/Utils.dart';
import 'package:fgtracker/app/Core/values/global.dart';
import 'package:fgtracker/app/Core/values/loading.dart';
import 'package:fgtracker/app/Core/values/bottomSheet.dart';
import 'package:fgtracker/app/Core/values/utility.dart';
import 'package:fgtracker/app/Data/Repositories/Auth_repo.dart';
import 'package:fgtracker/app/Model/ProfileRes.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_models.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../Data/Repositories/Profile_Repo.dart';

class RegistrationController extends GetxController {
  var isLoading = false.obs;
  var isChecked = false.obs;
  var selectedImage = ''.obs;
  var gender = "".obs;
  var phoneNumber = ''.obs;
  var phoneError = ''.obs;
  var hasExistingEmail = false.obs;

  final registerKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();

  UserData userData = UserData();
  Map<String, dynamic>? get arguments =>
      Get.arguments is Map ? (Get.arguments as Map).cast<String, dynamic>() : _arguments;
  Map<String, dynamic>? _arguments;

  @override
  void onInit() {
    super.onInit();
    _arguments = Get.arguments is Map ? (Get.arguments as Map).cast<String, dynamic>() : null;
    initFields();
  }

  @override
  void onReady() {
    super.onReady();
    final args = arguments;
    if (args?['type'] == "Update" || (Get.arguments is Map && (Get.arguments as Map)['type'] == "Update")) {
      _fetchLatestProfileForEdit();
    }
  }

  void initFields() {
    final args = arguments;
    final bool isUpdate = args?['type'] == "Update" ||
        (Get.arguments is Map && (Get.arguments as Map)['type'] == "Update");

    if (isUpdate) {
      if (args?['userData'] is UserData) {
        userData = args!['userData'];
      } else if (Get.arguments is Map && (Get.arguments as Map)['userData'] is UserData) {
        userData = (Get.arguments as Map)['userData'];
      }

      // 1. Full Name (Pre-filled from backend UserData, then storage)
      final name = (userData.name != null && userData.name!.isNotEmpty)
          ? userData.name!
          : (Global.storageServices.get(PrefConst.userName)?.toString() ?? "");
      if (name.isNotEmpty) nameController.text = name;

      // 2. Phone Number (Pre-filled from backend UserData, then storage, then args)
      final phone = (userData.mobileNo != null && userData.mobileNo!.isNotEmpty)
          ? userData.mobileNo!
          : (Global.storageServices.get(PrefConst.userPhone)?.toString() ??
          args?['mobNo']?.toString() ??
          "");
      if (phone.isNotEmpty) phoneController.text = phone;

      // 3. Email Address (Pre-filled directly from backend UserData, storage, or args)
      String email = "";
      if (userData.email != null &&
          userData.email!.trim().isNotEmpty &&
          userData.email!.trim().toLowerCase() != "null") {
        email = userData.email!.trim();
      } else if (args?['email'] != null &&
          args!['email'].toString().trim().isNotEmpty &&
          args['email'].toString().trim().toLowerCase() != "null") {
        email = args['email'].toString().trim();
      } else if (Get.arguments is Map &&
          (Get.arguments as Map)['email'] != null &&
          (Get.arguments as Map)['email'].toString().trim().isNotEmpty &&
          (Get.arguments as Map)['email'].toString().trim().toLowerCase() != "null") {
        email = (Get.arguments as Map)['email'].toString().trim();
      } else {
        final stored = Global.storageServices.get(PrefConst.userEmail)?.toString().trim() ?? "";
        if (stored.isNotEmpty && stored.toLowerCase() != "null") {
          email = stored;
        }
      }

      if (email.isNotEmpty && email.toLowerCase() != "null") {
        emailController.text = email;
        hasExistingEmail.value = true;
      } else if (emailController.text.trim().isNotEmpty &&
          emailController.text.trim().toLowerCase() != "null") {
        hasExistingEmail.value = true;
      } else {
        emailController.clear();
        hasExistingEmail.value = false;
      }

      // 4. Gender
      if (userData.gender != null && userData.gender.toString().isNotEmpty) {
        gender.value = userData.gender.toString();
      } else {
        gender.value = "male";
      }

      // Always fetch fresh backend profile directly via /getProfile API
      _fetchLatestProfileForEdit();
    } else {
      // Registration Mode
      final phone = args?['mobNo']?.toString() ??
          Global.storageServices.get(PrefConst.userPhone)?.toString() ??
          '';
      if (phone.isNotEmpty) phoneController.text = phone;

      emailController.clear();
      hasExistingEmail.value = false;
    }
  }

  Future<void> _fetchLatestProfileForEdit() async {
    try {
      var res = await ProfileRepo.getProfileData();
      if (res.status == true && res.data != null) {
        userData = res.data!;
        final remoteEmail = res.data!.email?.trim();
        if (remoteEmail != null &&
            remoteEmail.isNotEmpty &&
            remoteEmail.toLowerCase() != "null") {
          emailController.text = remoteEmail;
          Global.storageServices.setString(PrefConst.userEmail, remoteEmail);
          hasExistingEmail.value = true;
        } else if (emailController.text.trim().isNotEmpty &&
            emailController.text.trim().toLowerCase() != "null") {
          hasExistingEmail.value = true;
        } else {
          final saved = Global.storageServices.get(PrefConst.userEmail)?.toString().trim() ?? "";
          if (saved.isNotEmpty && saved.toLowerCase() != "null") {
            emailController.text = saved;
            hasExistingEmail.value = true;
          } else {
            emailController.clear();
            hasExistingEmail.value = false;
          }
        }
        if (res.data!.name != null && res.data!.name!.isNotEmpty) {
          nameController.text = res.data!.name!;
          Global.storageServices.setString(PrefConst.userName, res.data!.name!);
        }
        if (res.data!.mobileNo != null && res.data!.mobileNo!.isNotEmpty) {
          phoneController.text = res.data!.mobileNo!;
          Global.storageServices.setString(PrefConst.userPhone, res.data!.mobileNo!);
        }
        if (res.data!.gender != null && res.data!.gender.toString().isNotEmpty) {
          gender.value = res.data!.gender.toString();
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    super.dispose();
  }

  void pickImage(BuildContext context) {
    ModalImage bottomNavbar = ModalImage(
      isImageCroppable: true,
      onImageSelect: (path) async {
        if (Utility.isNotNullEmptyOrFalse(path)) {
          selectedImage.value = path;
          Navigator.pop(context);
        }
      },
    );
    bottomNavbar.mainBottomSheet(context);
  }

  Future<void> register(RegistrationController controller) async {
    if (registerKey.currentState!.validate()) {
      try {
        if (controller.gender.value == "") {
          CommonDialog.errorMessage(appL10n.registration_selectGenderError);
          return;
        }

        FocusManager.instance.primaryFocus?.unfocus();
        Loading().showloading();
        var result = await AuthRepo.Register(controller);
        if (result.status == true) {
          HomeController.pendingNewUserPackageOverview = true;
          HomeController.hasShownPackageOverviewThisSession = false;
          Global.storageServices.setString(PrefConst.isRegistered, "true");
          if (controller.emailController.text.trim().isNotEmpty) {
            Global.storageServices.setString(
              PrefConst.userEmail,
              controller.emailController.text.trim(),
            );
          } else {
            Global.storageServices.remove(PrefConst.userEmail);
          }
          if (controller.phoneController.text.trim().isNotEmpty) {
            Global.storageServices.setString(
              PrefConst.userPhone,
              controller.phoneController.text.trim(),
            );
          }
          _fetchAndSaveProfile(result.message.toString(),
            goToPermissionSetup: true,

          );
        } else {
          Loading().dismissloading();
          CommonDialog.errorMessage(result.message);
        }
      } catch (e) {
        Loading().dismissloading();
        CommonDialog.errorMessage(e.toString());
      }
    }
  }

  Future<void> updateProfile(RegistrationController controller) async {
    if (registerKey.currentState!.validate()) {
      try {
        FocusManager.instance.primaryFocus?.unfocus();
        Loading().showloading();
        var result = await AuthRepo.updateProfile(controller);
        if (result.status == true) {
          if (controller.emailController.text.trim().isNotEmpty) {
            controller.hasExistingEmail.value = true;
            Global.storageServices.setString(
              PrefConst.userEmail,
              controller.emailController.text.trim(),
            );
          }
          if (controller.phoneController.text.trim().isNotEmpty) {
            Global.storageServices.setString(
              PrefConst.userPhone,
              controller.phoneController.text.trim(),
            );
          }
          _fetchAndSaveProfile(result.message.toString());
        } else {
          Loading().dismissloading();
          CommonDialog.errorMessage(result.message);
        }
      } catch (e) {
        Loading().dismissloading();
        CommonDialog.errorMessage(e.toString());
      }
    }
  }

  Future<void> _fetchAndSaveProfile(
      String successMessage, {
        bool goToPermissionSetup = false,
      }) async {
    try {
      var profileData = await ProfileRepo.getProfileData();

      if (profileData.status == true) {
        Global.storageServices.setString(
          PrefConst.userName,
          profileData.data!.name ?? "Unknown",
        );

        Global.storageServices.setString(
          PrefConst.profileImage,
          profileData.data!.profileImage ?? "Unknown",
        );

        if (profileData.data?.email != null &&
            profileData.data!.email!.isNotEmpty &&
            profileData.data!.email != "null") {
          Global.storageServices.setString(
            PrefConst.userEmail,
            profileData.data!.email!,
          );
        } else {
          Global.storageServices.remove(PrefConst.userEmail);
        }

        if (profileData.data?.mobileNo != null &&
            profileData.data!.mobileNo!.isNotEmpty) {
          Global.storageServices.setString(
            PrefConst.userPhone,
            profileData.data!.mobileNo!,
          );
        }

        bool permissionsOk = false;
        if (goToPermissionSetup) {
          // Evaluate while loader is still visible so the screen never stalls
          // unmasked between dismissing the dialog and navigating.
          try {
            if (!Get.isRegistered<PermissionGateService>()) {
              Get.put(PermissionGateService(), permanent: true);
            }
            final r = await PermissionGateService.to.check().timeout(
              const Duration(seconds: 2),
              onTimeout: () =>
                  PermissionGateService.to.result.value ??
                  PermissionGateResult.error(PermissionGateService.to.flags),
            );
            permissionsOk = r.allowsAccess;
          } catch (_) {
            permissionsOk = false;
          }
        }

        FocusManager.instance.primaryFocus?.unfocus();
        Loading().dismissloading();
        Utils().fluttertoast(successMessage);
        // Let the loading dialog finish popping cleanly before starting the
        // full-stack route transition.
        await Future<void>.delayed(const Duration(milliseconds: 90));

        if (goToPermissionSetup) {
          if (permissionsOk) {
            Get.offAllNamed(Routes.Home_Screen);
          } else {
            Get.offAllNamed(Routes.permissionSetup);
          }
        } else {
          Get.offAllNamed(Routes.Home_Screen);
        }
      } else {
        Loading().dismissloading();
        CommonDialog.errorMessage(profileData.message);
      }
    } catch (e) {
      Loading().dismissloading();
      CommonDialog.errorMessage(e.toString());
    }
  }}