import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/Core/constant/pref_res.dart';
import 'package:fgtracker/app/modules/auth/Views/web_qr_login_screen.dart';
import 'package:fgtracker/app/modules/home/Views/web_home_shell.dart';

class WebAppPages {
  WebAppPages._();

  static const initial = '/web-splash';

  static final List<GetPage> routes = [
    GetPage(
      name: '/web-splash',
      page: () => const _WebSplashGate(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: '/web-qr-login',
      page: () => const WebQrLoginScreen(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: '/Home_Screen',
      page: () => const WebHomeShell(),
      transition: Transition.fadeIn,
    ),
  ];
}

class _WebSplashGate extends StatefulWidget {
  const _WebSplashGate();

  @override
  State<_WebSplashGate> createState() => _WebSplashGateState();
}

class _WebSplashGateState extends State<_WebSplashGate> {
  @override
  void initState() {
    super.initState();
    _checkWebSession();
  }

  Future<void> _checkWebSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(PrefConst.STORAGE_USER_TOKEN_KEY) ?? '';
    if (!mounted) return;
    if (token.isNotEmpty) {
      Get.offAllNamed('/Home_Screen');
    } else {
      Get.offAllNamed('/web-qr-login');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 84,
                height: 84,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'FG Tracker',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF131129),
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: Color(0xFF5B4CE6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
