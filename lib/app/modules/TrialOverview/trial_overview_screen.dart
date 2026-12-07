import 'package:fgtracker/app/Data/Repositories/trial_overview_repo.dart';
import 'package:fgtracker/app/Model/trial_overview_model.dart';
import 'package:fgtracker/app/modules/home/Controller/home_controller.dart';
import 'package:fgtracker/app/routes/app_pages.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';

class TrialOverviewScreen extends StatefulWidget {
  /// Set to true right after new user registration so HomeController opens
  /// the Trial Overview screen immediately after setup.
  static bool pendingNewUserOverview = false;

  /// Prevents opening the reminder screen more than once per app session.
  static bool hasShownThisSession = false;

  const TrialOverviewScreen({super.key});

  @override
  State<TrialOverviewScreen> createState() => _TrialOverviewScreenState();
}

class _TrialOverviewScreenState extends State<TrialOverviewScreen> {
  TrialOverviewModel? _overview;
  bool _loading = true;
  String? _error;
  String? _startingModule;
  bool _isFromRegistration = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map) {
      if (args['overview'] is TrialOverviewModel) {
        _overview = args['overview'] as TrialOverviewModel;
        _loading = false;
      }
      _isFromRegistration = args['isFromRegistration'] == true;
    }
    _loadOverview(showSpinner: _overview == null);
  }

  Future<void> _loadOverview({bool showSpinner = true}) async {
    if (showSpinner && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await TrialOverviewRepo.getTrialOverview();
      if (!mounted) return;
      setState(() {
        _overview = data;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_overview == null) {
          _error = e.toString();
        }
      });
    }
  }

  Future<void> _startTrial(TrialModuleItem item) async {
    if (_startingModule != null) return;
    setState(() {
      _startingModule = item.module;
    });
    try {
      final res = await TrialOverviewRepo.startModuleTrial(item.module);
      final msg = res['message']?.toString() ??
          '7-day free trial started for ${item.name}!';
      Fluttertoast.showToast(msg: msg);
      await _loadOverview(showSpinner: false);
      if (Get.isRegistered<HomeController>()) {
        Get.find<HomeController>().fetchInitializeData();
      }
    } catch (e) {
      Fluttertoast.showToast(msg: e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _startingModule = null;
        });
      }
    }
  }

  void _continueToHome() {
    if (Navigator.of(context).canPop()) {
      Get.back();
    } else {
      Get.offAllNamed(Routes.Home_Screen);
    }
  }

  IconData _moduleIcon(String module) {
    switch (module) {
      case 'attendance':
        return Icons.fact_check_outlined;
      case 'walkie':
        return Icons.settings_voice_outlined;
      case 'safe_zone':
        return Icons.shield_outlined;
      case 'safe_route':
        return Icons.alt_route_rounded;
      case 'banner':
        return Icons.campaign_outlined;
      default:
        return Icons.widgets_outlined;
    }
  }

  Color _moduleAccent(String module) {
    switch (module) {
      case 'attendance':
        return const Color(0xFF0D9488);
      case 'walkie':
        return const Color(0xFF2563EB);
      case 'safe_zone':
        return const Color(0xFF7C3AED);
      case 'safe_route':
        return const Color(0xFFEA580C);
      case 'banner':
        return const Color(0xFFDB2777);
      default:
        return const Color(0xFF334155);
    }
  }

  Widget _buildHeaderBanner(TrialOverviewModel overview) {
    final bool hasActive = overview.hasAnyActiveTrial;
    final int remDays = overview.maxRemainingDays;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: hasActive
              ? const [Color(0xFF0F766E), Color(0xFF0D9488)]
              : const [Color(0xFF1E3A8A), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (hasActive ? const Color(0xFF0D9488) : const Color(0xFF2563EB))
                .withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasActive ? Icons.timer_outlined : Icons.card_giftcard_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      hasActive
                          ? 'ACTIVE FREE TRIAL • $remDays ${remDays == 1 ? 'DAY' : 'DAYS'} LEFT'
                          : '${overview.trialDays}-DAY FREE TRIAL',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            hasActive
                ? 'You are currently using a Free Trial'
                : _isFromRegistration
                    ? 'Welcome! Explore Your 7-Day Free Trial'
                    : '7-Day Free Trial Overview',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            hasActive
                ? '${overview.activeTrialCount} module ${overview.activeTrialCount == 1 ? 'trial is' : 'trials are'} active. Click Start Trial on any remaining module to activate its 7-day trial.'
                : 'Each trial-enabled module gives you 7 full days of free access. Your trial only starts when you click Start Trial.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusPill(TrialModuleItem item) {
    Color bg;
    Color fg;
    String label;

    switch (item.status) {
      case 'active':
        bg = const Color(0xFFDCFCE7);
        fg = const Color(0xFF15803D);
        label = 'Active • ${item.daysRemaining} ${item.daysRemaining == 1 ? 'day' : 'days'} left';
        break;
      case 'expired':
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
        label = 'Trial Expired';
        break;
      case 'subscribed':
        bg = const Color(0xFFEDE9FE);
        fg = const Color(0xFF6D28D9);
        label = 'Subscribed';
        break;
      case 'paid_only':
        bg = const Color(0xFFFCE7F3);
        fg = const Color(0xFFBE185D);
        label = 'Paid Plans';
        break;
      default:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        label = '${item.trialDays} Days Free Trial';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildModuleCard(TrialModuleItem item) {
    final accent = _moduleAccent(item.module);
    final isStarting = _startingModule == item.module;

    String? extraSubtitle;
    if (item.module == 'walkie' && item.isTrialActive) {
      final mins = (item.remainingSeconds / 60).ceil();
      extraSubtitle = 'Talk-time remaining: $mins min • ${item.daysRemaining}d left';
    } else if (item.isTrialActive) {
      extraSubtitle = 'Trial active • ${item.daysRemaining} ${item.daysRemaining == 1 ? 'day' : 'days'} remaining';
    } else if (item.isTrialExpired) {
      extraSubtitle = 'Your ${item.trialDays}-day free trial has ended.';
    } else if (!item.trialSupported) {
      extraSubtitle = 'Available via Banner ad plans (no free trial).';
    } else if (item.canStartTrial) {
      extraSubtitle = 'Not started yet • Click Start Trial to begin ${item.trialDays} days free.';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: item.isTrialActive
              ? accent.withValues(alpha: 0.45)
              : const Color(0xFFE2E8F0),
          width: item.isTrialActive ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_moduleIcon(item.module), color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.name,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildStatusPill(item),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.description,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (extraSubtitle != null) ...[
            const SizedBox(height: 10),
            Text(
              extraSubtitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: item.isTrialActive
                    ? const Color(0xFF15803D)
                    : item.isTrialExpired
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFF475569),
              ),
            ),
          ],
          if (item.canStartTrial) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 42,
              child: ElevatedButton.icon(
                onPressed: _startingModule != null ? null : () => _startTrial(item),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: isStarting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 20),
                label: Text(
                  isStarting ? 'Starting Trial...' : 'Start Trial (${item.trialDays} Days Free)',
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final overview = _overview;
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        title: const Text(
          'Trial Overview',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: Color(0xFF334155)),
          onPressed: _continueToHome,
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && overview == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 44, color: Color(0xFFEF4444)),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFF475569)),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => _loadOverview(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _loadOverview(showSpinner: false),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      if (overview != null) _buildHeaderBanner(overview),
                      const SizedBox(height: 18),
                      const Text(
                        'Modules',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (overview != null)
                        ...overview.modules.map(_buildModuleCard),
                    ],
                  ),
                ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: _continueToHome,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFCBD5E1)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Continue to Home',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
