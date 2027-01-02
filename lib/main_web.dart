import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:fgtracker/app/config/web_l10n.dart';
import 'package:fgtracker/app/config/web_theme.dart';
import 'package:fgtracker/app/modules/home/Views/web_coming_soon_view.dart';
import 'package:fgtracker/app/routes/web_app_pages.dart';
import 'package:fgtracker/features/language/language_options.dart';
import 'package:fgtracker/l10n/app_localizations.dart';

String? _extractLangFromUrl() {
  final direct = Uri.base.queryParameters['lang'];
  if (direct != null && direct.trim().isNotEmpty) return direct.trim();
  final frag = Uri.base.fragment;
  final qIdx = frag.indexOf('?');
  if (qIdx != -1) {
    final fragParams = Uri.splitQueryString(frag.substring(qIdx + 1));
    final fromFrag = fragParams['lang'];
    if (fromFrag != null && fromFrag.trim().isNotEmpty) return fromFrag.trim();
  }
  return null;
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final urlLang = _extractLangFromUrl();
  final savedCode = urlLang ??
      prefs.getString('app_language') ??
      prefs.getString('selected_language_code') ??
      'en';
  final matchedLang = kAppLanguages.firstWhere(
    (l) => l.code == savedCode && l.hasCompiledL10n,
    orElse: () => kAppLanguages.first,
  );
  if (urlLang != null) {
    await prefs.setString('app_language', matchedLang.code);
    await prefs.setString('selected_language_code', matchedLang.code);
  }
  WebL10n.localeNotifier.value = matchedLang.locale;
  Get.locale = matchedLang.locale;

  final savedTheme = prefs.getString('web_theme_mode') ?? 'light';
  final initialTheme = savedTheme == 'dark'
      ? ThemeMode.dark
      : (savedTheme == 'system' ? ThemeMode.system : ThemeMode.light);

  runApp(FgTrackerWebApp(
    initialThemeMode: initialTheme,
  ));
}

class FgTrackerWebApp extends StatelessWidget {
  const FgTrackerWebApp({
    super.key,
    required this.initialThemeMode,
  });

  final ThemeMode initialThemeMode;

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(1440, 900),
      minTextAdapt: true,
      builder: (context, child) => ValueListenableBuilder<Locale>(
        valueListenable: WebL10n.localeNotifier,
        builder: (context, activeLocale, _) => GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'FG Tracker',
          locale: activeLocale,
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
      ),
    );
  }
}
