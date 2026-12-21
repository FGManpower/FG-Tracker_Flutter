import 'package:fgtracker/app/Data/Repositories/child_repo.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Child/child_digilocker_webview_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import 'ChildDigilockerWebViewController.dart';

class ChildController extends GetxController {
  final isLoading = false.obs;
  final error = ''.obs;

  bool _closed = false;

  Future<ChildVerificationOutcome?> verifyAge({
    required String groupCode,
  }) async {
    if (isLoading.value) {
      if (kDebugMode) {
        debugPrint('[ChildVerification] Request already running');
      }
      return null;
    }

    final code = groupCode.trim();

    if (code.isEmpty) {
      error.value = 'Group code is required';
      return null;
    }

    error.value = '';
    isLoading.value = true;

    try {
      if (kDebugMode) {
        debugPrint('[ChildVerification] Starting verification');
      }

      final response = await ChildRepo.initiateAgeVerification(
        groupCode: code,
      );

      if (_closed) return null;

      final data = response.data;

      if (kDebugMode) {
        debugPrint(
          '[ChildVerification] Initiate response: '
          'success=${response.success}, '
          'hasData=${data != null}, '
          'hasSession=${data?.sessionId.isNotEmpty == true}, '
          'hasAuthorizationUrl='
          '${data?.authorizationUrl?.isNotEmpty == true}',
        );
      }

      if (!response.success || data == null || data.sessionId.isEmpty) {
        throw Exception(
          response.message ?? 'Could not start verification.',
        );
      }

      final uri = Uri.tryParse(data.authorizationUrl ?? '');

      if (uri == null ||
          uri.scheme != 'https' ||
          uri.host.isEmpty ||
          uri.userInfo.isNotEmpty) {
        throw Exception('Invalid DigiLocker authorization URL.');
      }

      if (kDebugMode) {
        debugPrint('[ChildVerification] Opening WebView');
      }

      final outcome = await Get.to<ChildVerificationOutcome>(
        () => ChildDigilockerWebViewScreen(
          authorizationUrl: uri.toString(),
          sessionId: data.sessionId,
          groupCode: groupCode,
        ),
      );

      if (_closed) return null;

      if (kDebugMode) {
        debugPrint(
          '[ChildVerification] WebView outcome: '
          '${outcome?.name ?? 'cancelled'}',
        );
      }

      switch (outcome) {
        case ChildVerificationOutcome.eligible:
          return outcome;

        case ChildVerificationOutcome.ineligible:
          error.value = 'The age eligibility requirement was not met.';
          return outcome;

        case ChildVerificationOutcome.failed:
          error.value = 'Verification failed or expired. Please try again.';
          return outcome;

        case ChildVerificationOutcome.incomplete:
        case null:
          error.value = 'Verification was not completed.';
          return outcome;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint(
          '[ChildVerification] Initiation error type: '
          '${e.runtimeType}',
        );
      }

      if (!_closed) {
        error.value = e.toString().replaceFirst('Exception: ', '');
      }

      return null;
    } finally {
      if (!_closed) {
        isLoading.value = false;
      }
    }
  }

  @override
  void onClose() {
    _closed = true;
    super.onClose();
  }
}
