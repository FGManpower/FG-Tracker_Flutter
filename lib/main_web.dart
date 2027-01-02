import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/config/web_theme.dart';
import 'package:fgtracker/app/modules/home/Views/web_coming_soon_view.dart';
import 'package:fgtracker/app/routes/web_app_pages.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:fgtracker/l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedCode = prefs.getString('app_language') ??
      prefs.getString('selected_language_code') ??
      'en';
  final matchedLang = kAppLanguages.firstWhere(
    (l) => l.code == savedCode && l.hasCompiledL10n,
    orElse: () => kAppLanguages.first,
  );
  final savedTheme = prefs.getString('web_theme_mode') ?? 'light';
  final initialTheme = savedTheme == 'dark'
      ? ThemeMode.dark
      : (savedTheme == 'system' ? ThemeMode.system : ThemeMode.light);

  runApp(FgTrackerWebApp(
    initialLocale: matchedLang.locale,
    initialThemeMode: initialTheme,
  ));
}

class FgTrackerWebApp extends StatelessWidget {
  const FgTrackerWebApp({
    super.key,
    required this.initialLocale,
    required this.initialThemeMode,
  });

  final Locale initialLocale;
  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(1440, 900),
      minTextAdapt: true,
      builder: (context, child) => GetMaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'FG Tracker',
        locale: initialLocale,
        fallbackLocale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        initialRoute: WebAppPages.initial,
        getPages: WebAppPages.routes,
        unknownRoute: GetPage(
          name: '/coming-soon',
          page: () => const WebComingSoonView(
            feature: WebComingSoonFeature.generic,
          ),
        ),
        theme: WebTheme.lightTheme,
        darkTheme: WebTheme.darkTheme,
        themeMode: initialThemeMode,
      ),
    );
  }
}
