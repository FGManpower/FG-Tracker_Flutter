import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:fgtracker/app/Data/Repositories/Profile_Repo.dart';
import 'package:fgtracker/app/Data/Services/IncommingCallKit/callkit_service.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/app/Data/Services/app_version_service.dart';
import 'package:get/get.dart';
import '../../../Core/constant/pref_res.dart';

import '../../../Core/values/global.dart';
import '../../../Core/values/utility.dart';
import '../../../Model/ProfileRes.dart';
import '../../../Model/group_member_model.dart';
import '../../../routes/app_pages.dart';
import '../../../Core/global/launchedFromCall.dart';
import '../../../Core/constant/notification_holder.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import '../../../modules/Walkie-talkie/Services/walkie_notification_manager.dart';

class InitiateController extends GetxController
    with GetTickerProviderStateMixin {
  late AnimationController animationController;
  late Animation<double> scaleAnimation;
  late Animation<double> fadeAnimation;
  late Animation<double> pulseAnimation;

  Timer? _splashTimer;
  Future<ProfileRes>? _profilePrefetchFuture;

  void _prefetchUserProfileIfLoggedIn() {
    try {
      final token = Global.storageServices.getaccesstoken();
      final isRegistered = Global.storageServices.get(PrefConst.isRegistered);
      if (Utility.isNotNullEmptyOrFalse(token) && isRegistered == "true") {
        _profilePrefetchFuture ??=
            ProfileRepo.getProfileData().catchError((_) => ProfileRes());
      }
    } catch (_) {}
  }

  bool get _isCallOrWalkieActive {
    return CallKitService.instance.hasPendingAccept ||
        CallKitService.instance.hasPendingRecents ||
        CallSessionState.launchedFromCall ||
        CallSessionState.isCallActive ||
        WalkieLaunchTracker.fromWalkieCall ||
        WalkieNotificationManager.instance.isWalkieScreenActive.value ||
        GroupWalkieService.instance.currentGroupId != null ||
        Get.currentRoute == Routes.groupWalkieScreen ||
        Get.currentRoute == Routes.callScreen ||
        Get.currentRoute == Routes.groupCallingScreen;
  }

  @override
  void onInit() {
    super.onInit();
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );

    scaleAnimation = Tween<double>(begin: 2.0, end: 1.0).animate(
      CurvedAnimation(parent: animationController, curve: Curves.easeOutCubic),
    );

    fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.0, 0.3, curve: Curves.easeIn),
      ),
    );

    pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: animationController,
        curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
      ),
    );

    if (_isCallOrWalkieActive) {
      _splashTimer?.cancel();
      return;
    }

    animationController.forward();
    _prefetchUserProfileIfLoggedIn();

    // Non-blocking background check for Shorebird OTA patch (Mobile only)
    if (!kIsWeb) {
      try {
        final updater = ShorebirdUpdater();
        if (updater.isAvailable) {
          updater.checkForUpdate().then((status) {
            if (status == UpdateStatus.outdated) {
              updater.update().catchError((_) {});
            }
          }).catchError((_) {});
        }
      } catch (_) {}
    }

    Future.microtask(() async {
      // await CallKitService.instance.checkCallOnLaunch();

      if (_isCallOrWalkieActive) {
        _splashTimer?.cancel();
        return;
      }

      if (!kIsWeb && Platform.isIOS) {
        _splashTimer = Timer(const Duration(milliseconds: 350), () {
          if (AppShareService.instance.hasPendingShare) {
            checkLoginStatus();
          } else {
            _splashTimer = Timer(
              const Duration(milliseconds: 3650),
              () => checkLoginStatus(),
            );
          }
        });
      } else {
        _splashTimer = Timer(
          const Duration(seconds: 4),
          () => checkLoginStatus(),
        );
      }
    });
  }

  /// Compulsory permissions (Location Always + Precise + GPS, Notification),
  /// via the single source of truth. Never throws.
  Future<bool> _arePermissionsReady() async {
    try {
      if (!Get.isRegistered<PermissionGateService>()) {
        Get.put(PermissionGateService(), permanent: true);
      }
      final r = await PermissionGateService.to.check();
      return r.allowsAccess;
    } catch (_) {
      return false;
    }
  }

  Future<void> checkLoginStatus() async {
    if (_isCallOrWalkieActive ||
        (Get.currentRoute.isNotEmpty && Get.currentRoute != Routes.Splash)) {
      _splashTimer?.cancel();
      return;
    }

    if (kIsWeb) {
      final token = Global.storageServices.getaccesstoken();
      final isRegistered = Global.storageServices.get(PrefConst.isRegistered);
      if (Utility.isNotNullEmptyOrFalse(token) && isRegistered == "true") {
        Get.offAllNamed(Routes.Home_Screen);
      } else {
        Get.offAllNamed(Routes.webQrLogin);
      }
      return;
    }

    // 1. Force update check: If installed version < minVersion and forceUpdate is true, block app
    try {
      final isBlocked = await AppVersionService.instance.checkAndPromptUpdate();
      if (isBlocked) {
        _splashTimer?.cancel();
        return;
      }
    } catch (e) {
      debugPrint('[InitiateController] Version check error: $e');
    }

    if (!(!kIsWeb && Platform.isIOS && AppShareService.instance.hasPendingShare)) {
      await Future.delayed(const Duration(seconds: 1));
    }

    if (_isCallOrWalkieActive ||
        (Get.currentRoute.isNotEmpty && Get.currentRoute != Routes.Splash)) {
      _splashTimer?.cancel();
      return;
    }

    final token = Global.storageServices.getaccesstoken();
    final isRegistered = Global.storageServices.get(PrefConst.isRegistered);

    if (Utility.isNotNullEmptyOrFalse(token) && isRegistered == "true") {
      final permissionsReady = await _arePermissionsReady();

      if (_isCallOrWalkieActive ||
          (Get.currentRoute.isNotEmpty && Get.currentRoute != Routes.Splash)) {
        return;
      }

      if (permissionsReady) {
        if (_profilePrefetchFuture != null) {
          try {
            await _profilePrefetchFuture!
                .timeout(const Duration(milliseconds: 1200));
          } catch (_) {}
        }
        Get.offAllNamed(Routes.Home_Screen);
      } else {
        // Existing users: only the blocking screen, not the whole onboarding.
        Get.offAllNamed(Routes.permissionGate);
      }
      return;
    }

    final introDone = await Global.storageServices.getBool(PrefConst.introStatus);

    if (introDone == true) {
      Get.offAllNamed(Routes.Login);
    } else {
      Get.offAllNamed(Routes.Intro);
    }
  }

  @override
  void onClose() {
    _splashTimer?.cancel();
    animationController.dispose();
    super.onClose();
  }
}
