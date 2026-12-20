import 'package:fgtracker/app/Core/constant/notification_holder.dart';
import 'package:fgtracker/app/Core/global/launchedFromCall.dart';
import 'package:fgtracker/app/Core/values/BottomSheets/pemission_bottomSheet.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/permission_gate_service.dart';
import 'package:fgtracker/app/Data/Services/Socket/Socket_Walkie-Talkie-Service.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Services/walkie_notification_manager.dart';
import 'package:fgtracker/app/modules/home/Controller/permission_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PermissionGuard {
  static bool _isSheetOpen = false;

  static bool get isCallOrWalkieActive {
    try {
      final route = Get.currentRoute;
      if (route == Routes.callScreen ||
          route == Routes.IncomingCallScreen ||
          route == Routes.groupCallingScreen ||
          route == Routes.groupIncomingCallScreen ||
          route == Routes.groupWalkieScreen ||
          route == Routes.permissionGate ||
          route == Routes.permissionSetup) {
        return true;
      }
      return CallSessionState.launchedFromCall ||
          CallSessionState.isCallActive ||
          WalkieLaunchTracker.fromWalkieCall ||
          WalkieNotificationManager.instance.isWalkieScreenActive.value ||
          GroupWalkieService.instance.currentGroupId != null;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> checkAndRequestAllPermissions(
      BuildContext context, {
        bool autoFetchLocation = false,
      }) async {
    if (_isSheetOpen || isCallOrWalkieActive) {
      return true;
    }
    if (Get.isRegistered<PermissionGateService>() &&
        PermissionGateService.to.isBusy) {
      return true;
    }

    final controller =
    Get.put(PermissionController());

    int step = await controller.getStartingStep();

    if (step < 2 && context.mounted && !isCallOrWalkieActive) {
      _isSheetOpen = true;
      try {
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          isDismissible: false,
          enableDrag: false,
          backgroundColor: Colors.transparent,
          builder: (_) => const PermissionBottomSheet(),
        );
      } finally {
        _isSheetOpen = false;
      }

      return false;
    }

    if (autoFetchLocation && context.mounted) {
    }

    return true;
  }
}