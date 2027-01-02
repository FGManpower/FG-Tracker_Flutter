import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:fgtracker/app/routes/web_app_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FgTrackerWebApp());
}

class FgTrackerWebApp extends StatelessWidget {
  const FgTrackerWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(1440, 900),
      minTextAdapt: true,
      builder: (context, child) => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FG Tracker',
        initialRoute: WebAppPages.initial,
        getPages: WebAppPages.routes,
        unknownRoute: GetPage(
          name: '/coming-soon',
          page: () => const _WebComingSoonRoute(),
        ),
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF5B4CE6),
          scaffoldBackgroundColor: const Color(0xFFF6F7FB),
          brightness: Brightness.light,
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF5B4CE6),
          brightness: Brightness.dark,
        ),
        themeMode: ThemeMode.light,
      ),
    );
  }
}

class _WebComingSoonRoute extends StatelessWidget {
  const _WebComingSoonRoute();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.upcoming_rounded, size: 48, color: Color(0xFF5B4CE6)),
              const SizedBox(height: 14),
              const Text(
                'Coming Soon',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'This section is not available on the web yet. Scanner and Status are live now.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13.5, color: Color(0xFF6B7280)),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => Get.offAllNamed(WebAppPages.initial),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B4CE6),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Go to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
