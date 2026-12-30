import 'dart:developer';
import 'dart:io';

import 'package:fgtracker/app/Data/Services/Share/app_share_service.dart';
import 'package:fgtracker/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

class QrController extends GetxController {
  var groupCode = "".obs;
  final RxBool isSharing = false.obs;
  final RxBool isDownloading = false.obs;

  final ScreenshotController screenshotController = ScreenshotController();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const MethodChannel _fileSaverChannel =
      MethodChannel('com.fgtracker/file_saver');

  static const Color _brand = Color(0xFF4A2EEA);
  static const Color _navy = Color(0xFF1E1B39);
  static const Color _grey = Color(0xFF6B6880);

  Rect _shareOriginFromContext(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && !box.size.isEmpty) {
      final origin = box.localToGlobal(Offset.zero) & box.size;
      if (origin.width > 0 && origin.height > 0) {
        return origin;
      }
    }
    final size = MediaQuery.sizeOf(context);
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 1,
      height: 1,
    );
  }

  Future<bool> _needsDownloadPermission() async {
    if (Platform.isIOS) return true;
    if (Platform.isAndroid) {
      try {
        final legacy = await _fileSaverChannel
            .invokeMethod<bool>('needsLegacyStoragePermission');
        return legacy == true;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  Permission get _downloadPermission =>
      Platform.isIOS ? Permission.photosAddOnly : Permission.storage;

  Future<bool> hasDownloadPermission() async {
    if (!await _needsDownloadPermission()) return true;
    final status = await _downloadPermission.status;
    return status.isGranted || status.isLimited;
  }

  /// Ensures photo/storage permission when required (iOS add-only Photos;
  /// Android <= 28 storage; Android 10+ needs none).
  /// Returns `true` if granted, `false` otherwise, and triggers [onOpenedSettings]
  /// when the user chooses "Open Settings".
  Future<bool> _ensureDownloadPermission(
    BuildContext context, {
    VoidCallback? onOpenedSettings,
  }) async {
    if (!await _needsDownloadPermission()) return true;

    final perm = _downloadPermission;
    var status = await perm.status;
    if (status.isGranted || status.isLimited) return true;

    if (status.isPermanentlyDenied || status.isRestricted) {
      if (context.mounted) {
        await _showSettingsDialog(context, onOpenedSettings: onOpenedSettings);
      }
      return false;
    }

    if (!context.mounted) return false;
    final proceed = await _showPermissionDialog(
      context: context,
      icon: Icons.photo_library_outlined,
      title: Platform.isIOS ? 'Photo Access Needed' : 'Storage Access Needed',
      message: Platform.isIOS
          ? 'Allow FG Tracker to add this QR code image to your Photos.'
          : 'Allow FG Tracker to save this QR code image to your device.',
      primary: appL10n.common_continue,
      secondary: appL10n.common_notNow,
    );
    if (proceed != true) return false;

    status = await perm.request();
    if (status.isGranted || status.isLimited) return true;

    if (context.mounted) {
      await _showSettingsDialog(context, onOpenedSettings: onOpenedSettings);
    }
    return false;
  }

  Future<void> _showSettingsDialog(
    BuildContext context, {
    VoidCallback? onOpenedSettings,
  }) async {
    final open = await _showPermissionDialog(
      context: context,
      icon: Icons.settings_outlined,
      title: appL10n.permission_required,
      message: Platform.isIOS
          ? 'Photo library add access is turned off. Please enable Photos access in Settings to save QR codes.'
          : 'Storage access is turned off. Please enable it in Settings to save QR codes.',
      primary: appL10n.permission_openSettings,
      secondary: appL10n.common_cancel,
    );
    if (open == true) {
      onOpenedSettings?.call();
      await openAppSettings();
    }
  }

  Future<bool?> _showPermissionDialog({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String message,
    required String primary,
    required String secondary,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _brand.withValues(alpha: 0.12),
                ),
                child: Icon(icon, color: _brand, size: 30),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: _navy,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: _grey,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _brand,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          side: BorderSide(
                            color: _brand.withValues(alpha: 0.35),
                            width: 1.2,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            secondary,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 3,
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _brand,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            primary,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedback(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(message),
        ),
      );
  }

  Future<void> shareQrCode(
    BuildContext context,
    String groupCode,
  ) async {
    if (isSharing.value || isDownloading.value) return;
    final origin = _shareOriginFromContext(context);
    isSharing.value = true;
    try {
      await Future.delayed(const Duration(milliseconds: 120));
      final image = await screenshotController.capture(pixelRatio: 3.0);
      if (image == null) {
        log("Screenshot failed");
        isSharing.value = false;
        if (context.mounted) {
          _showFeedback(context, 'Unable to capture QR code. Please try again.');
        }
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final safeCode = groupCode.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final fileName = 'FG_Tracker_QR_$safeCode.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(image, flush: true);

      final String linksBlock =
          'Android: ${AppShareService.playStoreUrl}\niOS: ${AppShareService.appStoreUrl}';
      final String message =
          appL10n.group_qrShareMessage(groupCode, linksBlock);

      // Close loader before opening the native share sheet.
      isSharing.value = false;

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png', name: fileName)],
          text: message,
          sharePositionOrigin: origin,
        ),
      );
    } catch (e) {
      log("Error sharing QR code: $e");
      isSharing.value = false;
      if (context.mounted) {
        _showFeedback(context, 'Could not share QR code. Please try again.');
      }
    }
  }

  Future<void> downloadQrCode(
    BuildContext context, {
    VoidCallback? onOpenedSettings,
  }) async {
    if (isDownloading.value || isSharing.value) return;
    isDownloading.value = true;
    try {
      final allowed = await _ensureDownloadPermission(
        context,
        onOpenedSettings: onOpenedSettings,
      );
      if (!allowed) {
        isDownloading.value = false;
        return;
      }

      await Future.delayed(const Duration(milliseconds: 120));
      final image = await screenshotController.capture(pixelRatio: 3.0);
      if (image == null) {
        log("Screenshot capture failed");
        isDownloading.value = false;
        if (context.mounted) {
          _showFeedback(context, 'Unable to capture QR code. Please try again.');
        }
        return;
      }

      final directory = await getTemporaryDirectory();
      final safeCode =
          groupCode.value.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final filePath =
          '${directory.path}/FG_Tracker_QR_${safeCode}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File(filePath);
      await file.writeAsBytes(image, flush: true);

      await Gal.putImage(file.path);
      _showDownloadNotification(filePath);

      isDownloading.value = false;
      if (context.mounted) {
        _showFeedback(
          context,
          Platform.isIOS ? 'QR code saved to Photos' : 'QR code saved to Gallery',
        );
      }
      log("QR saved successfully");
    } catch (e) {
      log("Download Error: $e");
      isDownloading.value = false;
      if (context.mounted) {
        _showFeedback(context, 'Could not save QR code. Please try again.');
      }
    }
  }

  void _showDownloadNotification(String filePath) async {
    final AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'download_channel',
      appL10n.group_downloadChannelName,
      channelDescription: appL10n.group_downloadChannelDescription,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    final notificationDetails = NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      0,
      appL10n.group_qrSavedTitle,
      appL10n.group_qrSavedBody,
      notificationDetails,
      payload: filePath,
    );
  }

  Future<void> initializeNotifications() async {
    // Global FlutterLocalNotificationsPlugin is already initialized in
    // firebaseNotificationServices.initialized() with unified tap handling
    // (including file-path payloads via OpenFile.open). Do not re-initialize
    // here as that would overwrite the global onNotificationResponse handler.
  }

  Future<void> onNotificationClick(String? payload) async {
    if (payload != null) {
      await OpenFile.open(payload);
    }
  }
}
