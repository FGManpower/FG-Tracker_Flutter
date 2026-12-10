import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ToggleThemeData {
  static Color white = Colors.white;
  static Color BlackMatte = Color(0xff28282B);
  static Color BlackMatteLight = Color(0xff303034); //option two
  static Color WhiteMatte = Color(0xffF2F3F4);

  static Color backgroundSmookyBlack = Color(0xff242424);
  static Color backgroundBlack = BlackMatteLight; // Main Background Color
  static Color darkThemeBackground =
      BlackMatte; //app bar card bottomnavigation and Content Background Color
  static Color black = Colors.black;
  static Color backgroundWhite = Color(0xffF5F5F5);

  static const Color Appcolor = Color(0xff8274FD);
  static const Color darkPurple = Color(0xFF5338EE);
  static const Color joinGroupStart = Color(0xFF6B4DFF);
  static const Color joinGroupEnd = Color(0xFF5338EE);
  static const LinearGradient joinGroupGradient = LinearGradient(
    colors: [joinGroupStart, joinGroupEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
  static const Color customBlue = Color(0xFF313F5E);
  static Color GreyShade = Colors.grey.shade200;
  static Color grey = Colors.grey;
  static Color chatBackground = Color(0xFFF2F0FF);






  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(seedColor: ToggleThemeData.white),
    primaryColor: ToggleThemeData.white,
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: AppBarTheme(
      backgroundColor: ToggleThemeData.white,
      surfaceTintColor: ToggleThemeData.white,
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: darkPurple,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.light,
      ),
    ),
    bottomNavigationBarTheme:
    BottomNavigationBarThemeData(backgroundColor: ToggleThemeData.white),
    canvasColor: ToggleThemeData.white,
    primaryColorLight: ToggleThemeData.white,
    cardColor: ToggleThemeData.white,
    shadowColor: Colors.white,
    cardTheme: const CardThemeData(color: Colors.white),
    iconTheme: IconThemeData(color: ToggleThemeData.black),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: ToggleThemeData.black,
        backgroundColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ToggleThemeData.black,
        backgroundColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ToggleThemeData.black,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    iconButtonTheme: const IconButtonThemeData(
      style: ButtonStyle(
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ToggleThemeData.black,
      unselectedLabelColor: Colors.grey,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
    ),
    textTheme: TextTheme(
      headlineLarge: TextStyle(color: ToggleThemeData.black, fontSize: 16),
      titleLarge: TextStyle(
        color: ToggleThemeData.black,
      ),
      labelLarge: TextStyle(color: ToggleThemeData.black, fontSize: 12),
    ),
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: false,
    brightness: Brightness.dark,
    appBarTheme: AppBarTheme(
      backgroundColor: darkThemeBackground,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: darkThemeBackground,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.light,
      ),
    ),
    primaryColor: ToggleThemeData.backgroundBlack,
    canvasColor: ToggleThemeData.backgroundBlack,
    scaffoldBackgroundColor: backgroundBlack,
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: ToggleThemeData.darkThemeBackground,
    ),
    cardColor: ToggleThemeData.darkThemeBackground,
    iconTheme: IconThemeData(color: ToggleThemeData.white),
    primaryColorLight: ToggleThemeData.backgroundBlack,
    textTheme: TextTheme(
      labelLarge: TextStyle(
        color: ToggleThemeData.WhiteMatte,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: ToggleThemeData.white,
        backgroundColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ToggleThemeData.white,
        backgroundColor: Colors.transparent,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ToggleThemeData.white,
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: ButtonStyle(
        splashFactory: NoSplash.splashFactory,
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: ToggleThemeData.white,
      unselectedLabelColor: Colors.grey,
      overlayColor: WidgetStateProperty.all(Colors.transparent),
    ),
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
  );
}

//================ Walkie-Talkie ======================= //
final Color bgLight = const Color(0xFFF6F8FD);
final Color cardWhite = Colors.white;
final Color primaryPurple = const Color(0xFF5A35FF);
final Color lightPurple = const Color(0xFF8B6CFF);
final Color softPurple = const Color(0xFFEDE9FE);
final Color activeGreen = const Color(0xFF22C55E);
final Color mutedRed = const Color(0xFFEF4444);
final Color textDark = const Color(0xFF1E1B2E);
final Color textSecondary = const Color(0xFF8E8EA8);
final Color slateGray = const Color(0xFF94A3B8);
