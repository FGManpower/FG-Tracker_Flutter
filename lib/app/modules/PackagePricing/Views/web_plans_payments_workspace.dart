import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Data/Services/PermissionGate/web_permission_service.dart';
import 'package:fgtracker/app/config/web_l10n.dart';

enum _BannerFlowView {
  verifyStep1, // Screenshot 7
  bookSlotStep2, // Screenshot 6
  designStep3, // Screenshot 5
  reviewStep4, // Screenshot 4
  submittedStep5, // Screenshot 3
  myBanners, // Screenshot 2
}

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
  _BannerFlowView _view = _BannerFlowView.verifyStep1;

  bool _loading = true;
  Map<String, dynamic>? _trialOverview;
  List<Map<String, dynamic>> _packages = [];
  List<Map<String, dynamic>> _banners = [];
  String _notifStatus = 'unknown';
  String _mediaStatus = 'Not tested';

  // Step 2: Slot state
  int _selectedPlanIdx = 0; // 0: 7 days ₹70, 1: 14 days ₹140, 2: 14 days ₹499, 3: 30 days ₹300
  int _selectedSlide = 1;

  // Step 3: Design state
  final TextEditingController _headlineCtrl = TextEditingController(text: 'Mega Sale – Up to 30% OFF');
  final TextEditingController _descCtrl = TextEditingController(text: 'Electronics deals in Thane this week');
  final TextEditingController _linkCtrl = TextEditingController(text: 'https://example.com/mega-sale');
  String _tapAction = 'Website';
  String _ctaText = 'Shop now';

  // Step 4: Coupon state
  bool _couponApplied = true;

  // My banners filter
  int _myBannersFilter = 0; // 0=All, 1=Live, 2=In review, 3=Payment due
  Uint8List? _pickedBannerBytes;
  bool _submittingBanner = false;

  Future<void> _pickBannerImage(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(source: source);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _pickedBannerBytes = bytes);
    } catch (_) {}
  }

  Future<void> _submitBannerOrder() async {
    if (_submittingBanner) return;
    setState(() => _submittingBanner = true);
    final plan = _plans[_selectedPlanIdx];
    try {
      await _dio().post('banners', data: {
        'title': _headlineCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'targetScope': 'all',
        'slideNumber': _selectedSlide,
        'days': int.tryParse(plan.days.split(' ').first) ?? 7,
        'tapAction': _tapAction.toLowerCase(),
        'ctaText': _ctaText,
        'linkUrl': _linkCtrl.text.trim(),
      });
      await _loadData();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _submittingBanner = false;
        _view = _BannerFlowView.submittedStep5;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _notifStatus = WebPermissionService.instance.notificationPermission;
    _loadData();
  }

  @override
  void dispose() {
    _headlineCtrl.dispose();
    _descCtrl.dispose();
    _linkCtrl.dispose();
    super.dispose();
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

  static const _plans = [
    (days: '7 days', price: 70.0, perDay: '₹10/day', badge: ''),
    (days: '14 days', price: 140.0, perDay: '₹10/day', badge: 'Popular'),
    (days: '14 days', price: 499.0, perDay: 'Premium', badge: 'Premium'),
    (days: '30 days', price: 300.0, perDay: '₹10/day', badge: 'Best value'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: switch (_view) {
        _BannerFlowView.verifyStep1 => _buildVerifyStep1(),
        _BannerFlowView.bookSlotStep2 => _buildBookSlotStep2(),
        _BannerFlowView.designStep3 => _buildDesignStep3(),
        _BannerFlowView.reviewStep4 => _buildReviewStep4(),
        _BannerFlowView.submittedStep5 => _buildSubmittedStep5(),
        _BannerFlowView.myBanners => _buildMyBannersView(),
      },
    );
  }

  Widget _buildHeader({
    required String title,
    required String subtitle,
    VoidCallback? onBack,
    Widget? trailing,
  }) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onBack != null) ...[
              InkWell(
                onTap: onBack,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE6E8F0)),
                  ),
                  child: const Icon(Icons.arrow_back_rounded, size: 18, color: Color(0xFF5B4CE6)),
                ),
              ),
              const SizedBox(width: 14),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
              ],
            ),
          ],
        ),
        if (trailing != null) trailing,
      ],
    );
  }

  Widget _buildStepPill(int activeStep, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6E8F0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ...List.generate(5, (i) {
            final filled = i < activeStep;
            return Container(
              width: 14,
              height: 4,
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: filled ? const Color(0xFF5B4CE6) : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
          const SizedBox(width: 6),
          Text(
            '$label $activeStep/5',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6)),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 7: Banner Ads (Step 1 - Verify)
  // ---------------------------------------------------------------------------
  Widget _buildVerifyStep1() {
    final isMobile = MediaQuery.of(context).size.width < 920;

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF18144C),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const CircleAvatar(
                radius: 20,
                backgroundColor: Colors.white,
                child: Text('FG', style: TextStyle(color: Color(0xFF18144C), fontWeight: FontWeight.w800, fontSize: 13)),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pehle verify karo', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
                    SizedBox(height: 2),
                    Text('Chat mein 1 minute · Secured by Cashfree', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text('STEP 1', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const Text('BANNER AD PLANS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = isMobile ? 1 : 2;
            const spacing = 12.0;
            final w = (constraints.maxWidth - spacing * (cols - 1)) / cols;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: _plans.map((p) {
                return Container(
                  width: w,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFECEEF5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(p.days, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF4B5563))),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(10)),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.lock_outline_rounded, size: 11, color: Color(0xFF6B7280)),
                                SizedBox(width: 4),
                                Text('Locked', style: TextStyle(fontSize: 10.5, color: Color(0xFF6B7280), fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('₹${p.price.toInt()}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF131129))),
                      Text(p.perDay, style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 16, color: Color(0xFF6B7280)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Plans unlock after a quick advertiser check (GSTIN, PAN, or Aadhaar OTP for politicians).',
                  style: TextStyle(fontSize: 12, color: Color(0xFF4B5563)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Preserve Browser Permissions & DigiLocker KYC controls cleanly
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Notifications: $_notifStatus · Media: $_mediaStatus', style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
              TextButton(onPressed: _requestNotif, child: const Text('Allow Notifications')),
              TextButton(onPressed: _requestMedia, child: const Text('Test Mic/Cam')),
              OutlinedButton.icon(
                onPressed: _openDigiLockerKyc,
                icon: const Icon(Icons.verified_user_rounded, size: 16),
                label: const Text('DigiLocker KYC'),
              ),
            ],
          ),
        ),
      ],
    );

    final rightCol = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF131129).withValues(alpha: 0.05),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                decoration: const BoxDecoration(
                  color: Color(0xFF5B4CE6),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                ),
                child: const Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: Colors.white,
                      child: Text('FG', style: TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                    SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('FG Verify', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('Secured by Cashfree', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _chatBubble('Hi! Banner book karne se pehle 2-3 sawaal poochunga.', false),
                    _chatBubble('Ye ad kaun chala raha hai?', false),
                    _chatBubble('Mera business (GSTIN)', true),
                    _chatBubble('Badhiya! Apna 15-digit GSTIN bhejo.', false),
                    _chatBubble('27ABCDE1234F1Z5', true),
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFA7F3D0)),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.check_rounded, size: 15, color: Color(0xFF047857)),
                              SizedBox(width: 6),
                              Text('GSTIN verified', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                            ],
                          ),
                          SizedBox(height: 2),
                          Text('State code 27 · PAN ABCDE1234F', style: TextStyle(fontSize: 11.5, color: Color(0xFF065F46))),
                        ],
                      ),
                    ),
                    _chatBubble('Verification complete! Ab aap banner book kar sakte ho.', false),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        children: [
                          Expanded(child: Text('Verification complete', style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280)))),
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: Color(0xFFC4B5FD),
                            child: Icon(Icons.send_rounded, size: 14, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: () => setState(() => _view = _BannerFlowView.bookSlotStep2),
          icon: const Icon(Icons.arrow_forward_rounded, size: 17),
          label: const Text('Choose a plan', style: TextStyle(fontWeight: FontWeight.w700)),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF5B4CE6),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 13),
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Banner Ads',
            subtitle: 'Show your business in group chats',
            trailing: OutlinedButton.icon(
              onPressed: () => setState(() => _view = _BannerFlowView.myBanners),
              icon: const Icon(Icons.campaign_outlined, size: 17),
              label: const Text('My banner ads'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF5B4CE6),
                side: const BorderSide(color: Color(0xFF5B4CE6)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()))
          else if (isMobile) ...[
            leftCol,
            const SizedBox(height: 18),
            rightCol,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: leftCol),
                const SizedBox(width: 22),
                Expanded(flex: 5, child: rightCol),
              ],
            ),
          if (_packages.isNotEmpty || _trialOverview != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Packages synced: ${_packages.length} · Banners synced: ${_banners.length}',
                style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chatBubble(String text, bool isUser) {
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF5B4CE6) : const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          text,
          style: TextStyle(fontSize: 12.5, color: isUser ? Colors.white : const Color(0xFF131129)),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 6: Book Banner Slot (Step 2/5)
  // ---------------------------------------------------------------------------
  Widget _buildBookSlotStep2() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final plan = _plans[_selectedPlanIdx];
    final gst = plan.price * 0.18;
    final total = plan.price + gst;

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('How many days?', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
        const Text('₹10/day · Global · Slides 1–5', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(_plans.length, (i) {
            final p = _plans[i];
            final active = _selectedPlanIdx == i;
            return InkWell(
              onTap: () => setState(() => _selectedPlanIdx = i),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: active ? 290 : 185,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(colors: [Color(0xFF5B4CE6), Color(0xFF6D5DF6)])
                      : null,
                  color: active ? null : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFECEEF5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          active ? 'Selected' : p.days,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : const Color(0xFF131129),
                          ),
                        ),
                        if (!active && p.badge.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEDE9FE),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(p.badge, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF5B4CE6))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${p.price.toInt()}',
                      style: TextStyle(
                        fontSize: active ? 28 : 22,
                        fontWeight: FontWeight.w800,
                        color: active ? Colors.white : const Color(0xFF131129),
                      ),
                    ),
                    if (active)
                      Text('${p.days} · Dec 17 – Dec 23, 2026', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 22),
        const Text('Which slide?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Text('Global · All users', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: List.generate(5, (i) {
            final num = i + 1;
            final active = _selectedSlide == num;
            final isBusy = num == 3 || num == 5;
            return InkWell(
              onTap: isBusy ? null : () => setState(() => _selectedSlide = num),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 112,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: active ? const Color(0xFF5B4CE6) : const Color(0xFFECEEF5), width: active ? 1.5 : 1),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('$num', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: active ? const Color(0xFF5B4CE6) : const Color(0xFF131129))),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: active
                                ? const Color(0xFF5B4CE6)
                                : (isBusy ? const Color(0xFFF3F4F6) : const Color(0xFFDCFCE7)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            active ? 'Selected' : (isBusy ? 'Busy' : 'Free'),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w700,
                              color: active ? Colors.white : (isBusy ? const Color(0xFF6B7280) : const Color(0xFF15803D)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      num == 1 ? 'Shown first' : (isBusy ? 'Free soon' : 'Available now'),
                      style: const TextStyle(fontSize: 11, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );

    final rightCol = _buildSummaryColumn(
      rows: [
        ('Plan', plan.days),
        ('Dates', 'Dec 17 – Dec 23'),
        ('Slide', 'Slide $_selectedSlide'),
        ('Target', 'Global'),
        ('Plan price', '₹${plan.price.toStringAsFixed(2)}'),
        ('GST (18%)', '₹${gst.toStringAsFixed(2)}'),
      ],
      total: total,
      ctaLabel: 'Next: Banner',
      onCta: () => setState(() => _view = _BannerFlowView.designStep3),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Book Banner Slot',
            subtitle: 'Choose plan and slide',
            onBack: () => setState(() => _view = _BannerFlowView.verifyStep1),
            trailing: _buildStepPill(2, 'Slot'),
          ),
          const SizedBox(height: 20),
          if (isMobile) ...[leftCol, const SizedBox(height: 18), rightCol] else Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: leftCol),
              const SizedBox(width: 22),
              Expanded(flex: 4, child: rightCol),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 5: Design your banner (Step 3/5)
  // ---------------------------------------------------------------------------
  Widget _buildDesignStep3() {
    final isMobile = MediaQuery.of(context).size.width < 920;

    final leftCard = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Banner image', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
              Text('2:1 · 1200×600 · max 5 MB', style: TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 210,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF131129),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: _pickedBannerBytes == null
                    ? const LinearGradient(colors: [Color(0xFFFF7A3D), Color(0xFFF34F6C)])
                    : null,
                image: _pickedBannerBytes != null
                    ? DecorationImage(image: MemoryImage(_pickedBannerBytes!), fit: BoxFit.cover)
                    : null,
                border: Border.all(color: Colors.white70, width: 1.5),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.all(16),
              child: _pickedBannerBytes == null
                  ? const Text(
                      'Sale\nelectronics',
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(onPressed: () => _pickBannerImage(ImageSource.gallery), icon: const Icon(Icons.photo_outlined, size: 16), label: const Text('Gallery')),
              OutlinedButton.icon(onPressed: () => _pickBannerImage(ImageSource.camera), icon: const Icon(Icons.camera_alt_outlined, size: 16), label: const Text('Camera')),
              OutlinedButton.icon(onPressed: () => setState(() => _pickedBannerBytes = null), icon: const Icon(Icons.crop_rounded, size: 16), label: const Text('Re-crop')),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF6F7FB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tips', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                SizedBox(height: 4),
                Text('• Big, clear text\n• Logo in one corner\n• One offer, few words', style: TextStyle(fontSize: 12, color: Color(0xFF4B5563), height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );

    final rightCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('LIVE PREVIEW', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
        const SizedBox(height: 8),
        _buildBannerPreviewCard(),
        const SizedBox(height: 14),
        TextField(
          controller: _headlineCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'HEADLINE',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE6E8F0))),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descCtrl,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'DESCRIPTION (OPTIONAL)',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE6E8F0))),
          ),
        ),
        const SizedBox(height: 14),
        const Text('WHAT HAPPENS ON TAP?', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Website', 'WhatsApp', 'Phone call', 'Display only'].map((t) {
            final active = _tapAction == t;
            return ChoiceChip(
              label: Text(t),
              selected: active,
              onSelected: (_) => setState(() => _tapAction = t),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _linkCtrl,
          decoration: InputDecoration(
            labelText: 'LINK',
            suffixText: '✓ VALID',
            suffixStyle: const TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.w700, fontSize: 11),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('BUTTON TEXT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
            ...['Visit website', 'Shop now', 'Learn more'].map((b) {
              final active = _ctaText == b;
              return ChoiceChip(
                label: Text(b),
                selected: active,
                onSelected: (_) => setState(() => _ctaText = b),
              );
            }),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => setState(() => _view = _BannerFlowView.bookSlotStep2),
              style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
              child: const Text('Back'),
            ),
            const SizedBox(width: 12),
            ElevatedButton(
              onPressed: () => setState(() => _view = _BannerFlowView.reviewStep4),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B4CE6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
              child: const Text('→ Review'),
            ),
          ],
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Design your banner',
            subtitle: 'Image, text and tap action',
            onBack: () => setState(() => _view = _BannerFlowView.bookSlotStep2),
            trailing: _buildStepPill(3, 'Banner'),
          ),
          const SizedBox(height: 20),
          if (isMobile) ...[leftCard, const SizedBox(height: 18), rightCol] else Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: leftCard),
              const SizedBox(width: 22),
              Expanded(flex: 6, child: rightCol),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 4: Review & pay (Step 4/5)
  // ---------------------------------------------------------------------------
  Widget _buildReviewStep4() {
    final isMobile = MediaQuery.of(context).size.width < 900;
    final plan = _plans[_selectedPlanIdx];
    final discount = _couponApplied ? plan.price * 0.10 : 0.0;
    final gst = (plan.price - discount) * 0.18;
    final total = plan.price - discount + gst;

    final leftCol = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_couponApplied) ...[
          const Text('You saved ₹8.26!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const Text('FG10 applied.', style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
          const SizedBox(height: 14),
        ],
        _buildBannerPreviewCard(),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [plan.days, 'Slide $_selectedSlide', 'Dec 17–23', _tapAction, _ctaText]
              .map((c) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE6E8F0)),
                    ),
                    child: Text(c, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ))
              .toList(),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFF10B981)),
          ),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('COUPON · APPLIED', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFF047857))),
                    Text('FG10', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _couponApplied = !_couponApplied),
                child: Text(_couponApplied ? 'Remove' : 'Apply FG10', style: TextStyle(color: _couponApplied ? Colors.red : const Color(0xFF047857))),
              ),
            ],
          ),
        ),
      ],
    );

    final rightCol = _buildSummaryColumn(
      rows: [
        ('Plan subtotal', '₹${plan.price.toStringAsFixed(2)}'),
        if (_couponApplied) ('Coupon FG10', '-₹${discount.toStringAsFixed(2)}'),
        ('GST (18%)', '₹${gst.toStringAsFixed(2)}'),
      ],
      total: total,
      ctaLabel: _submittingBanner ? 'Processing...' : 'Pay ₹${total.toStringAsFixed(2)}',
      onCta: _submitBannerOrder,
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Review & pay',
            subtitle: 'Check your banner before paying',
            onBack: () => setState(() => _view = _BannerFlowView.designStep3),
            trailing: _buildStepPill(4, 'Pay'),
          ),
          const SizedBox(height: 20),
          if (isMobile) ...[leftCol, const SizedBox(height: 18), rightCol] else Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 7, child: leftCol),
              const SizedBox(width: 22),
              Expanded(flex: 4, child: rightCol),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 3: Banner submitted (Step 5/5)
  // ---------------------------------------------------------------------------
  Widget _buildSubmittedStep5() {
    final isMobile = MediaQuery.of(context).size.width < 920;

    final leftCard = Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEEF5)),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: Color(0xFFEDE9FE), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const CircleAvatar(
              radius: 24,
              backgroundColor: Color(0xFF5B4CE6),
              child: Icon(Icons.check_rounded, color: Colors.white, size: 26),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Purchase Successful!', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          const Text('Your banner has been submitted for Admin approval.', style: TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9FAFB),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payment Receipt · ₹74.34 (PAID)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                SizedBox(height: 6),
                Text('Payment ID: pay_UDk82mQx4LpT2a · Successful', style: TextStyle(fontSize: 12, color: Color(0xFF6B7280))),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: 'FG-Tracker Banner Receipt • ID: pay_UDk82mQx4LpT2a • Amount: ₹74.34 • Status: Successful'),
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Receipt copied to clipboard')),
                    );
                  }
                },
                icon: const Icon(Icons.share_outlined, size: 16),
                label: const Text('Share Receipt'),
                style: OutlinedButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
              ),
              ElevatedButton(
                onPressed: () => setState(() => _view = _BannerFlowView.myBanners),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B4CE6),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                ),
                child: const Text('→ View in My Ads'),
              ),
            ],
          ),
        ],
      ),
    );

    final rightCol = Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF5B4CE6), Color(0xFF4338CA)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AD PASS · SLIDE 1', style: TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('7 days · Dec 17 – Dec 23', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              SizedBox(height: 4),
              Text('Paid ₹74.34 · FG10', style: TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _buildBannerPreviewCard(),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("WHAT'S NEXT", style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
              SizedBox(height: 10),
              Text('1. Banner Submitted — Queued for Admin review.', style: TextStyle(fontSize: 12.5)),
              SizedBox(height: 6),
              Text('2. Admin Approval — Usually within a few hours.', style: TextStyle(fontSize: 12.5)),
              SizedBox(height: 6),
              Text('3. Goes live — Shown on Slide 1 from Dec 17 to Dec 23.', style: TextStyle(fontSize: 12.5)),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'Banner submitted',
            subtitle: 'Payment complete',
            trailing: _buildStepPill(5, 'Done'),
          ),
          const SizedBox(height: 20),
          if (isMobile) ...[leftCard, const SizedBox(height: 18), rightCol] else Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: leftCard),
              const SizedBox(width: 22),
              Expanded(flex: 5, child: rightCol),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SCREENSHOT 2: My banner ads
  // ---------------------------------------------------------------------------
  Widget _buildMyBannersView() {
    final isMobile = MediaQuery.of(context).size.width < 768;
    final sampleBanners = _banners.isNotEmpty
        ? _banners
        : [
            {'title': 'Mega Sale – Up to 30% OFF', 'status': 'In review', 'meta': '7 days · Slide 1 · Dec 17 – Dec 23 · Paid ₹74.34'},
            {'title': 'Diwali Offer – Free Delivery', 'status': 'Live', 'meta': '14 days · Slide 2 · Dec 10 – Dec 23 · 192 views · 7 taps'},
            {'title': 'New Store Opening – Thane', 'status': 'Payment due', 'meta': '7 days · Slide 4 · Not paid yet'},
          ];

    return SingleChildScrollView(
      padding: EdgeInsets.all(isMobile ? 16 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(
            title: 'My banner ads',
            subtitle: 'All your banners in one place',
            onBack: () => setState(() => _view = _BannerFlowView.verifyStep1),
            trailing: ElevatedButton.icon(
              onPressed: () => setState(() => _view = _BannerFlowView.bookSlotStep2),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Create banner'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5B4CE6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['All · ${sampleBanners.length}', 'Live · 1', 'In review · 1', 'Payment due · 1']
                .asMap()
                .entries
                .map((e) {
                  final active = _myBannersFilter == e.key;
                  return ChoiceChip(
                    label: Text(e.value),
                    selected: active,
                    onSelected: (_) => setState(() => _myBannersFilter = e.key),
                  );
                })
                .toList(),
          ),
          const SizedBox(height: 18),
          ...sampleBanners.where((b) {
            final s = (b['status'] ?? 'Live').toString().toLowerCase();
            if (_myBannersFilter == 1) return s.contains('live');
            if (_myBannersFilter == 2) return s.contains('review');
            if (_myBannersFilter == 3) return s.contains('due');
            return true;
          }).map((b) {
            final title = (b['title'] ?? b['businessName'] ?? 'Banner').toString();
            final status = (b['status'] ?? 'Live').toString();
            final meta = (b['meta'] ?? b['scope'] ?? '').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFECEEF5)),
              ),
              child: Row(
                children: [
                  Container(
                    width: isMobile ? 110 : 180,
                    height: 92,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(colors: [Color(0xFFFF7A3D), Color(0xFFF34F6C)]),
                    ),
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: status == 'Live' ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                status,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: status == 'Live' ? const Color(0xFF15803D) : const Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(meta, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            OutlinedButton(
                              onPressed: () => setState(() => _view = _BannerFlowView.designStep3),
                              child: const Text('Edit'),
                            ),
                            ElevatedButton(
                              onPressed: () => setState(() => _view = _BannerFlowView.bookSlotStep2),
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5B4CE6), foregroundColor: Colors.white),
                              child: Text(status == 'Payment due' ? 'Pay now' : 'Renew'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBannerPreviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(colors: [Color(0xFFFF7A3D), Color(0xFFF34F6C), Color(0xFFDD3B8B)]),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_headlineCtrl.text, style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(_descCtrl.text, style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Text(_ctaText, style: const TextStyle(color: Color(0xFFB8287C), fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 68,
            height: 68,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Container(decoration: BoxDecoration(color: const Color(0xFF1E1B4B), borderRadius: BorderRadius.circular(6))),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryColumn({
    required List<(String, String)> rows,
    required double total,
    required String ctaLabel,
    required VoidCallback onCta,
  }) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFECEEF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('SUMMARY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF6B7280))),
              const SizedBox(height: 10),
              ...rows.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(r.$1, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
                        Text(r.$2, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  )),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF5B4CE6), Color(0xFF6D5DF6)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Total payable', style: TextStyle(color: Colors.white70, fontSize: 12)),
              const SizedBox(height: 4),
              Text('₹${total.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const Text('GST included', style: TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onCta,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5B4CE6),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: Text(ctaLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }
}
