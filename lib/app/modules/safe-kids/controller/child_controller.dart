import 'package:fgtracker/app/Data/Repositories/child_repo.dart';
import 'package:fgtracker/app/modules/safe-kids/views/child_digilocker_webview_screen.dart';
import 'package:get/get.dart';

class ChildController extends GetxController {
  final isLoading = false.obs;
  final error = ''.obs;

  bool _closed = false;

  Future<ChildVerificationOutcome?> verifyAge({
    required String groupCode,
  }) async {
    if (isLoading.value) return null;

    final code = groupCode.trim();

    if (code.isEmpty) {
      error.value = 'Group code is required.';
      return null;
    }

    error.value = '';
    isLoading.value = true;

    try {
      final response = await ChildRepo.initiateAgeVerification(
        groupCode: code,
      );

      if (_closed) return null;

      final data = response.data;

      if (!response.success ||
          data == null ||
          data.sessionId.isEmpty) {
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

      // The backend should also validate the provider URL against
      // Cashfree/DigiLocker's approved domains.
      final outcome = await Get.to<ChildVerificationOutcome>(
            () => ChildDigilockerWebViewScreen(
          authorizationUrl: uri.toString(),
          sessionId: data.sessionId,
        ),
      );

      if (_closed) return null;

      switch (outcome) {
        case ChildVerificationOutcome.eligible:
          return outcome;

        case ChildVerificationOutcome.ineligible:
          error.value = 'Only verified children under 18 are eligible.';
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