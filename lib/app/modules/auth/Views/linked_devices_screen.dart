import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:fgtracker/app/Data/Services/web_auth_service.dart';

class LinkedDevicesScreen extends StatefulWidget {
  const LinkedDevicesScreen({super.key});

  @override
  State<LinkedDevicesScreen> createState() => _LinkedDevicesScreenState();
}

class _LinkedDevicesScreenState extends State<LinkedDevicesScreen> {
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
        Get.snackbar(
          'Error',
          'Could not load linked devices',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openQrScanner() async {
    if (kIsWeb) return;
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
        Get.snackbar(
          'Linked',
          result['message']?.toString() ?? 'FG-Tracker Web linked successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: const Color(0xFF16A34A),
          colorText: Colors.white,
        );
        await _loadSessions();
      }
    } catch (e) {
      if (mounted) {
        Get.snackbar(
          'Link Failed',
          'QR code is invalid or expired. Please refresh the QR on Web and scan again.',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.shade700,
          colorText: Colors.white,
        );
      }
    } finally {
      if (mounted) setState(() => _pairing = false);
    }
  }

  Future<void> _revokeSession(String sessionId, String deviceName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out device?'),
        content: Text('Disconnect "$deviceName" from FG-Tracker Web?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await WebAuthService.instance.revokeWebSession(sessionId);
      await _loadSessions();
    } catch (_) {
      if (mounted) {
        Get.snackbar('Error', 'Failed to unlink device', snackPosition: SnackPosition.BOTTOM);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FC),
      appBar: AppBar(
        title: const Text('Linked Devices'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1E1A2E),
        elevation: 0.5,
      ),
      body: RefreshIndicator(
        onRefresh: _loadSessions,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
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
                  const Icon(
                    Icons.devices_rounded,
                    size: 56,
                    color: Color(0xFF7B61FF),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Use FG-Tracker on Web',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E1A2E),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Scan the QR code on FG-Tracker Web to link your browser without logging out of this phone.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _pairing ? null : _openQrScanner,
                      icon: _pairing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.qr_code_scanner_rounded),
                      label: Text(_pairing ? 'Linking...' : 'Link a Device'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7B61FF),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'DEVICE STATUS',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600,
                letterSpacing: 0.6,
              ),
            ),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_sessions.isEmpty)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'No web browsers are currently linked.',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              )
            else
              ..._sessions.map((s) {
                final id = s['id']?.toString() ?? '';
                final name = s['deviceName']?.toString() ?? 'Web Browser';
                final lastActive = s['lastActiveAt']?.toString() ?? '';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFF3EEFD),
                      child: Icon(Icons.laptop_mac_rounded, color: Color(0xFF7B61FF)),
                    ),
                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      lastActive.isNotEmpty ? 'Last active: $lastActive' : 'Active session',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: TextButton(
                      onPressed: () => _revokeSession(id, name),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Log out'),
                    ),
                  ),
                );
              }),
          ],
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
        title: const Text('Scan QR Code'),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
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
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(24),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Point your camera at the QR code on FG-Tracker Web',
                style: TextStyle(color: Colors.white, fontSize: 13),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
