import 'package:flutter/material.dart';
import 'package:fgtracker/app/config/themes_data.dart';

/// Central web-only theme derived from the app's existing [ToggleThemeData]
/// palette so no screen, card, dialog, sheet, or drawer uses plain white.
class WebTheme {
  WebTheme._();

  static const Color primary = ToggleThemeData.darkPurple; // #5338EE
  static const Color accent = ToggleThemeData.Appcolor; // #8274FD
  static const Color sidebarBg = Color(0xFF131129);
  static const Color sidebarBorder = Color(0xFF28244A);

  // Light palette (soft lavender surfaces derived from ToggleThemeData.chatBackground)
  static const Color lightScaffold = Color(0xFFEAE5FF);
  static const Color lightCard = Color(0xFFF2EEFF);
  static const Color lightElevated = Color(0xFFE2DBFF);
  static const Color lightBorder = Color(0xFFD0C6FA);
  static const Color lightTextPrimary = Color(0xFF131129);
  static const Color lightTextSecondary = Color(0xFF4B476B);

  // Dark palette (indigo-matte surfaces derived from ToggleThemeData.BlackMatte)
  static const Color darkScaffold = Color(0xFF161426);
  static const Color darkCard = Color(0xFF201D36);
  static const Color darkElevated = Color(0xFF2A2646);
  static const Color darkBorder = Color(0xFF39345C);
  static const Color darkTextPrimary = Color(0xFFF2F0FF);
  static const Color darkTextSecondary = Color(0xFFB8B2D8);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color scaffold(BuildContext context) =>
      isDark(context) ? darkScaffold : lightScaffold;

  static Color card(BuildContext context) =>
      isDark(context) ? darkCard : lightCard;

  static Color elevated(BuildContext context) =>
      isDark(context) ? darkElevated : lightElevated;

  static Color border(BuildContext context) =>
      isDark(context) ? darkBorder : lightBorder;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? darkTextPrimary : lightTextPrimary;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? darkTextSecondary : lightTextSecondary;

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.light,
          surface: lightCard,
        ),
        scaffoldBackgroundColor: lightScaffold,
        canvasColor: lightCard,
        cardColor: lightCard,
        cardTheme: const CardThemeData(
          color: lightCard,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: lightCard,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: lightCard,
          surfaceTintColor: Colors.transparent,
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: sidebarBg,
          surfaceTintColor: Colors.transparent,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: lightCard,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: lightElevated,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: lightBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: lightBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: primary, width: 1.5),
          ),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: accent,
          brightness: Brightness.dark,
          surface: darkCard,
        ),
        scaffoldBackgroundColor: darkScaffold,
        canvasColor: darkCard,
        cardColor: darkCard,
        cardTheme: const CardThemeData(
          color: darkCard,
          surfaceTintColor: Colors.transparent,
        ),
        dialogTheme: const DialogThemeData(
          backgroundColor: darkCard,
          surfaceTintColor: Colors.transparent,
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: darkCard,
          surfaceTintColor: Colors.transparent,
        ),
        drawerTheme: const DrawerThemeData(
          backgroundColor: sidebarBg,
          surfaceTintColor: Colors.transparent,
        ),
        popupMenuTheme: const PopupMenuThemeData(
          color: darkCard,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: darkElevated,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: darkBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: darkBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: accent, width: 1.5),
          ),
        ),
      );
}
