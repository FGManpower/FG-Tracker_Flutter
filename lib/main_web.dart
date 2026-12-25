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
        title: 'FG Tracker Web',
        initialRoute: WebAppPages.initial,
        getPages: WebAppPages.routes,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF7B61FF),
          scaffoldBackgroundColor: const Color(0xFFF0F2F5),
        ),
      ),
    );
  }
}
