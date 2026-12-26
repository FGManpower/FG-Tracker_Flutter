import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class SurroundingAudioPermissionService {
  // INTERNAL CONSENT STATE

  String? _activeConsentSessionId;

  DialogRoute<bool>? _activeConsentRoute;

  Timer? _consentTimer;

  bool _consentCancelled = false;

  // GETTERS

  bool get isConsentDialogOpen =>
      _activeConsentSessionId != null;

  String? get activeConsentSessionId =>
      _activeConsentSessionId;

  bool get isAppVisible =>
      WidgetsBinding.instance.lifecycleState ==
          AppLifecycleState.resumed;

  // CHECK MICROPHONE PERMISSION

  Future<bool> hasMicrophonePermission() async {
    return await Permission.microphone.isGranted;
  }

  // REQUEST MICROPHONE PERMISSION

  Future<bool> requestMicrophonePermission() async {
    if (!isAppVisible) {
      return false;
    }

    final status =
    await Permission.microphone.request();

    return status.isGranted;
  }

  // CHECK PERMANENTLY DENIED

  Future<bool>
  isMicrophonePermissionPermanentlyDenied() async {
    return await Permission.microphone
        .isPermanentlyDenied;
  }

  // OPEN APPLICATION SETTINGS

  Future<bool> openPermissionSettings() async {
    return await openAppSettings();
  }

  // CHECK NOTIFICATION PERMISSION

  Future<bool> hasNotificationPermission() async {
    return await Permission.notification.isGranted;
  }

  // REQUEST NOTIFICATION PERMISSION

  Future<bool> requestNotificationPermission() async {
    if (!isAppVisible) {
      return false;
    }

    final status =
    await Permission.notification.request();

    return status.isGranted;
  }

  // REQUEST SESSION-SPECIFIC LOCAL CONSENT

  // Future<bool> requestSessionConsent({
  //   required BuildContext context,
  //   required String parentName,
  //   required String sessionId,
  //   required bool Function() isSessionValid,
  //   Duration timeout = const Duration(seconds: 60),
  // }) async {
  //   if (!context.mounted ||
  //       !isAppVisible ||
  //       sessionId.trim().isEmpty ||
  //       timeout <= Duration.zero ||
  //       !isSessionValid()) {
  //     return false;
  //   }
  //
  //   // Prevent duplicate or overlapping dialogs.
  //
  //   if (isConsentDialogOpen) {
  //     return false;
  //   }
  //
  //   final navigator = Navigator.of(
  //     context,
  //     rootNavigator: true,
  //   );
  //
  //   if (!navigator.mounted) {
  //     return false;
  //   }
  //
  //   final displayName = parentName.trim().isEmpty
  //       ? 'Your parent'
  //       : parentName.trim();
  //
  //   _activeConsentSessionId = sessionId;
  //   _consentCancelled = false;
  //
  //   late final DialogRoute<bool> route;
  //
  //   route = DialogRoute<bool>(
  //     context: context,
  //     barrierDismissible: false,
  //     builder: (dialogContext) {
  //       return AlertDialog(
  //         icon: const Icon(
  //           Icons.mic_none_rounded,
  //           size: 36,
  //         ),
  //         title: const Text(
  //           'Surrounding Audio Request',
  //         ),
  //         content: Text(
  //           '$displayName is requesting to listen '
  //               'to your surrounding audio.\n\n'
  //               'If you allow this request, your microphone '
  //               'will be used to share live audio.\n\n'
  //               'People and sounds near you may also '
  //               'be heard.\n\n'
  //               'An active microphone indicator will '
  //               'be displayed during the session.\n\n'
  //               'You can decline this request or stop '
  //               'sharing at any time.',
  //         ),
  //         actions: [
  //           TextButton(
  //             onPressed: () {
  //               dismissSessionConsent(
  //                 sessionId: sessionId,
  //               );
  //             },
  //             child: const Text('Decline'),
  //           ),
  //           FilledButton(
  //             onPressed: () {
  //               if (_activeConsentSessionId !=
  //                   sessionId ||
  //                   _consentCancelled ||
  //                   !isAppVisible ||
  //                   !isSessionValid()) {
  //                 dismissSessionConsent(
  //                   sessionId: sessionId,
  //                 );
  //
  //                 return;
  //               }
  //
  //               if (route.isCurrent &&
  //                   navigator.mounted) {
  //                 navigator.pop(true);
  //               }
  //             },
  //             child: const Text('Allow'),
  //           ),
  //         ],
  //       );
  //     },
  //   );
  //
  //   _activeConsentRoute = route;
  //
  //   final stopwatch = Stopwatch()..start();
  //
  //   try {
  //     final resultFuture = navigator.push<bool>(
  //       route,
  //     );
  //
  //     // Automatically dismiss expired requests.
  //
  //     _consentTimer = Timer(
  //       timeout,
  //           () {
  //         dismissSessionConsent(
  //           sessionId: sessionId,
  //         );
  //       },
  //     );
  //
  //     final approved = await resultFuture;
  //
  //     // Revalidate after the dialog closes.
  //     // An expired or cancelled session cannot
  //     // receive local approval.
  //
  //     return approved == true &&
  //         !_consentCancelled &&
  //         _activeConsentSessionId == sessionId &&
  //         stopwatch.elapsed < timeout &&
  //         isAppVisible &&
  //         isSessionValid();
  //   } catch (_) {
  //     dismissSessionConsent(
  //       sessionId: sessionId,
  //     );
  //
  //     return false;
  //   } finally {
  //     stopwatch.stop();
  //
  //     if (identical(_activeConsentRoute, route)) {
  //       _consentTimer?.cancel();
  //       _consentTimer = null;
  //
  //       _activeConsentRoute = null;
  //       _activeConsentSessionId = null;
  //
  //       _consentCancelled = false;
  //     }
  //   }
  // }

  // DISMISS A SPECIFIC SESSION CONSENT DIALOG
  //
  // Used when:
  // - Session ends
  // - Session expires
  // - Parent cancels the request
  // - Another child device handles the request
  // - Socket disconnects
  // - Child disables sharing

  void dismissSessionConsent({
    required String sessionId,
  }) {
    if (_activeConsentSessionId != sessionId) {
      return;
    }

    _consentCancelled = true;

    _consentTimer?.cancel();
    _consentTimer = null;

    final route = _activeConsentRoute;

    if (route == null) {
      return;
    }

    final navigator = route.navigator;

    if (navigator == null ||
        !navigator.mounted ||
        !route.isActive) {
      return;
    }

    // Remove only the matching consent route.
    // Never accidentally close another screen
    // or an unrelated dialog.

    navigator.removeRoute(route);
  }

  // DISMISS ANY ACTIVE CONSENT DIALOG

  void dismissAllConsentDialogs() {
    final sessionId = _activeConsentSessionId;

    if (sessionId == null) {
      return;
    }

    dismissSessionConsent(
      sessionId: sessionId,
    );
  }

  // DISPOSE SERVICE

  void dispose() {
    dismissAllConsentDialogs();

    _consentTimer?.cancel();
    _consentTimer = null;
  }
}