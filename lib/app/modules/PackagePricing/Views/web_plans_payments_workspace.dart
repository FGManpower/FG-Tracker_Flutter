import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/web_permission_service.dart';

class WebPlansPaymentsWorkspace extends StatefulWidget {
  const WebPlansPaymentsWorkspace({
    super.key,
    required this.webToken,
  });

  final String webToken;

  @override
  State<WebPlansPaymentsWorkspace> createState() =>
      _WebPlansPaymentsWorkspaceState();
}

class _WebPlansPaymentsWorkspaceState extends State<WebPlansPaymentsWorkspace> {
  bool _loading = true;
  Map<String, dynamic>? _trialOverview;
  List<Map<String, dynamic>> _packages = [];
  List<Map<String, dynamic>> _banners = [];
  String _notifStatus = 'unknown';
  String _mediaStatus = 'Not tested';

  @override
  void initState() {
    super.initState();
    _notifStatus = WebPermissionService.instance.notificationPermission;
    _loadData();
  }

  Dio _dio() {
    final d = ConstRes().sendRequest;
    d.options.headers['Authorization'] = 'Bearer ${widget.webToken}';
    return d;
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        _dio().get('trial/overview'),
        _dio().get('packages'),
        _dio().get('banners'),
      ]);

      final trialRaw = results[0].data;
      final pkgRaw = results[1].data;
      final bannerRaw = results[2].data;

      List<Map<String, dynamic>> parseList(dynamic raw, List<String> keys) {
        if (raw is List) {
          return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
        if (raw is Map) {
          for (final k in keys) {
            if (raw[k] is List) {
              return (raw[k] as List)
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList();
            }
          }
        }
        return [];
      }

      if (mounted) {
        setState(() {
          _trialOverview = trialRaw is Map ? Map<String, dynamic>.from(trialRaw) : null;
          _packages = parseList(pkgRaw, ['packages', 'data', 'modules']);
          _banners = parseList(bannerRaw, ['banners', 'data']);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestNotif() async {
    final status = await WebPermissionService.instance.requestNotifications();
    if (mounted) setState(() => _notifStatus = status);
  }

  Future<void> _requestMedia() async {
    final ok = await WebPermissionService.instance.requestMicAndCamera(video: true);
    if (mounted) {
      setState(() => _mediaStatus = ok ? 'Granted' : 'Denied or unavailable');
    }
  }

  Future<void> _openDigiLockerKyc() async {
    try {
      final res = await _dio().post('banners/kyc/personal/digilocker/create-url');
      final raw = res.data;
      final url = (raw is Map ? (raw['url'] ?? raw['data']?['url']) : null)?.toString();
      if (url != null && url.isNotEmpty) {
        await launchUrl(
          Uri.parse(url),
          webOnlyWindowName: '_blank',
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('KYC URL unavailable or already verified')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to start DigiLocker KYC')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Plans, Banners & Web Permissions',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadData,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Browser Permissions Card (Stage 4)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Browser Permissions (Stage 4)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.notifications_active_rounded, color: Color(0xFF7B61FF)),
                        title: const Text('Browser Notifications'),
                        subtitle: Text('Status: $_notifStatus'),
                        trailing: ElevatedButton(
                          onPressed: _requestNotif,
                          child: const Text('Allow'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 24),
                    Expanded(
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.mic_rounded, color: Color(0xFF7B61FF)),
                        title: const Text('Microphone & Camera'),
                        subtitle: Text('Status: $_mediaStatus'),
                        trailing: ElevatedButton(
                          onPressed: _requestMedia,
                          child: const Text('Test / Grant'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Razorpay Web Notice
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF3EEFD),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFD8CCFF)),
          ),
          child: const Text(
            'Web Checkout uses Razorpay Web JS (Apple IAP is iOS-only, while all existing Apple IAP & Razorpay entitlements stored on your account work automatically on Web).',
            style: TextStyle(fontSize: 13, color: Color(0xFF4C1D95)),
          ),
        ),
        const SizedBox(height: 16),

        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Packages & Entitlements', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_packages.isEmpty)
                    Text(
                      _trialOverview != null ? 'Trial overview synced.' : 'No packages returned.',
                      style: const TextStyle(color: Colors.black54),
                    )
                  else
                    ..._packages.map((p) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF7B61FF)),
                          title: Text((p['title'] ?? p['name'] ?? p['module'] ?? 'Module').toString()),
                          subtitle: Text((p['description'] ?? p['status'] ?? '').toString()),
                        )),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text('Active Banners (${_banners.length})', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                      OutlinedButton.icon(
                        onPressed: _openDigiLockerKyc,
                        icon: const Icon(Icons.verified_user_rounded, size: 18),
                        label: const Text('DigiLocker KYC (New Tab)'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_banners.isEmpty)
                    const Text('No banners loaded', style: TextStyle(color: Colors.black54))
                  else
                    ..._banners.take(5).map((b) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.campaign_rounded, color: Color(0xFF7B61FF)),
                          title: Text((b['title'] ?? b['businessName'] ?? 'Banner').toString()),
                          subtitle: Text((b['scope'] ?? b['status'] ?? '').toString()),
                        )),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
