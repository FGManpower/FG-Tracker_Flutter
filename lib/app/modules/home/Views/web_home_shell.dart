import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';
import 'package:fgtracker/app/Data/Services/web_auth_service.dart';
import 'package:fgtracker/app/Model/banner_model.dart';
import 'package:fgtracker/app/config/responsive_layout.dart';
import 'package:fgtracker/app/config/web_l10n.dart';
import 'package:fgtracker/app/config/web_theme.dart';
import 'package:fgtracker/app/modules/Group/Views/web_scanner_workspace.dart';
import 'package:fgtracker/app/modules/home/Views/web_coming_soon_view.dart';
import 'package:fgtracker/app/modules/home/Views/web_settings_workspace.dart';

class WebHomeShell extends StatefulWidget {
  const WebHomeShell({super.key});

  @override
  State<WebHomeShell> createState() => _WebHomeShellState();
}

class _WebHomeShellState extends State<WebHomeShell> {
  // 0 = Home Dashboard, 1 = Chats, 2 = Status/Settings, 3 = Calls,
  // 4 = Plans & Banners, 5 = Live Map, 6 = Walkie, 7 = Attendance, 8 = Safe Zone
  int _selectedIndex = 0;
  int _homeSubView = 0; // 0=Dashboard, 1=Groups, 2=Online, 3=Members, 4=Private Mode
  bool _loadingInit = true;
  String _userName = 'FG Tracker User';
  String _userPhone = '';
  String _userProfileImage = '';
  String _webToken = '';
  String _userId = '';
  Map<String, dynamic>? _initData;
  String? _initError;
  List<Map<String, dynamic>> _liveRecentChats = [];
  List<Map<String, dynamic>> _liveAllMembers = [];
  List<BannerData> _homeBanners = [];
  bool _loadingBanners = true;
  final PageController _bannerPageCtrl = PageController();
  Timer? _bannerTimer;
  int _bannerIndex = 0;
  bool _isPrivateModeOn = false;
  bool _togglingPrivateMode = false;
  int _totalMembersCount = 0;
  int _onlineMembersCount = 0;
  int _privateMembersCount = 0;
  String? _pendingChatId;
  Map<String, dynamic>? _pendingChat;
  String? _pendingSearchQuery;
  bool _openSafePlans = false;
  StreamSubscription<String>? _revokedSub;
  StreamSubscription<Map<String, dynamic>>? _locSub;
  final TextEditingController _homeSearchCtrl = TextEditingController();

  final List<_NavItem> _topNavItems = const [
    _NavItem(index: 0, icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'home'),
    _NavItem(index: 9, icon: Icons.group_add_outlined, activeIcon: Icons.group_add_rounded, label: 'join_group'),
    _NavItem(index: 2, icon: Icons.motion_photos_on_outlined, activeIcon: Icons.motion_photos_on_rounded, label: 'status', enabled: false),
    _NavItem(index: 1, icon: Icons.chat_bubble_outline_rounded, activeIcon: Icons.chat_bubble_rounded, label: 'chats', enabled: false),
    _NavItem(index: 3, icon: Icons.call_outlined, activeIcon: Icons.call_rounded, label: 'calls', enabled: false),
    _NavItem(index: 4, icon: Icons.add_rounded, activeIcon: Icons.add_rounded, label: 'plans_ads', enabled: false),
  ];

  final List<_NavItem> _bottomNavItems = const [
    _NavItem(index: 10, icon: Icons.settings_outlined, activeIcon: Icons.settings_rounded, label: 'settings'),
    _NavItem(index: 5, icon: Icons.location_on_outlined, activeIcon: Icons.location_on_rounded, label: 'live_map', enabled: false),
    _NavItem(index: 6, icon: Icons.settings_input_antenna_rounded, activeIcon: Icons.settings_input_antenna_rounded, label: 'walkie', enabled: false),
    _NavItem(index: 7, icon: Icons.event_note_outlined, activeIcon: Icons.event_note_rounded, label: 'attendance', enabled: false),
    _NavItem(index: 8, icon: Icons.verified_user_outlined, activeIcon: Icons.verified_user_rounded, label: 'safe_zone', enabled: false),
  ];

  @override
  void initState() {
    super.initState();
    _revokedSub = WebSocketSyncService.instance.onSessionRevoked.listen((reason) {
      if (!mounted) return;
      Get.snackbar(
        'Session Ended',
        reason,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
      );
      _clearAndRedirectToQr();
    });
    _bootstrapWebSession();
  }

