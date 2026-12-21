import 'dart:async';

import 'package:fgtracker/app/Data/Repositories/child_repo.dart';
import 'package:fgtracker/app/modules/Group/controller/Group_Controller.dart';
import 'package:fgtracker/app/modules/Group/controller/JoinGroup_Controller.dart';
import 'package:fgtracker/app/modules/safe-kids/views/Child/verification_success_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../views/Child/verification_unsuccessful_screen.dart';

enum ChildVerificationOutcome {
  eligible,
  ineligible,
  failed,
  incomplete,
}

class ChildDigilockerWebViewController extends GetxController
    with WidgetsBindingObserver {
  final String authorizationUrl;
  final String sessionId;
  final String callbackUrlPrefix;
  final String groupCode;

  ChildDigilockerWebViewController({
    required this.authorizationUrl,
    required this.sessionId,
    this.callbackUrlPrefix =
    'https://fgtracker.fgmanpower.co.in/digilocker-callback',
    required this.groupCode,
  });

  late final WebViewController webController;

  final joinController = Get.put(JoinGroupController());

  final progress = 0.obs;
  final statusMessage = RxnString();
  final timer = Rxn<Timer>();

  bool _checking = false;
  bool _finished = false;
  DateTime? _deadline;
  int _pollCount = 0;

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint('[ChildWebView] $message');
    }
  }

  @override
  void onInit() {
    super.onInit();

    WidgetsBinding.instance.addObserver(this);

    webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) {
            if (isClosed) return;

            progress.value = value;
          },
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null ||
                uri.scheme != 'https' ||
                uri.host.isEmpty ||
                uri.userInfo.isNotEmpty) {
              return NavigationDecision.prevent;
            }

            if (_isCallbackUrl(request.url)) {
              _debugLog('Configured callback detected');
              unawaited(_verifyAndClose());
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
          onWebResourceError: (error) {
            if (isClosed || error.isForMainFrame != true) {
              return;
            }

            _debugLog(
              'Main page error: code=${error.errorCode}',
            );

            statusMessage.value =
            'Could not load the page. Check your connection.';
          },
        ),
      )
      ..loadRequest(
        Uri.parse(authorizationUrl),
      );

    _startPolling();
  }

  bool _isCallbackUrl(String url) {
    final uri = Uri.tryParse(url);
    final callback = Uri.tryParse(callbackUrlPrefix);

    if (uri == null || callback == null) return false;

    return uri.scheme == 'https' &&
        callback.scheme == 'https' &&
        uri.host.toLowerCase() == callback.host.toLowerCase() &&
        uri.port == callback.port &&
        uri.path == callback.path;
  }

  void _startPolling() {
    timer.value?.cancel();

    _deadline = DateTime.now().add(
      const Duration(minutes: 2),
    );

    if (!isClosed) {
      statusMessage.value = null;
    }

    timer.value = Timer.periodic(
      const Duration(seconds: 3),
          (_) => _checkStatus(),
    );
  }

  void startPolling() => _startPolling();

  Future<void> _verifyAndClose() async {
    _debugLog('Callback received; checking backend status');
    if (_finished || isClosed) return;

    if (timer.value == null) _startPolling();

    await _checkStatus();
    if (_finished || isClosed) return;

    await Future.delayed(const Duration(milliseconds: 1500));
    await _checkStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && timer.value != null) {
      _checkStatus();
    }
  }

  Future<void> checkStatus() => _checkStatus();

  Future<void> _checkStatus() async {
    if (isClosed || _finished || _checking || timer.value == null) {
      return;
    }

    if (_deadline != null && DateTime.now().isAfter(_deadline!)) {
      timer.value?.cancel();
      timer.value = null;

      _debugLog('Polling timed out after $_pollCount checks');

      statusMessage.value = 'Status check timed out. You can check again.';

      return;
    }

    _checking = true;
    _pollCount++;

    try {
      _debugLog('Checking backend status; attempt=$_pollCount');

      final response = await ChildRepo.getAgeVerificationStatus(
        sessionId,
      );

      if (isClosed || _finished) return;

      final data = response.data;

      if (!response.success || data == null) {
        _debugLog(
          'Invalid status response: '
              'success=${response.success}, '
              'hasData=${data != null}',
        );

        statusMessage.value = response.message ?? 'Unable to check status.';

        return;
      }

      final status = data.status.toUpperCase();
      final category = data.ageCategory?.toUpperCase();

      _debugLog(
        'Status response: '
            'status=$status, '
            'isEligible=${data.isEligible}, '
            'category=${category ?? 'null'}',
      );

      if (status == 'VERIFIED') {
        if (data.isEligible == true && category == 'ELIGIBLE') {
          _finish(ChildVerificationOutcome.eligible);
          bool isJoined = await joinController.joinGroup(
            Get.context!,
            groupController: GroupController(),
            groupCode: groupCode,
            type: 'Qr',
          );
          if (isJoined) {
            Get.to(VerificationSuccessScreen());
          }
        } else if (data.isEligible == false && category == 'NOT_ELIGIBLE') {
          _finish(ChildVerificationOutcome.ineligible);
          Get.to(VerificationUnsuccessfulScreen());
        } else {
          timer.value?.cancel();
          timer.value = null;

          _debugLog('VERIFIED response has inconsistent eligibility');

          statusMessage.value =
          'Age eligibility was not confirmed by the server.';
        }
      } else if (status == 'FAILED' || status == 'EXPIRED') {
        _finish(ChildVerificationOutcome.failed);
        Get.to(VerificationUnsuccessfulScreen());
      } else if (status != 'PENDING') {
        timer.value?.cancel();
        timer.value = null;

        _debugLog('Unexpected status received');

        statusMessage.value = 'Unknown verification status.';
      } else if (statusMessage.value != null) {
        statusMessage.value = null;
      }
    } catch (e) {
      _debugLog(
        'Status request failed: errorType=${e.runtimeType}',
      );

      if (!isClosed && !_finished) {
        statusMessage.value = 'Unable to check status. Retrying…';
      }
    } finally {
      _checking = false;
    }
  }

  void _finish(ChildVerificationOutcome outcome) {
    if (isClosed || _finished) return;

    _finished = true;

    timer.value?.cancel();
    timer.value = null;
    _debugLog('Finishing WebView with outcome=${outcome.name}');
    Get.back(result: outcome);
  }

  @override
  void onClose() {
    _finished = true;
    timer.value?.cancel();

    WidgetsBinding.instance.removeObserver(this);

    super.onClose();
  }
}
