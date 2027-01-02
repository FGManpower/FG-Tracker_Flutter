import 'package:fgtracker/app/Data/Services/web_auth_service.dart';
import 'package:fgtracker/app/global_widget/common_widget.dart';
import 'package:fgtracker/gen/fonts.gen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class LinkedDevicesScreen extends StatefulWidget {
  const LinkedDevicesScreen({super.key});

  @override
  State<LinkedDevicesScreen> createState() => _LinkedDevicesScreenState();
}

class _LinkedDevicesScreenState extends State<LinkedDevicesScreen> {
  static const Color _bg = Color(0xFFF4F1FA);
  static const Color _ink = Color(0xFF1E1B39);
  static const Color _secondary = Color(0xFF6B6880);
  static const Color _primary = Color(0xFF4A2EEA);
  static const Color _primarySoft = Color(0xFFEDE9FF);
  static const Color _border = Color(0xFFECE9F4);
  static const Color _danger = Color(0xFFB42318);
  static const Color _dangerSoft = Color(0xFFFEECEB);

  bool _loading = true;
  bool _pairing = false;
  List<Map<String, dynamic>> _sessions = [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _loading = true);
    try {
      final list = await WebAuthService.instance.fetchLinkedSessions();
      if (mounted) {
        setState(() => _sessions = list);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Could not load linked devices'),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openQrScanner() async {
    if (kIsWeb || _pairing) return;
    final scannedCode = await Get.to<String>(
      () => const _WebQrScannerPage(),
    );
    if (scannedCode == null || scannedCode.trim().isEmpty) return;

    setState(() => _pairing = true);
    try {
      final result = await WebAuthService.instance.pairWebDevice(
        qrToken: scannedCode.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: const Color(0xFF0F7B4A),
              content: Text(
                result['message']?.toString() ??
                    'FG-Tracker Web linked successfully',
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        await _loadSessions();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              backgroundColor: _danger,
              content: Text(
                'QR code is invalid or expired. Please refresh the QR on Web and scan again.',
                style: TextStyle(color: Colors.white),
              ),
            ),
          );
      }
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  Future<void> _revokeSession(String sessionId, String deviceName) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28.r),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 24.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60.w,
                height: 60.w,
                decoration: const BoxDecoration(
                  color: _dangerSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: _danger,
                  size: 28.sp,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Log out device?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interBold,
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              SizedBox(height: 8.h),
              Text(
                'Disconnect "$deviceName" from FG-Tracker Web?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: FontFamily.interRegular,
                  fontSize: 13.5.sp,
                  height: 1.45,
                  color: _secondary,
                ),
              ),
              SizedBox(height: 22.h),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46.h,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _ink,
                          side: const BorderSide(color: _border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            fontFamily: FontFamily.interSemiBold,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 10.w),
                  Expanded(
                    child: SizedBox(
                      height: 46.h,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _danger,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                        ),
                        child: Text(
                          'Log Out',
                          style: TextStyle(
                            fontFamily: FontFamily.interSemiBold,
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w600,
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
    if (confirm != true) return;

    try {
      await WebAuthService.instance.revokeWebSession(sessionId);
      await _loadSessions();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              behavior: SnackBarBehavior.floating,
              content: Text('Failed to unlink device'),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: trackerAppBar(
        context,
        'Linked Devices',
        onBack: () => Navigator.pop(context),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          color: _primary,
          onRefresh: _loadSessions,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 24.h),
            children: [
              Container(
                padding: EdgeInsets.all(20.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18.r),
                  border: Border.all(color: _border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64.w,
                      height: 64.w,
                      decoration: BoxDecoration(
                        color: _primarySoft,
                        borderRadius: BorderRadius.circular(18.r),
                      ),
                      child: Icon(
                        Icons.devices_rounded,
                        size: 32.sp,
                        color: _primary,
                      ),
                    ),
                    SizedBox(height: 14.h),
                    Text(
                      'Use FG-Tracker on Web',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.interBold,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 6.h),
                    Text(
                      'Scan the QR code on FG-Tracker Web to link your browser without logging out of this phone.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: FontFamily.interRegular,
                        fontSize: 13.sp,
                        height: 1.45,
                        color: _secondary,
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: 12.w,
                        vertical: 10.h,
                      ),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(12.r),
                        border: Border.all(color: _border),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 16.sp,
                            color: _primary,
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: Text(
                              'Your messages stay synced securely across linked browsers.',
                              style: TextStyle(
                                fontFamily: FontFamily.interMedium,
                                fontSize: 12.sp,
                                color: _secondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16.h),
                    Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14.r),
                      child: InkWell(
                        onTap: _pairing ? null : _openQrScanner,
                        borderRadius: BorderRadius.circular(14.r),
                        child: Ink(
                          height: 48.h,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _pairing
                                  ? [
                                      const Color(0xFF5B3DF5)
                                          .withValues(alpha: 0.6),
                                      const Color(0xFF3F25D8)
                                          .withValues(alpha: 0.6),
                                    ]
                                  : const [
                                      Color(0xFF5B3DF5),
                                      Color(0xFF3F25D8),
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(14.r),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_pairing)
                                SizedBox(
                                  width: 18.w,
                                  height: 18.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.qr_code_scanner_rounded,
                                  color: Colors.white,
                                  size: 20.sp,
                                ),
                              SizedBox(width: 8.w),
                              Text(
                                _pairing ? 'Linking...' : 'Link a Device',
                                style: TextStyle(
                                  fontFamily: FontFamily.interSemiBold,
                                  fontSize: 14.5.sp,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 22.h),
              Row(
                children: [
                  Text(
                    'DEVICE STATUS',
                    style: TextStyle(
                      fontFamily: FontFamily.interBold,
                      fontSize: 11.5.sp,
                      fontWeight: FontWeight.w700,
                      color: _secondary,
                      letterSpacing: 0.7,
                    ),
                  ),
                  if (_sessions.isNotEmpty) ...[
                    SizedBox(width: 8.w),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 2.h,
                      ),
                      decoration: BoxDecoration(
                        color: _primarySoft,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        '${_sessions.length}',
                        style: TextStyle(
                          fontFamily: FontFamily.interBold,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w700,
                          color: _primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              SizedBox(height: 10.h),
              if (_loading)
                Container(
                  padding: EdgeInsets.symmetric(
                    vertical: 26.h,
                    horizontal: 16.w,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: _border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: _primary,
                        ),
                      ),
                      SizedBox(height: 10.h),
                      Text(
                        'Checking linked devices...',
                        style: TextStyle(
                          fontFamily: FontFamily.interMedium,
                          fontSize: 12.5.sp,
                          color: _secondary,
                        ),
                      ),
                    ],
                  ),
                )
              else if (_sessions.isEmpty)
                Container(
                  padding: EdgeInsets.all(16.w),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16.r),
                    border: Border.all(color: _border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42.w,
                        height: 42.w,
                        decoration: BoxDecoration(
                          color: _primarySoft,
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                        child: Icon(
                          Icons.laptop_mac_rounded,
                          color: _primary,
                          size: 21.sp,
                        ),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'No linked devices',
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                                color: _ink,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              'No web browsers are currently linked.',
                              style: TextStyle(
                                fontFamily: FontFamily.interRegular,
                                fontSize: 12.sp,
                                color: _secondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                ..._sessions.map((s) {
                  final id = s['id']?.toString() ?? '';
                  final name = s['deviceName']?.toString() ?? 'Web Browser';
                  final lastActive = s['lastActiveAt']?.toString() ?? '';
                  return Container(
                    margin: EdgeInsets.only(bottom: 10.h),
                    padding: EdgeInsets.symmetric(
                      horizontal: 14.w,
                      vertical: 12.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16.r),
                      border: Border.all(color: _border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42.w,
                          height: 42.w,
                          decoration: BoxDecoration(
                            color: _primarySoft,
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Icon(
                            Icons.laptop_mac_rounded,
                            color: _primary,
                            size: 21.sp,
                          ),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FontFamily.interSemiBold,
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.w600,
                                  color: _ink,
                                ),
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                lastActive.isNotEmpty
                                    ? 'Last active: $lastActive'
                                    : 'Active session',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: FontFamily.interRegular,
                                  fontSize: 12.sp,
                                  color: _secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.w),
                        InkWell(
                          onTap: () => _revokeSession(id, name),
                          borderRadius: BorderRadius.circular(10.r),
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 12.w,
                              vertical: 7.h,
                            ),
                            decoration: BoxDecoration(
                              color: _dangerSoft,
                              borderRadius: BorderRadius.circular(10.r),
                            ),
                            child: Text(
                              'Log out',
                              style: TextStyle(
                                fontFamily: FontFamily.interSemiBold,
                                fontSize: 12.sp,
                                fontWeight: FontWeight.w600,
                                color: _danger,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

class _WebQrScannerPage extends StatefulWidget {
  const _WebQrScannerPage();

  @override
  State<_WebQrScannerPage> createState() => _WebQrScannerPageState();
}

class _WebQrScannerPageState extends State<_WebQrScannerPage> {
  final MobileScannerController _controller = MobileScannerController();
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'Scan QR Code',
          style: TextStyle(
            fontFamily: FontFamily.interSemiBold,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              if (_handled) return;
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue;
                if (raw != null && raw.contains('web-pair')) {
                  _handled = true;
                  Navigator.of(context).pop(raw);
                  return;
                }
              }
            },
          ),
          Center(
            child: Container(
              width: 240.w,
              height: 240.w,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20.r),
                border: Border.all(
                  color: const Color(0xFF5B3DF5),
                  width: 3,
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: EdgeInsets.all(24.w),
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(14.r),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Text(
                'Point your camera at the QR code on FG-Tracker Web',
                style: TextStyle(
                  fontFamily: FontFamily.interMedium,
                  color: Colors.white,
                  fontSize: 13.sp,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
