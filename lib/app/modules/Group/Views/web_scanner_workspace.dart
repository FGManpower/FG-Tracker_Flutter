import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';

class WebScannerWorkspace extends StatefulWidget {
  const WebScannerWorkspace({
    super.key,
    required this.webToken,
    this.onGroupJoined,
  });

  final String webToken;
  final VoidCallback? onGroupJoined;

  @override
  State<WebScannerWorkspace> createState() => _WebScannerWorkspaceState();
}

class _WebScannerWorkspaceState extends State<WebScannerWorkspace>
    with WidgetsBindingObserver {
  MobileScannerController? _scannerController;
  final TextEditingController _manualCodeCtrl = TextEditingController();

  bool _isJoining = false;
  bool _scannerPaused = false;
  String? _lastCode;
  DateTime? _lastScanAt;
  String? _statusMessage;
  bool _statusIsError = false;
  String? _joinedGroupName;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initController();
  }

  void _initController() {
    _scannerController?.dispose();
    _scannerController = MobileScannerController(
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
      autoStart: true,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _scannerController;
    if (ctrl == null) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      ctrl.stop();
    } else if (state == AppLifecycleState.resumed && !_scannerPaused) {
      ctrl.start();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    try {
      _scannerController?.stop();
    } catch (_) {}
    _scannerController?.dispose();
    _scannerController = null;
    _manualCodeCtrl.dispose();
    super.dispose();
  }

  String? _extractGroupCode(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // 1. JSON payload e.g. {"groupCode": "..."}
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map) {
          final v = (decoded['groupCode'] ??
                  decoded['inviteCode'] ??
                  decoded['group_code'] ??
                  decoded['code'] ??
                  '')
              .toString()
              .trim();
          if (v.isNotEmpty) return v;
        }
      } catch (_) {
        return null;
      }
      return null;
    }

    // 2. URL payload e.g. https://fgtracker.in/join?groupCode=... or /group/<code>
    final uri = Uri.tryParse(trimmed);
    if (uri != null && (uri.hasScheme || trimmed.contains('://'))) {
      final q = uri.queryParameters['groupCode'] ??
          uri.queryParameters['inviteCode'] ??
          uri.queryParameters['code'] ??
          uri.queryParameters['group_code'];
      if (q != null && q.trim().isNotEmpty) return q.trim();

      final segs = uri.pathSegments.where((s) => s.trim().isNotEmpty).toList();
      if (segs.length >= 2 &&
          (segs[segs.length - 2].toLowerCase().contains('group') ||
              segs[segs.length - 2].toLowerCase() == 'join')) {
        return segs.last.trim();
      }
      // Reject arbitrary URLs that are not group invite links
      return null;
    }

    // 3. Raw invite code (single token without whitespace)
    if (RegExp(r'^[A-Za-z0-9_-]{4,128}$').hasMatch(trimmed)) {
      return trimmed;
    }
    return null;
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_isJoining || _scannerPaused) return;
    if (capture.barcodes.isEmpty) return;

    final rawValue = capture.barcodes.first.rawValue?.trim() ?? '';
    if (rawValue.isEmpty) return;

    final now = DateTime.now();
    if (_lastCode == rawValue &&
        _lastScanAt != null &&
        now.difference(_lastScanAt!).inSeconds < 3) {
      return;
    }
    _lastCode = rawValue;
    _lastScanAt = now;

    final code = _extractGroupCode(rawValue);
    if (code == null) {
      setState(() {
        _statusIsError = true;
        _joinedGroupName = null;
        _statusMessage = 'Invalid QR code. Please scan a valid FG Tracker Group Invite QR code.';
      });
      return;
    }

    await _joinWithCode(code);
  }

  Future<void> _joinWithCode(String code) async {
    if (_isJoining) return;
    setState(() {
      _isJoining = true;
      _scannerPaused = true;
      _statusMessage = null;
      _statusIsError = false;
      _joinedGroupName = null;
    });

    try {
      await _scannerController?.stop();
    } catch (_) {}

    try {
      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
      final res = await dio.post('joinGroup', data: {'groupCode': code});
      final body = res.data;
      final ok = body is Map && body['status'] == true;
      final msg = body is Map ? (body['message']?.toString() ?? '') : '';

      if (ok) {
        String groupName = '';
        if (body['data'] is Map) {
          final d = body['data'] as Map;
          groupName = (d['groupName'] ??
                  d['name'] ??
                  (d['group'] is Map ? d['group']['name'] : null) ??
                  '')
              .toString()
              .trim();
        }
        groupName = groupName.isEmpty
            ? (body['groupName']?.toString().trim() ?? 'the group')
            : groupName;

        if (!mounted) return;
        setState(() {
          _isJoining = false;
          _joinedGroupName = groupName;
          _statusIsError = false;
          _statusMessage =
              'Joined "$groupName" successfully. Group chat is available in the FG Tracker mobile app.';
        });
        _manualCodeCtrl.clear();
        widget.onGroupJoined?.call();
      } else {
        if (!mounted) return;
        setState(() {
          _isJoining = false;
          _statusIsError = true;
          _joinedGroupName = null;
          _statusMessage = msg.isNotEmpty
              ? msg
              : 'Could not join group. Please check the invite code.';
        });
      }
    } on DioException catch (e) {
      String errMsg = 'Failed to join group. Please try again.';
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        errMsg = data['message'].toString();
      } else if (e.message != null && e.message!.isNotEmpty) {
        errMsg = e.message!;
      }
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _statusIsError = true;
        _joinedGroupName = null;
        _statusMessage = errMsg;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isJoining = false;
        _statusIsError = true;
        _joinedGroupName = null;
        _statusMessage = 'Unexpected error: $e';
      });
    }
  }

  Future<void> _resumeScanner() async {
    setState(() {
      _scannerPaused = false;
      _statusMessage = null;
      _statusIsError = false;
      _joinedGroupName = null;
    });
    try {
      await _scannerController?.start();
    } catch (_) {
      _initController();
      if (mounted) setState(() {});
    }
  }

  Widget _buildCameraError(BuildContext context, MobileScannerException error) {
    final String title;
    final String detail;
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        title = 'Camera Permission Denied';
        detail =
            'Please allow camera access in your browser settings (lock icon in the address bar) and tap Retry.';
        break;
      case MobileScannerErrorCode.unsupported:
        title = 'Camera Unavailable';
        detail = kIsWeb
            ? 'Camera scanning requires HTTPS and a browser with camera support. You can also enter the invite code below.'
            : 'Camera is not supported on this device.';
        break;
      default:
        title = 'Could Not Start Camera';
        detail = error.errorDetails?.message ??
            'No camera was found or it is in use by another app. You can also enter the invite code below.';
        break;
    }

    return Container(
      color: const Color(0xFF131129),
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.videocam_off_rounded, color: Colors.white70, size: 48),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            detail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () {
              _initController();
              setState(() {});
            },
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry Camera'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 768;

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Group Invite Scanner',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF131129),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Scan a Group Invite QR code using your back camera (requires HTTPS) or enter the invite code manually.',
                style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 20),
              Container(
                height: isMobile ? 320 : 380,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: const Color(0xFF131129),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: _scannerPaused
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: _isJoining
                              ? const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CircularProgressIndicator(color: Colors.white),
                                    SizedBox(height: 12),
                                    Text(
                                      'Joining group...',
                                      style: TextStyle(color: Colors.white, fontSize: 14),
                                    ),
                                  ],
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _statusIsError
                                          ? Icons.error_outline_rounded
                                          : Icons.check_circle_outline_rounded,
                                      color: _statusIsError
                                          ? const Color(0xFFFCA5A5)
                                          : const Color(0xFF6EE7B7),
                                      size: 48,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      _joinedGroupName != null
                                          ? 'Joined "$_joinedGroupName"'
                                          : 'Scanner Paused',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: _resumeScanner,
                                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                                      label: const Text('Scan Another QR'),
                                    ),
                                  ],
                                ),
                        ),
                      )
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_scannerController != null)
                            MobileScanner(
                              controller: _scannerController!,
                              onDetect: _onDetect,
                              errorBuilder: _buildCameraError,
                            ),
                          IgnorePointer(
                            child: Center(
                              child: Container(
                                width: 210,
                                height: 210,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: const Color(0xFF7B61FF),
                                    width: 3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
              if (_statusMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _statusIsError
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _statusIsError
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _statusIsError
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_rounded,
                        color: _statusIsError
                            ? const Color(0xFFB91C1C)
                            : const Color(0xFF047857),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _statusIsError
                                ? const Color(0xFFB91C1C)
                                : const Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Or Enter Group Invite Code',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF131129),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _manualCodeCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Paste group invite code or link',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                            onSubmitted: (_) {
                              final code = _extractGroupCode(_manualCodeCtrl.text);
                              if (code != null) _joinWithCode(code);
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: _isJoining
                              ? null
                              : () {
                                  final code = _extractGroupCode(_manualCodeCtrl.text);
                                  if (code == null) {
                                    setState(() {
                                      _statusIsError = true;
                                      _statusMessage = 'Please enter a valid group invite code.';
                                    });
                                    return;
                                  }
                                  _joinWithCode(code);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF5B4CE6),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                          ),
                          child: const Text('Join Group'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
