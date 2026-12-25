import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/Core/constant/const_res.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/Data/Services/Socket/web_socket_sync_service.dart';
import 'package:fgtracker/app/Data/Services/web_auth_service.dart';
import 'package:fgtracker/app/modules/Attendance/views/web_attendance_workspace.dart';
import 'package:fgtracker/app/modules/Messages/Views/web_chat_workspace.dart';
import 'package:fgtracker/app/modules/PackagePricing/Views/web_plans_payments_workspace.dart';
import 'package:fgtracker/app/modules/Safe_Zone/views/web_safe_zone_workspace.dart';
import 'package:fgtracker/app/modules/Track/Views/web_track_workspace.dart';
import 'package:fgtracker/app/modules/Walkie-talkie/Views/web_walkie_workspace.dart';
import 'package:fgtracker/app/modules/mediaStream/Views/web_calls_workspace.dart';
import 'package:fgtracker/app/modules/status/Views/web_status_workspace.dart';

class WebHomeShell extends StatefulWidget {
  const WebHomeShell({super.key});

  @override
  State<WebHomeShell> createState() => _WebHomeShellState();
}

class _WebHomeShellState extends State<WebHomeShell> {
  int _selectedIndex = 0;
  bool _loadingInit = true;
  String _userName = 'FG-Tracker User';
  String _userPhone = '';
  String _webToken = '';
  String _userId = '';
  Map<String, dynamic>? _initData;
  String? _initError;
  StreamSubscription<String>? _revokedSub;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.chat_bubble_rounded, label: 'Chats'),
    _NavItem(icon: Icons.donut_large_rounded, label: 'Status'),
    _NavItem(icon: Icons.call_rounded, label: 'Calls'),
    _NavItem(icon: Icons.location_on_rounded, label: 'Live Map'),
    _NavItem(icon: Icons.shield_rounded, label: 'Safe Zone'),
    _NavItem(icon: Icons.radio_rounded, label: 'Walkie'),
    _NavItem(icon: Icons.fact_check_rounded, label: 'Attendance'),
    _NavItem(icon: Icons.workspace_premium_rounded, label: 'Plans'),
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
      _userName = prefs.getString(PrefConst.userName) ?? 'FG-Tracker User';
      _userPhone = prefs.getString(PrefConst.userPhone) ?? '';

      final dio = ConstRes().sendRequest;
      dio.options.headers['Authorization'] = 'Bearer $token';

      final res = await dio.get('initialize');
      if (mounted) {
        setState(() {
          _initData = res.data is Map ? Map<String, dynamic>.from(res.data as Map) : null;
          _loadingInit = false;
        });
        WebSocketSyncService.instance.connectAll(
          webToken: _webToken,
          userId: _userId,
        );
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
          _loadingInit = false;
        });
      }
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
                            leading: const Icon(Icons.notifications_rounded, color: Color(0xFF7B61FF)),
                            title: Text((n['title'] ?? 'Notification').toString()),
                            subtitle: Text((n['body'] ?? n['message'] ?? '').toString(), maxLines: 2, overflow: TextOverflow.ellipsis),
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeModule = _navItems[_selectedIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
            backgroundColor: const Color(0xFF1E1A2E),
            indicatorColor: const Color(0xFF7B61FF),
            selectedIconTheme: const IconThemeData(color: Colors.white),
            unselectedIconTheme: IconThemeData(color: Colors.white.withValues(alpha: 0.65)),
            selectedLabelTextStyle: const TextStyle(color: Colors.white, fontSize: 11),
            unselectedLabelTextStyle: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11),
            labelType: NavigationRailLabelType.all,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: CircleAvatar(
                backgroundColor: const Color(0xFF7B61FF),
                child: Text(
                  _userName.isNotEmpty ? _userName[0].toUpperCase() : 'F',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            trailing: Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Notifications & Legal',
                        icon: const Icon(Icons.notifications_outlined, color: Colors.white70),
                        onPressed: _openNotificationsDialog,
                      ),
                      IconButton(
                        tooltip: 'Log out Web session',
                        icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                        onPressed: _logoutWebOnly,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            destinations: _navItems
                .map((item) => NavigationRailDestination(
                      icon: Icon(item.icon),
                      label: Text(item.label),
                    ))
                .toList(),
          ),
          Expanded(
            child: _loadingInit
                ? const Center(child: CircularProgressIndicator())
                : _initError != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Sync error: $_initError', style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _bootstrapWebSession,
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _selectedIndex == 0
                        ? WebChatWorkspace(
                            webToken: _webToken,
                            currentUserId: _userId,
                          )
                        : _selectedIndex == 1
                            ? WebStatusWorkspace(webToken: _webToken)
                            : _selectedIndex == 2
                                ? WebCallsWorkspace(webToken: _webToken)
                                : _selectedIndex == 3
                                    ? WebTrackWorkspace(webToken: _webToken)
                                : _selectedIndex == 4
                                    ? WebSafeZoneWorkspace(webToken: _webToken)
                                    : _selectedIndex == 5
                                        ? WebWalkieWorkspace(webToken: _webToken)
                                        : _selectedIndex == 6
                                            ? WebAttendanceWorkspace(webToken: _webToken)
                                            : _selectedIndex == 7
                                                ? WebPlansPaymentsWorkspace(webToken: _webToken)
                                                : Center(
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 480),
                              padding: const EdgeInsets.all(32),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 16,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(activeModule.icon, size: 52, color: const Color(0xFF7B61FF)),
                                  const SizedBox(height: 12),
                                  Text(
                                    'FG-Tracker Web — ${activeModule.label}',
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E1A2E),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _initData != null
                                        ? 'Session synced (/api/initialize OK). Ready for ${activeModule.label} module integration.'
                                        : 'Ready for ${activeModule.label} module integration.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  const _NavItem({required this.icon, required this.label});
}