  Future<void> _bootstrapWebSession() async {
    setState(() {
      _loadingInit = true;
      _initError = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
      final uid = prefs.getString(PrefConst.userId) ?? '';
      if (token.isEmpty) {
        if (mounted) Get.offAllNamed('/web-qr-login');
        return;
      }

      _webToken = token;
      _userId = uid;
      _userName = prefs.getString(PrefConst.userName) ?? 'FG Tracker User';
      _userPhone = prefs.getString(PrefConst.userPhone) ?? '';
      _userProfileImage = prefs.getString(PrefConst.profileImage) ?? '';
      _isPrivateModeOn = !(prefs.getBool(PrefConst.locationSharing) ?? true);

      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer $token';

      final res = await dio.get('initialize');

      try {
        final profRes = await dio.get('getProfile');
        final pBody = profRes.data;
        final pData = pBody is Map && pBody['data'] is Map
            ? Map<String, dynamic>.from(pBody['data'] as Map)
            : (pBody is Map ? Map<String, dynamic>.from(pBody) : <String, dynamic>{});
        final pName = (pData['name'] ?? pData['Name'] ?? '').toString().trim();
        final pPhone = (pData['mobileNo'] ?? pData['MobileNo'] ?? pData['phone'] ?? '').toString().trim();
        final pImg = (pData['profileImage'] ?? pData['ProfileImage'] ?? pData['avatar'] ?? '').toString().trim();
        if (pName.isNotEmpty && pName.toLowerCase() != 'null') {
          _userName = pName;
          await prefs.setString(PrefConst.userName, pName);
        }
        if (pPhone.isNotEmpty && pPhone.toLowerCase() != 'null') {
          _userPhone = pPhone;
          await prefs.setString(PrefConst.userPhone, pPhone);
        }
        if (pImg.isNotEmpty && pImg.toLowerCase() != 'null') {
          _userProfileImage = pImg;
          await prefs.setString(PrefConst.profileImage, pImg);
        }
      } catch (_) {}

      List<BannerData> banners = [];
      try {
        final bannerRes = await dio.get('banners');
        final bRaw = bannerRes.data;
        if (bRaw is Map && bRaw['data'] is List) {
          banners = (bRaw['data'] as List)
              .whereType<Map>()
              .map((e) => BannerData.fromJson(Map<String, dynamic>.from(e)))
              .toList();
        }
      } catch (_) {}

      if (mounted) {
        setState(() {
          _initData = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : null;
          _liveRecentChats = [];
          _liveAllMembers = [];
          _homeBanners = banners;
          _bannerIndex = 0;
          _totalMembersCount = 0;
          _onlineMembersCount = 0;
          _privateMembersCount = 0;
          _loadingBanners = false;
          _loadingInit = false;
        });
        _startBannerAutoPlay();
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _clearAndRedirectToQr();
        return;
      }
      if (mounted) {
        setState(() {
          _initError = e.message ?? 'Failed to sync with backend';
          _loadingInit = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initError = e.toString();
          _loadingBanners = false;
          _loadingInit = false;
        });
      }
    }
  }

  void _startBannerAutoPlay() {
    _bannerTimer?.cancel();
    if (_homeBanners.length <= 1) return;
    _bannerTimer = Timer.periodic(const Duration(milliseconds: 3800), (_) {
      if (!mounted || !_bannerPageCtrl.hasClients || _homeBanners.length <= 1) return;
      final next = (_bannerIndex + 1) % _homeBanners.length;
      _bannerPageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _onBannerTap(BannerData banner) async {
    if (banner.id != null) {
      try {
        final dio = ConstRes().sendRequest;
        dio.options.headers['Authorization'] = 'Bearer $_webToken';
        dio.post('banners/${banner.id}/track', data: {'event': 'click'});
      } catch (_) {}
    }
    final url = banner.targetUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      final uri = Uri.tryParse(url);
      if (uri != null) {
        await launchUrl(uri, webOnlyWindowName: '_blank');
      }
    }
  }

  Future<void> _togglePrivateMode() async {
    if (_togglingPrivateMode) return;
    final nextPrivate = !_isPrivateModeOn;
    setState(() => _togglingPrivateMode = true);
    try {
      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer $_webToken';
      await dio.post('location-sharing/update', data: {
        'userId': int.tryParse(_userId) ?? _userId,
        'locationSharing': !nextPrivate,
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(PrefConst.locationSharing, !nextPrivate);
      if (mounted) {
        setState(() {
          _isPrivateModeOn = nextPrivate;
          _togglingPrivateMode = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextPrivate
                  ? 'Private Mode ON · Live location hidden/paused'
                  : 'Private Mode OFF · Live location active',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) setState(() => _togglingPrivateMode = false);
    }
  }

  Future<void> _clearAndRedirectToQr() async {
    WebSocketSyncService.instance.disconnectAll();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(PrefConst.STORAGE_USER_TOKEN_KEY);
    await prefs.remove(PrefConst.isRegistered);
    if (mounted) {
      Get.offAllNamed('/web-qr-login');
    }
  }

  Future<void> _logoutWebOnly() async {
    try {
      await WebAuthService.instance.logoutWebSession();
    } catch (_) {}
    await _clearAndRedirectToQr();
  }

  Future<void> _openNotificationsDialog() async {
    List<Map<String, dynamic>> items = [];
    try {
      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer $_webToken';
      final res = await dio.get('notifications');
      final raw = res.data;
      final list = raw is Map && raw['data'] is List
          ? raw['data'] as List
          : (raw is List ? raw : <dynamic>[]);
      items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {}

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Notifications & Legal'),
        content: SizedBox(
          width: 440,
          height: 360,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: items.isEmpty
                    ? const Center(child: Text('No recent notifications'))
                    : ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final n = items[i];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.notifications_rounded, color: Color(0xFF5B4CE6)),
                            title: Text((n['title'] ?? 'Notification').toString()),
                            subtitle: Text(
                              (n['body'] ?? n['message'] ?? '').toString(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
              ),
              const Divider(),
              const Text(
                'Legal: FG-Tracker Web operates as a linked companion session under your primary Mobile account and Global Privacy Policy.',
                style: TextStyle(fontSize: 11, color: Colors.black54),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _revokedSub?.cancel();
    _locSub?.cancel();
    _bannerTimer?.cancel();
    _bannerPageCtrl.dispose();
    _homeSearchCtrl.dispose();
    super.dispose();
  }

  Widget _buildSidebar(BuildContext context) {
    final initial = _userName.trim().isNotEmpty ? _userName.trim()[0].toUpperCase() : 'F';
    return Container(
      width: 72,
      color: const Color(0xFF131129),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          // FG Tracker App Logo
          InkWell(
            onTap: () => setState(() => _selectedIndex = 0),
            borderRadius: BorderRadius.circular(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 42,
                height: 42,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 22),
          ..._topNavItems.map(_buildRailIcon),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Container(
              width: 28,
              height: 1,
              color: Colors.white.withValues(alpha: 0.14),
            ),
          ),
          ..._bottomNavItems.map(_buildRailIcon),
          const Spacer(),
          PopupMenuButton<String>(
            tooltip: _userPhone.isNotEmpty ? '$_userName ($_userPhone)' : _userName,
            offset: const Offset(60, -20),
            onSelected: (val) {
              if (val == 'settings') {
                setState(() => _selectedIndex = 10);
              } else if (val == 'notifications') {
                _openNotificationsDialog();
              } else if (val == 'logout') {
                _logoutWebOnly();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Settings & Profile'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'notifications',
                child: Row(
                  children: [
                    Icon(Icons.notifications_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Notifications & Legal'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout_rounded, size: 18, color: Colors.red),
                    SizedBox(width: 10),
                    Text('Log out Web session', style: TextStyle(color: Colors.red)),
                  ],
                ),
              ),
            ],
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: const Color(0xFF4E5A73),
                  child: _resolveUserAvatarUrl(_userProfileImage).isNotEmpty
                      ? ClipOval(
                          child: Image.network(
                            _resolveUserAvatarUrl(_userProfileImage),
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Text(
                              initial,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          initial,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                ),
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFF131129), width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _resolveUserAvatarUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty || s.toLowerCase() == 'null' || s.toLowerCase() == 'unknown') {
      return '';
    }
    if (s.startsWith('http://') || s.startsWith('https://')) return s;
    final base = ConstRes.aImageBaseUrl.endsWith('/')
        ? ConstRes.aImageBaseUrl
        : '${ConstRes.aImageBaseUrl}/';
    return '$base${s.startsWith('/') ? s.substring(1) : s}';
  }

  void _showComingSoonNotice(String featureLabel) {
    if (!mounted) return;
    final lower = featureLabel.toLowerCase();
    int targetIdx = 1;
    if (lower.contains('plan') || lower.contains('ad')) targetIdx = 4;
    if (lower.contains('call')) targetIdx = 3;
    if (lower.contains('map')) targetIdx = 5;
    if (lower.contains('walkie')) targetIdx = 6;
    if (lower.contains('attend')) targetIdx = 7;
    if (lower.contains('safe')) targetIdx = 8;
    setState(() {
      _homeSubView = 0;
      _selectedIndex = targetIdx;
    });
  }

  Widget _buildRailIcon(_NavItem item) {
    final isSelected = _selectedIndex == item.index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Tooltip(
        message: item.enabled
            ? WebL10n.tr(context, item.label)
            : '${WebL10n.tr(context, item.label)} (${WebL10n.tr(context, 'coming_soon')})',
        preferBelow: false,
        child: InkWell(
          onTap: () => setState(() {
            _selectedIndex = item.index;
            if (item.index == 0) _homeSubView = 0;
          }),
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: isSelected
                  ? const LinearGradient(
                      colors: [Color(0xFF6B59F7), Color(0xFF5B4CE6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              borderRadius: BorderRadius.circular(12),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF5B4CE6).withValues(alpha: 0.45),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(
                  isSelected ? item.activeIcon : item.icon,
                  size: 21,
                  color: !item.enabled && !isSelected
                      ? Colors.white.withValues(alpha: 0.45)
                      : (isSelected ? Colors.white : Colors.white.withValues(alpha: 0.78)),
                ),
                if (!item.enabled)
                  Positioned(
                    right: -8,
                    bottom: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                      decoration: BoxDecoration(
                        color: const Color(0xFF312E81),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white24, width: 0.6),
                      ),
                      child: const Text(
                        'SOON',
                        style: TextStyle(fontSize: 6.5, fontWeight: FontWeight.w700, color: Colors.white70),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveWorkspace() {
    void goHome() => setState(() {
          _homeSubView = 0;
          _selectedIndex = 0;
        });

    switch (_selectedIndex) {
      case 0:
        return _buildHomeDashboard();
      case 2:
        return WebComingSoonView(feature: WebComingSoonFeature.status, onGoHome: goHome);
      case 9:
        return WebScannerWorkspace(webToken: _webToken);
      case 10:
        return WebSettingsWorkspace(
          webToken: _webToken,
          userId: _userId,
          initialName: _userName,
          initialPhone: _userPhone,
          isPrivateModeOn: _isPrivateModeOn,
          onLogout: _logoutWebOnly,
          onAccountDeleted: _clearAndRedirectToQr,
          onNotificationsTap: _openNotificationsDialog,
          onProfileUpdated: (name, phone) {
            if (!mounted) return;
            setState(() {
              if (name.isNotEmpty) _userName = name;
              if (phone.isNotEmpty) _userPhone = phone;
            });
          },
          onPrivateModeChanged: (nextPrivate) {
            if (!mounted) return;
            setState(() => _isPrivateModeOn = nextPrivate);
          },
        );
      case 1:
        return WebComingSoonView(feature: WebComingSoonFeature.chats, onGoHome: goHome);
      case 3:
        return WebComingSoonView(feature: WebComingSoonFeature.calls, onGoHome: goHome);
      case 4:
        return WebComingSoonView(feature: WebComingSoonFeature.plansAds, onGoHome: goHome);
      case 5:
        return WebComingSoonView(feature: WebComingSoonFeature.liveMap, onGoHome: goHome);
      case 6:
        return WebComingSoonView(feature: WebComingSoonFeature.walkie, onGoHome: goHome);
      case 7:
        return WebComingSoonView(feature: WebComingSoonFeature.attendance, onGoHome: goHome);
      case 8:
        return WebComingSoonView(feature: WebComingSoonFeature.safeZone, onGoHome: goHome);
      default:
        return _buildHomeDashboard();
    }
  }

  Widget _buildHomeDashboard() {
    if (_homeSubView != 0) {
      return _buildHomeSubView();
    }
    final isLarge = ResponsiveLayout.isLargeScreen(context);
    final isMobile = !isLarge;
    final isTablet = ResponsiveLayout.isTabletWidth(context);

    final rawGroups = _initData?['groups'] ?? _initData?['totalGroups'];
    final groupsCount = rawGroups is List
        ? rawGroups.length.toString()
        : (rawGroups?.toString() ?? _liveRecentChats.length.toString());
    final onlineCount = (_initData?['onlineCount'] ?? _onlineMembersCount).toString();
    final membersCount = (_initData?['membersCount'] ?? _initData?['totalMembers'] ?? _totalMembersCount).toString();
    final privateCount = (_initData?['privateCount'] ?? _privateMembersCount).toString();

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(isMobile ? 16 : 28, isMobile ? 16 : 24, isMobile ? 16 : 28, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Wrap(
              spacing: 16,
              runSpacing: 12,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${WebL10n.tr(context, 'hello_user')} $_userName',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF131129),
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      WebL10n.tr(context, 'manage_groups_easily'),
                      style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      width: isMobile ? 200 : 250,
                      height: 40,
                      decoration: BoxDecoration(
                        color: WebTheme.card(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE6E8F0)),
                      ),
                      child: TextField(
                        controller: _homeSearchCtrl,
                        onSubmitted: (_) => _showComingSoonNotice('Search & Chats'),
                        style: const TextStyle(fontSize: 13),
                        decoration: InputDecoration(
                          hintText: WebL10n.tr(context, 'search_groups_members'),
                          hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                          prefixIcon: const Icon(Icons.search_rounded, size: 18, color: Color(0xFF9CA3AF)),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _togglePrivateMode,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: _isPrivateModeOn ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _isPrivateModeOn ? const Color(0xFFFEE2E2) : const Color(0xFFA7F3D0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 3.5,
                              backgroundColor: _isPrivateModeOn ? const Color(0xFFEF4444) : const Color(0xFF10B981),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              WebL10n.tr(context, _isPrivateModeOn ? 'private_mode_on' : 'private_mode_off'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _isPrivateModeOn ? const Color(0xFFB91C1C) : const Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: _openNotificationsDialog,
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: WebTheme.card(context),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE6E8F0)),
                        ),
                        child: const Icon(
                          Icons.notifications_none_rounded,
                          size: 20,
                          color: Color(0xFF131129),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 18),

            // 4-Part Full-Screen Home Dashboard matching sketch (Top: Banner + Create Group, Bottom: List + 4 Tabs)
            if (isMobile || isTablet) ...[
              _buildPromoBanner(isMobile),
              const SizedBox(height: 18),
              SizedBox(height: 310, child: _buildHomePart2GroupsCard(groupsCount)),
              const SizedBox(height: 18),
              SizedBox(height: 430, child: _buildHomeBottomLeftListCard()),
              const SizedBox(height: 18),
              SizedBox(height: 360, child: _buildHomeBottomRight4TabsCard(groupsCount, onlineCount, membersCount, privateCount)),
            ] else ...[
              // Top Row: Left = Banner, Right = Create Group / New Group / My Groups
              SizedBox(
                height: 310,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildPromoBanner(false)),
                    const SizedBox(width: 20),
                    Expanded(child: _buildHomePart2GroupsCard(groupsCount)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Bottom Row: Left = Chat/Group/Members List, Right = 4 Tabs (Online, Group, Mode, Members)
              SizedBox(
                height: 450,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _buildHomeBottomLeftListCard()),
                    const SizedBox(width: 20),
                    Expanded(child: _buildHomeBottomRight4TabsCard(groupsCount, onlineCount, membersCount, privateCount)),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHomePart2GroupsCard(String groupsCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WebTheme.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF131129).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.groups_rounded, size: 19, color: Color(0xFF5B4CE6)),
                  ),
                  const SizedBox(width: 10),
                  Text('${WebL10n.tr(context, 'my_groups')} ($groupsCount)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF131129))),
                ],
              ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _openJoinGroupDialog,
                    icon: const Icon(Icons.group_add_outlined, size: 17),
                    label: const Text('Join', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5B4CE6),
                      side: const BorderSide(color: Color(0xFF5B4CE6)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => setState(() => _selectedIndex = 9),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 18),
                    label: Text(WebL10n.tr(context, 'join_group'), style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B4CE6),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _showComingSoonNotice('Create Group'),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('New Group · Soon', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF9CA3AF),
                      side: const BorderSide(color: Color(0xFFD1D5DB)),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _liveRecentChats.isEmpty
                ? Center(
                    child: TextButton(
                      onPressed: () => setState(() => _selectedIndex = 9),
                      child: Text(WebL10n.tr(context, 'join_group')),
                    ),
                  )
                : ListView.separated(
                    itemCount: _liveRecentChats.length,
                    separatorBuilder: (_, __) => Divider(height: 10, color: Colors.grey.shade100),
                    itemBuilder: (_, i) {
                      final g = _liveRecentChats[i];
                      final id = (g['groupId'] ?? g['chatId'] ?? g['id'] ?? '').toString();
                      final name = (g['groupName'] ?? g['otherUserName'] ?? g['name'] ?? 'Group').toString();
                      final sub = (g['lastMessage'] ?? g['message'] ?? 'Tap to open group').toString();
                      return InkWell(
                        onTap: () => _showComingSoonNotice('Group Chat (Available on Mobile App)'),
                        borderRadius: BorderRadius.circular(10),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                          child: Row(
                            children: [
                              const CircleAvatar(
                                radius: 17,
                                backgroundColor: Color(0xFFEDE9FE),
                                child: Icon(Icons.groups_rounded, size: 17, color: Color(0xFF5B4CE6)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: Color(0xFF6B7280))),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFF5B4CE6)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => setState(() => _homeSubView = 1),
              child: const Text('All Groups →', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF5B4CE6))),
            ),
          ),
        ],
      ),
    );
  }

  int _bottomListTab = 0; // 0=Chats/Groups, 1=Members

  Widget _buildHomeBottomLeftListCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WebTheme.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF131129).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${WebL10n.tr(context, 'chats')} · ${WebL10n.tr(context, 'groups')} · ${WebL10n.tr(context, 'members')}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
                ),
              ),
              ChoiceChip(
                label: Text('${WebL10n.tr(context, 'chats')} & ${WebL10n.tr(context, 'groups')}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                selected: _bottomListTab == 0,
                onSelected: (_) => setState(() => _bottomListTab = 0),
              ),
              const SizedBox(width: 6),
              ChoiceChip(
                label: Text(WebL10n.tr(context, 'members'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                selected: _bottomListTab == 1,
                onSelected: (_) => setState(() => _bottomListTab = 1),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _bottomListTab == 0
                ? (_liveRecentChats.isEmpty
                    ? Center(
                        child: TextButton(
                          onPressed: () => _showComingSoonNotice('Chats'),
                          child: const Text('Chats · Coming Soon on Web'),
                        ),
                      )
                    : ListView.separated(
                        itemCount: _liveRecentChats.length,
                        separatorBuilder: (_, __) => Divider(height: 10, color: Colors.grey.shade100),
                        itemBuilder: (_, i) {
                          final c = _liveRecentChats[i];
                          final id = (c['groupId'] ?? c['chatId'] ?? c['id'] ?? '').toString();
                          final name = (c['groupName'] ?? c['otherUserName'] ?? c['name'] ?? 'Chat').toString();
                          final sub = (c['lastMessage'] ?? c['message'] ?? 'Tap to open').toString();
                          final isGrp = (c['chatType'] ?? c['type'] ?? '').toString().toLowerCase() == 'group' || c['groupId'] != null;
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: CircleAvatar(
                              radius: 21,
                              backgroundColor: const Color(0xFFEDE9FE),
                              child: Icon(isGrp ? Icons.groups_rounded : Icons.person_rounded, size: 20, color: const Color(0xFF5B4CE6)),
                            ),
                            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5)),
                            subtitle: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5)),
                            trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF5B4CE6), size: 18),
                            onTap: () => _showComingSoonNotice('Chats'),
                          );
                        },
                      ))
                : (_liveAllMembers.isEmpty
                    ? const Center(child: Text('No members found', style: TextStyle(color: Color(0xFF6B7280))))
                    : ListView.separated(
                        itemCount: _liveAllMembers.length,
                        separatorBuilder: (_, __) => Divider(height: 10, color: Colors.grey.shade100),
                        itemBuilder: (_, i) {
                          final m = _liveAllMembers[i];
                          final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
                          final role = (m['role'] ?? (m['isAdmin'] == true ? 'Admin' : 'Member')).toString();
                          final isOn = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
                          return ListTile(
                            dense: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                            leading: CircleAvatar(
                              radius: 17,
                              backgroundColor: const Color(0xFFEDE9FE),
                              child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w700)),
                            ),
                            title: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                            subtitle: Text('$role · ${WebL10n.tr(context, isOn ? 'online' : 'offline')}', style: TextStyle(fontSize: 11.5, color: isOn ? const Color(0xFF047857) : Colors.grey.shade600)),
                          );
                        },
                      )),
          ),
        ],
      ),
    );
  }

  int? _hoveredTabIdx;

  Widget _buildHomeBottomRight4TabsCard(String groupsCount, String onlineCount, String membersCount, String privateCount) {
    Widget tabTile({
      required int tabIdx,
      required String title,
      required String value,
      required String sub,
      required IconData icon,
      required Color bg,
      required Color cardTint,
      required Color fg,
      required VoidCallback onTap,
    }) {
      final hovered = _hoveredTabIdx == tabIdx;
      return Expanded(
        child: MouseRegion(
          onEnter: (_) => setState(() => _hoveredTabIdx = tabIdx),
          onExit: (_) => setState(() => _hoveredTabIdx = null),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: hovered ? cardTint : const Color(0xFFF9FAFC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: hovered ? fg.withValues(alpha: 0.6) : const Color(0xFFE6E8F0),
                  width: hovered ? 1.6 : 1,
                ),
                boxShadow: hovered
                    ? [
                        BoxShadow(
                          color: fg.withValues(alpha: 0.14),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(icon, color: fg, size: 30),
                      ),
                      const Spacer(),
                      Text(value, style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: fg)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Color(0xFF131129))),
                  const SizedBox(height: 4),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, color: Color(0xFF6B7280))),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WebTheme.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFECEEF5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF131129).withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: Row(
              children: [
                tabTile(
                  tabIdx: 0,
                  title: WebL10n.tr(context, 'online'),
                  value: onlineCount,
                  sub: WebL10n.tr(context, 'members'),
                  icon: Icons.wifi_tethering_rounded,
                  bg: const Color(0xFFDCFCE7),
                  cardTint: const Color(0xFFECFDF5),
                  fg: const Color(0xFF047857),
                  onTap: () => setState(() => _homeSubView = 2),
                ),
                const SizedBox(width: 14),
                tabTile(
                  tabIdx: 1,
                  title: WebL10n.tr(context, 'group'),
                  value: groupsCount,
                  sub: WebL10n.tr(context, 'my_groups'),
                  icon: Icons.groups_rounded,
                  bg: const Color(0xFFEDE9FE),
                  cardTint: const Color(0xFFF5F3FF),
                  fg: const Color(0xFF5B4CE6),
                  onTap: () => setState(() => _homeSubView = 1),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: Row(
              children: [
                tabTile(
                  tabIdx: 2,
                  title: WebL10n.tr(context, 'mode'),
                  value: _isPrivateModeOn ? 'ON' : 'OFF',
                  sub: WebL10n.tr(context, _isPrivateModeOn ? 'private_mode_on' : 'private_mode_off'),
                  icon: _isPrivateModeOn ? Icons.lock_rounded : Icons.lock_open_rounded,
                  bg: _isPrivateModeOn ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                  cardTint: _isPrivateModeOn ? const Color(0xFFFEF2F2) : const Color(0xFFECFDF5),
                  fg: _isPrivateModeOn ? const Color(0xFFB91C1C) : const Color(0xFF047857),
                  onTap: () => setState(() => _homeSubView = 4),
                ),
                const SizedBox(width: 14),
                tabTile(
                  tabIdx: 3,
                  title: WebL10n.tr(context, 'members'),
                  value: membersCount,
                  sub: WebL10n.tr(context, 'members'),
                  icon: Icons.people_alt_rounded,
                  bg: const Color(0xFFDBEAFE),
                  cardTint: const Color(0xFFEFF6FF),
                  fg: const Color(0xFF1D4ED8),
                  onTap: () => setState(() => _homeSubView = 3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Future<void> _openJoinGroupDialog() async {
    final codeCtrl = TextEditingController();
    String? dialogError;
    String? joinedGroupName;

    final joined = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Join Group'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: codeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Group Invite Code',
                  border: OutlineInputBorder(),
                ),
              ),
              if (dialogError != null) ...[
                const SizedBox(height: 8),
                Text(dialogError!, style: const TextStyle(color: Colors.red, fontSize: 12.5)),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final code = codeCtrl.text.trim();
                if (code.isEmpty) {
                  setDialogState(() => dialogError = 'Please enter an invite code.');
                  return;
                }
                try {
                  final dio = ConstRes().sendRequest;
                  dio.options.headers['Authorization'] = 'Bearer $_webToken';
                  final res = await dio.post('joinGroup', data: {'groupCode': code});
                  final body = res.data;
                  if (body is Map && body['status'] == false) {
                    setDialogState(() => dialogError = (body['message'] ?? 'Unable to join group.').toString());
                    return;
                  }
                  if (body is Map && body['data'] is Map) {
                    final data = body['data'] as Map;
                    joinedGroupName = (data['groupName'] ?? data['group_name'] ?? data['name'] ?? '').toString().trim();
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                } on DioException catch (e) {
                  final body = e.response?.data;
                  final msg = body is Map ? (body['message'] ?? e.message)?.toString() : e.message;
                  setDialogState(() => dialogError = msg ?? 'Failed to join group.');
                } catch (e) {
                  setDialogState(() => dialogError = e.toString());
                }
              },
              child: const Text('Join'),
            ),
          ],
        ),
      ),
    );
    if (joined == true && mounted) {
      final label = (joinedGroupName != null && joinedGroupName!.isNotEmpty) ? '"$joinedGroupName"' : 'the group';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Joined $label successfully. Group chat is available in the FG Tracker mobile app.'),
          backgroundColor: const Color(0xFF16A34A),
        ),
      );
    }
  }

  Future<void> _openCreateGroupDialog() async {
    final dio = ConstRes().sendRequest;
    dio.options.headers['Authorization'] = 'Bearer $_webToken';

    final byId = <String, Map<String, dynamic>>{};
    try {
      final results = await Future.wait([
        dio.get('all-group-members').catchError((_) => Response(requestOptions: RequestOptions(path: 'all-group-members'), data: const [])),
        dio.get('getContactsLocations').catchError((_) => Response(requestOptions: RequestOptions(path: 'getContactsLocations'), data: const [])),
        dio.get('chat-list', queryParameters: {'page': 1, 'limit': 100}).catchError((_) => Response(requestOptions: RequestOptions(path: 'chat-list'), data: const [])),
      ]);
      for (final r in results) {
        final raw = r.data;
        final list = raw is Map && raw['data'] is List
            ? raw['data'] as List
            : (raw is Map && raw['chats'] is List ? raw['chats'] as List : (raw is List ? raw : const []));
        for (final item in list) {
          if (item is Map) {
            final m = Map<String, dynamic>.from(item);
            final isGrp = (m['chatType'] ?? m['type'] ?? '').toString().toLowerCase() == 'group' || m['groupId'] != null;
            if (isGrp) continue;
            final uid = (m['userId'] ?? m['UserId'] ?? m['otherUserId'] ?? m['id'] ?? '').toString().trim();
            if (uid.isEmpty || uid == _userId) continue;
            byId[uid] = {
              ...?byId[uid],
              ...m,
              'userId': uid,
              'name': (m['name'] ?? m['userName'] ?? m['fullName'] ?? m['otherUserName'] ?? byId[uid]?['name'] ?? 'Member').toString(),
            };
          }
        }
      }
    } catch (_) {}

    final allCandidates = byId.values.toList();
    if (!mounted) return;

    int step = 0;
    final searchCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final selectedIds = <String>{};
    Uint8List? pickedPhotoBytes;
    String? pickedPhotoName;
    bool creating = false;
    String? errorMsg;

    final createdGroup = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) {
          final q = searchCtrl.text.trim().toLowerCase();
          final filtered = allCandidates.where((m) {
            final name = (m['name'] ?? '').toString().toLowerCase();
            final phone = (m['phone'] ?? m['mobile'] ?? '').toString().toLowerCase();
            return q.isEmpty || name.contains(q) || phone.contains(q);
          }).toList();
          final selectedMembers = allCandidates
              .where((m) => selectedIds.contains((m['userId'] ?? '').toString()))
              .toList();

          return AlertDialog(
            title: Row(
              children: [
                if (step == 1)
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: creating ? null : () => setDlg(() => step = 0),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(step == 0 ? 'Add group members' : 'New group', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Text(
                        step == 0 ? '${selectedIds.length} of 50 selected' : 'Add group name and photo',
                        style: const TextStyle(fontSize: 12.5, color: Colors.black54, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.close_rounded), onPressed: creating ? null : () => Navigator.pop(ctx)),
              ],
            ),
            content: SizedBox(
              width: 480,
              height: 480,
              child: step == 0
                  ? Column(
                      children: [
                        if (selectedMembers.isNotEmpty) ...[
                          SizedBox(
                            height: 58,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: selectedMembers.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final m = selectedMembers[i];
                                final uid = (m['userId'] ?? '').toString();
                                final name = (m['name'] ?? 'Member').toString();
                                return Chip(
                                  avatar: CircleAvatar(backgroundColor: const Color(0xFF5B4CE6), child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Colors.white, fontSize: 11))),
                                  label: Text(name),
                                  onDeleted: () => setDlg(() => selectedIds.remove(uid)),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        TextField(
                          controller: searchCtrl,
                          onChanged: (_) => setDlg(() {}),
                          decoration: InputDecoration(
                            hintText: 'Search name or phone...',
                            prefixIcon: const Icon(Icons.search_rounded),
                            filled: true,
                            fillColor: const Color(0xFFF3F4F6),
                            isDense: true,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: filtered.isEmpty
                              ? const Center(child: Text('No members found', style: TextStyle(color: Colors.black54)))
                              : ListView.separated(
                                  itemCount: filtered.length,
                                  separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade100),
                                  itemBuilder: (_, i) {
                                    final m = filtered[i];
                                    final uid = (m['userId'] ?? '').toString();
                                    final name = (m['name'] ?? 'Member').toString();
                                    final isOn = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
                                    final rawImg = (m['profileImage'] ?? m['avatar'] ?? m['image'] ?? '').toString().trim();
                                    final imgUrl = rawImg.isEmpty
                                        ? ''
                                        : (rawImg.startsWith('http') ? rawImg : '${ConstRes.aImageBaseUrl}${rawImg.replaceFirst(RegExp(r'^/+'), '')}');
                                    final checked = selectedIds.contains(uid);
                                    return ListTile(
                                      onTap: () => setDlg(() {
                                        if (checked) {
                                          selectedIds.remove(uid);
                                        } else if (selectedIds.length < 50) {
                                          selectedIds.add(uid);
                                        }
                                      }),
                                      leading: Stack(
                                        clipBehavior: Clip.none,
                                        children: [
                                          CircleAvatar(
                                            radius: 24,
                                            backgroundColor: const Color(0xFFEDE9FE),
                                            backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                                            child: imgUrl.isEmpty
                                                ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(color: Color(0xFF5B4CE6), fontWeight: FontWeight.w700))
                                                : null,
                                          ),
                                          Positioned(
                                            right: -1,
                                            bottom: -1,
                                            child: CircleAvatar(radius: 5.5, backgroundColor: isOn ? const Color(0xFF10B981) : Colors.grey.shade400),
                                          ),
                                        ],
                                      ),
                                      title: Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                                      subtitle: Text(isOn ? 'Online' : 'Offline', style: TextStyle(fontSize: 12, color: isOn ? const Color(0xFF047857) : Colors.grey.shade600)),
                                      trailing: Icon(
                                        checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                        color: checked ? const Color(0xFF5B4CE6) : Colors.grey.shade400,
                                        size: 24,
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: InkWell(
                            onTap: () async {
                              final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                              if (f != null) {
                                final b = await f.readAsBytes();
                                setDlg(() {
                                  pickedPhotoBytes = b;
                                  pickedPhotoName = f.name;
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(44),
                            child: CircleAvatar(
                              radius: 44,
                              backgroundColor: const Color(0xFFEDE9FE),
                              backgroundImage: pickedPhotoBytes != null ? MemoryImage(pickedPhotoBytes!) : null,
                              child: pickedPhotoBytes == null
                                  ? const Icon(Icons.camera_alt_outlined, color: Color(0xFF5B4CE6), size: 30)
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Group Name *', border: OutlineInputBorder())),
                        const SizedBox(height: 12),
                        TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description (Optional)', border: OutlineInputBorder())),
                        if (errorMsg != null) ...[
                          const SizedBox(height: 8),
                          Text(errorMsg!, style: const TextStyle(color: Colors.red, fontSize: 12)),
                        ],
                      ],
                    ),
            ),
            actions: [
              if (step == 0)
                ElevatedButton.icon(
                  onPressed: selectedIds.isEmpty ? null : () => setDlg(() => step = 1),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: const Text('Next'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5B4CE6), foregroundColor: Colors.white),
                )
              else
                ElevatedButton.icon(
                  onPressed: creating
                      ? null
                      : () async {
                          final gName = nameCtrl.text.trim();
                          if (gName.isEmpty) {
                            setDlg(() => errorMsg = 'Please enter a group name');
                            return;
                          }
                          setDlg(() {
                            creating = true;
                            errorMsg = null;
                          });
                          try {
                            Response res;
                            if (pickedPhotoBytes != null && pickedPhotoName != null) {
                              final fd = FormData.fromMap({
                                'groupName': gName,
                                'groupDesc': descCtrl.text.trim(),
                                'groupProfile': MultipartFile.fromBytes(pickedPhotoBytes!, filename: pickedPhotoName),
                              });
                              res = await dio.post('createGroup', data: fd);
                            } else {
                              res = await dio.post('createGroup', data: {
                                'groupName': gName,
                                'groupDesc': descCtrl.text.trim(),
                              });
                            }
                            final raw = res.data;
                            final dataMap = (raw is Map && raw['data'] is Map)
                                ? Map<String, dynamic>.from(raw['data'] as Map)
                                : <String, dynamic>{};
                            final gid = (dataMap['groupId'] ?? dataMap['id'] ?? '').toString().trim();
                            if (gid.isNotEmpty && selectedIds.isNotEmpty) {
                              final list = selectedIds.toList();
                              await dio.post('addGroupMember', data: {
                                'groupId': gid,
                                if (list.length == 1) 'userId': list.first else 'userIds': list,
                              });
                            }
                            final created = {
                              ...dataMap,
                              if (gid.isNotEmpty) 'groupId': gid,
                              'groupName': gName,
                              'chatType': 'group',
                            };
                            if (ctx.mounted) Navigator.pop(ctx, created);
                          } catch (e) {
                            setDlg(() {
                              creating = false;
                              errorMsg = 'Failed to create group: $e';
                            });
                          }
                        },
                  icon: const Icon(Icons.check_rounded),
                  label: Text(creating ? 'Creating...' : 'Create Group'),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5B4CE6), foregroundColor: Colors.white),
                ),
            ],
          );
        },
      ),
    );

    if (createdGroup != null && mounted) {
      await _bootstrapWebSession();
      if (mounted) {
        _showComingSoonNotice('Chats');
      }
    }
  }

  Widget _buildPromoBanner(bool isMobile) {
    final bannerW = double.infinity;
    final bannerH = isMobile ? 200.0 : 310.0;

    if (_loadingBanners) {
      return Container(
        width: bannerW,
        height: bannerH,
        decoration: BoxDecoration(
          color: const Color(0xFFE5E7EB),
          borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: Color(0xFF5B4CE6)),
      );
    }

    if (_homeBanners.isEmpty) {
      return Container(
        width: bannerW,
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 18 : 24, vertical: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF1B1754), Color(0xFF5B4CE6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    WebL10n.tr(context, 'welcome_banner_title'),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    WebL10n.tr(context, 'welcome_banner_sub'),
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            ElevatedButton.icon(
              onPressed: () => setState(() => _selectedIndex = 9),
              icon: const Icon(Icons.qr_code_2_rounded, size: 17),
              label: Text(WebL10n.tr(context, 'join_group')),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFF5B4CE6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: bannerW,
      height: bannerH,
      child: Stack(
        children: [
          PageView.builder(
            controller: _bannerPageCtrl,
            itemCount: _homeBanners.length,
            onPageChanged: (idx) {
              if (mounted) setState(() => _bannerIndex = idx);
            },
            itemBuilder: (context, idx) {
              final b = _homeBanners[idx];
              final imgUrl = b.resolvedImageUrl;
              final title = (b.title?.trim().isNotEmpty == true) ? b.title!.trim() : 'Sponsored Banner';
              final desc = b.description?.trim() ?? '';
              final cta = (b.ctaText?.trim().isNotEmpty == true) ? b.ctaText!.trim() : 'Learn more';
              final scope = (b.targetCity?.trim().isNotEmpty == true)
                  ? b.targetCity!.trim()
                  : ((b.targetScope ?? 'Global').toUpperCase());

              return InkWell(
                onTap: () => _onBannerTap(b),
                borderRadius: BorderRadius.circular(18),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imgUrl.isNotEmpty)
                        Image.network(
                          imgUrl,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) => progress == null
                              ? child
                              : Container(
                                  color: const Color(0xFF1B1754),
                                  alignment: Alignment.center,
                                  child: const CircularProgressIndicator(color: Colors.white),
                                ),
                          errorBuilder: (_, __, ___) => Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFFF7A3D), Color(0xFFF34F6C), Color(0xFFDD3B8B)],
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFFFF7A3D), Color(0xFFF34F6C), Color(0xFFDD3B8B)],
                            ),
                          ),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.black.withValues(alpha: 0.62),
                              Colors.black.withValues(alpha: 0.12),
                            ],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: isMobile ? 18 : 28, vertical: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: isMobile ? 22 : 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (desc.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                desc,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 13.5),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ElevatedButton(
                                  onPressed: () => _onBannerTap(b),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: const Color(0xFF131129),
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                                  ),
                                  child: Text(cta, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                ),
                                Text(
                                  scope,
                                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${b.impressionsCount} views · ${b.clicksCount} taps',
                            style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w500),
                          ),
                        ),
                      ),
                      if (b.isSponsored)
                        Positioned(
                          bottom: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text(
                              'Sponsored',
                              style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          if (_homeBanners.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_homeBanners.length, (i) {
                  final active = _bannerIndex == i;
                  return Container(
                    width: active ? 18 : 7,
                    height: 7,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: active ? Colors.white : Colors.white54,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLarge = ResponsiveLayout.isLargeScreen(context);
    final isMobile = !isLarge;
    const appBarIndices = [0, 9, 2, 10];
    final navIdx = appBarIndices.indexOf(_selectedIndex);

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      appBar: isMobile
          ? AppBar(
              backgroundColor: const Color(0xFF131129),
              foregroundColor: Colors.white,
              title: const Text('FG Tracker', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_none_rounded),
                  onPressed: _openNotificationsDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: _logoutWebOnly,
                ),
              ],
            )
          : null,
      drawer: isMobile
          ? Drawer(
              backgroundColor: const Color(0xFF131129),
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset('assets/images/app_icon.png', width: 28, height: 28, fit: BoxFit.cover),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'FG Tracker',
                          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white24),
                  ...[..._topNavItems, ..._bottomNavItems].map(
                    (item) => ListTile(
                      selected: _selectedIndex == item.index,
                      selectedTileColor: const Color(0xFF5B4CE6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      leading: Icon(
                        item.icon,
                        color: item.enabled ? Colors.white : Colors.white54,
                      ),
                      title: Text(
                        WebL10n.tr(context, item.label),
                        style: TextStyle(color: item.enabled ? Colors.white : Colors.white70),
                      ),
                      trailing: item.enabled
                          ? null
                          : Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white12,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                WebL10n.tr(context, 'coming_soon'),
                                style: const TextStyle(color: Colors.white70, fontSize: 10.5, fontWeight: FontWeight.w600),
                              ),
                            ),
                      onTap: () {
                        Navigator.pop(context);
                        setState(() {
                          _selectedIndex = item.index;
                          if (item.index == 0) _homeSubView = 0;
                        });
                      },
                    ),
                  ),
                ],
              ),
            )
          : null,
      body: Row(
        children: [
          if (!isMobile) _buildSidebar(context),
          Expanded(
            child: _loadingInit
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      if (_initError != null)
                        Material(
                          color: const Color(0xFFFEF2F2),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: Row(
                              children: [
                                const Icon(Icons.cloud_off_rounded, size: 16, color: Color(0xFFB91C1C)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Offline / CORS sync issue: $_initError',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
                                  ),
                                ),
                                TextButton(
                                  onPressed: _bootstrapWebSession,
                                  child: const Text('Retry', style: TextStyle(fontSize: 12)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Expanded(child: _buildActiveWorkspace()),
                    ],
                  ),
          ),
        ],
      ),
      bottomNavigationBar: isMobile
          ? NavigationBar(
              backgroundColor: const Color(0xFF131129),
              indicatorColor: const Color(0xFF5B4CE6),
              selectedIndex: navIdx >= 0 ? navIdx : 0,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (idx) {
                final target = appBarIndices[idx];
                setState(() {
                  _selectedIndex = target;
                  if (target == 0) _homeSubView = 0;
                });
              },
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.home_outlined, color: Colors.white70),
                  selectedIcon: const Icon(Icons.home_rounded, color: Colors.white),
                  label: WebL10n.tr(context, 'home'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.group_add_outlined, color: Colors.white70),
                  selectedIcon: const Icon(Icons.group_add_rounded, color: Colors.white),
                  label: WebL10n.tr(context, 'join_group'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.motion_photos_on_outlined, color: Colors.white54),
                  selectedIcon: const Icon(Icons.motion_photos_on_rounded, color: Colors.white),
                  label: WebL10n.tr(context, 'status'),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.settings_outlined, color: Colors.white70),
                  selectedIcon: const Icon(Icons.settings_rounded, color: Colors.white),
                  label: WebL10n.tr(context, 'settings'),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildHomeSubView() {
    final titles = {
      1: ('Groups', 'All your groups · Tap any group to open chat'),
      2: ('Online Members', 'Live online & offline member status'),
      3: ('Group Members', 'All members with profile photo and role'),
      4: ('Private Mode', 'Control your live location visibility'),
    };
    final info = titles[_homeSubView] ?? ('Home', '');

    return Scaffold(
      backgroundColor: WebTheme.scaffold(context),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  onTap: () => setState(() => _homeSubView = 0),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: WebTheme.card(context),
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE6E8F0)),
                    ),
                    child: const Icon(Icons.arrow_back_rounded, size: 18, color: Color(0xFF5B4CE6)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(info.$1, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFF131129))),
                      Text(info.$2, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh',
                  onPressed: _bootstrapWebSession,
                  icon: const Icon(Icons.refresh_rounded, color: Color(0xFF5B4CE6)),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Expanded(
              child: switch (_homeSubView) {
                1 => _buildGroupsSubView(),
                2 => _buildMembersSubView(onlineOnlyFirst: true),
                3 => _buildMembersSubView(onlineOnlyFirst: false),
                4 => _buildPrivateModeSubView(),
                _ => const SizedBox.shrink(),
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGroupsSubView() {
    if (_liveRecentChats.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.groups_outlined, size: 46, color: Color(0xFF9CA3AF)),
            const SizedBox(height: 10),
            const Text('No groups found', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => _showComingSoonNotice('Chats'),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5B4CE6), foregroundColor: Colors.white),
              child: const Text('Chats · Coming Soon'),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: _liveRecentChats.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final g = _liveRecentChats[i];
        final id = (g['groupId'] ?? g['chatId'] ?? g['id'] ?? '').toString();
        final name = (g['groupName'] ?? g['otherUserName'] ?? g['name'] ?? 'Group').toString();
        final sub = (g['lastMessage'] ?? g['message'] ?? 'Tap to open group chat').toString();
        return InkWell(
          onTap: () => _showComingSoonNotice('Chats'),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WebTheme.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECEEF5)),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Color(0xFFEDE9FE),
                  child: Icon(Icons.groups_rounded, color: Color(0xFF5B4CE6)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: Color(0xFF6B7280))),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Color(0xFF5B4CE6)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMembersSubView({required bool onlineOnlyFirst}) {
    if (_liveAllMembers.isEmpty) {
      return const Center(
        child: Text('No group members returned by API', style: TextStyle(fontSize: 14, color: Color(0xFF6B7280))),
      );
    }

    final list = List<Map<String, dynamic>>.from(_liveAllMembers);
    if (onlineOnlyFirst) {
      list.sort((a, b) {
        final aOn = a['isOnline'] == true || a['online'] == true || a['status'] == 'online';
        final bOn = b['isOnline'] == true || b['online'] == true || b['status'] == 'online';
        if (aOn == bOn) return 0;
        return aOn ? -1 : 1;
      });
    }

    return ListView.separated(
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) {
        final m = list[i];
        final name = (m['name'] ?? m['userName'] ?? m['fullName'] ?? 'Member').toString();
        final role = (m['role'] ?? (m['isAdmin'] == true ? 'Admin' : 'Member')).toString();
        final isAdmin = role.toLowerCase().contains('admin');
        final isOnline = m['isOnline'] == true || m['online'] == true || m['status'] == 'online';
        final isPrivate = m['locationSharing'] == false || m['isPrivateMode'] == true;
        final rawImg = (m['profileImage'] ?? m['avatar'] ?? m['image'] ?? '').toString().trim();
        final imgUrl = rawImg.isEmpty
            ? ''
            : (rawImg.startsWith('http') ? rawImg : '${ConstRes.aImageBaseUrl}${rawImg.replaceFirst(RegExp(r'^/+'), '')}');

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: WebTheme.card(context),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isOnline ? const Color(0xFFA7F3D0) : const Color(0xFFECEEF5)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF131129).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFEDE9FE),
                    backgroundImage: imgUrl.isNotEmpty ? NetworkImage(imgUrl) : null,
                    child: imgUrl.isEmpty
                        ? Text(name.isNotEmpty ? name[0].toUpperCase() : 'M', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF5B4CE6)))
                        : null,
                  ),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 15,
                      height: 15,
                      decoration: BoxDecoration(
                        color: isOnline ? const Color(0xFF10B981) : Colors.grey.shade400,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(child: Text(name, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, color: Color(0xFF131129)))),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                          decoration: BoxDecoration(
                            color: isAdmin ? const Color(0xFFEDE9FE) : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isAdmin ? 'Admin' : 'Member',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: isAdmin ? const Color(0xFF5B4CE6) : const Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: isOnline ? const Color(0xFFDCFCE7) : const Color(0xFFF3F4F6),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            isOnline ? 'Online' : 'Offline',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isOnline ? const Color(0xFF047857) : const Color(0xFF6B7280)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isPrivate ? 'Private Mode (Location Hidden)' : 'Live Location Active',
                          style: TextStyle(fontSize: 12.5, color: isPrivate ? const Color(0xFFB91C1C) : const Color(0xFF6B7280)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPrivateModeSubView() {
    final privateMembers = _liveAllMembers
        .where((m) => m['locationSharing'] == false || m['isPrivateMode'] == true)
        .toList();

    return ListView(
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isPrivateModeOn
                  ? const [Color(0xFF7F1D1D), Color(0xFFB91C1C)]
                  : const [Color(0xFF064E3B), Color(0xFF047857)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (_isPrivateModeOn ? const Color(0xFFB91C1C) : const Color(0xFF047857)).withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(
                  _isPrivateModeOn ? Icons.lock_rounded : Icons.lock_open_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isPrivateModeOn ? 'Private Mode is ON' : 'Private Mode is OFF',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isPrivateModeOn
                          ? 'Your live location is hidden and paused for all group members.'
                          : 'Your live location is visible to your group members.',
                      style: const TextStyle(fontSize: 13.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Transform.scale(
                scale: 1.2,
                child: Switch(
                  value: _isPrivateModeOn,
                  activeThumbColor: const Color(0xFFB91C1C),
                  activeTrackColor: Colors.white,
                  inactiveThumbColor: const Color(0xFF047857),
                  inactiveTrackColor: Colors.white,
                  onChanged: _togglingPrivateMode ? null : (_) => _togglePrivateMode(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Members in Private Mode (${privateMembers.length})',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF131129)),
        ),
        const SizedBox(height: 12),
        if (privateMembers.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: WebTheme.card(context),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECEEF5)),
            ),
            child: const Center(
              child: Text('No members currently in Private Mode', style: TextStyle(color: Color(0xFF6B7280))),
            ),
          )
        else
          ...privateMembers.map((m) {
            final name = (m['name'] ?? m['userName'] ?? 'Member').toString();
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: WebTheme.card(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFECEEF5)),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFFFEE2E2),
                    child: Icon(Icons.lock_outline_rounded, color: Color(0xFFB91C1C), size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600))),
                  const Text('Location Paused', style: TextStyle(fontSize: 12, color: Color(0xFFB91C1C), fontWeight: FontWeight.w600)),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _NavItem {
  final int index;
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool enabled;
  const _NavItem({
    required this.index,
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.enabled = true,
  });
}
