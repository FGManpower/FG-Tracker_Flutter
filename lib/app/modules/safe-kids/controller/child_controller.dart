import 'package:fgtracker/app/modules/safe-kids/views/child_digilocker_webview_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/Data/Repositories/child_repo.dart';


class ChildController extends GetxController {
  final groupCodeController = TextEditingController();
  final isLoading = false.obs;
  final error = ''.obs;
  bool _closed = false;

  Future<void> verifyAge() async {
    if (isLoading.value) return;
    final groupCode = groupCodeController.text.trim();
    if (groupCode.isEmpty) {
      error.value = 'Please enter the group code';
      return;
    }
    error.value = '';
    isLoading.value = true;
    try {
      final response = await ChildRepo.initiateAgeVerification(groupCode: groupCode);
      if (_closed) return;
      final data = response.data;
      if (!response.success || data == null || data.sessionId.isEmpty) {
        throw Exception(response.message ?? 'Could not start verification');
      }
      final uri = Uri.tryParse(data.authorizationUrl ?? '');
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty) {
        throw Exception('Invalid DigiLocker authorization URL');
      }
      // The backend must validate the provider URL against approved hostnames.
      final outcome = await Get.to<ChildVerificationOutcome>(
        () => ChildDigilockerWebViewScreen(
          authorizationUrl: uri.toString(), sessionId: data.sessionId,
        ),
      );
      if (_closed) return;
      switch (outcome) {
        case ChildVerificationOutcome.eligible:
          // Return the same code submitted for this session to the calling screen.
          // The caller invokes the existing join API; its backend must recheck.
          Get.back(result: groupCode);
          return;
        case ChildVerificationOutcome.ineligible:
          error.value = 'Only verified children under 18 are eligible.';
          break;
        case ChildVerificationOutcome.failed:
          error.value = 'Verification failed or expired. Please try again.';
          break;
        case ChildVerificationOutcome.incomplete:
        case null:
          error.value = 'Verification was not completed. Please try again.';
          break;
      }
    } catch (e) {
      if (!_closed) error.value = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (!_closed) isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _closed = true;
    groupCodeController.dispose();
    super.onClose();
  }
}
