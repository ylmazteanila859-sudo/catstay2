import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const purple = Color(0xFF7456C9); // main brand colour
  static const lavender = Color(0xFFB9A2F0);
  static const matcha = Color(0xFFA9CB84); // light matcha green
  static const matchaDeep = Color(0xFF6FA24F);
  static const sky = Color(0xFF9BD5F2); // light blue
  static const deep = Color(0xFF2B2250); // text (dark purple)
  static const mist = Color(0xFFF5F9FE); // page background (white-blue)
  static const sunrise = Color(0xFFF2A33A); // small accent
  static const available = Color(0xFF5FA052); // rooms available
  static const full = Color(0xFFD64545); // no rooms
  static const unviewedTint = Color(0xFFEAF6DF); // light matcha card = not viewed yet
  static const viewedTint = Color(0xFFE8E8EC); // gray card = already viewed
}

class AppGradients {
  static const primary = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF9378E8), Color(0xFF6A4BC0)]);
  static const matcha = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFC3E2A4), Color(0xFF7DB05A)]);
  static const sky = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFCDEBFA), Color(0xFF8CCBEA)]);
  static const page = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Colors.white, Color(0xFFE6F3FC), Color(0xFFF1EAFB)]);
  static const heroOverlay = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0x405A3FA8), Color(0xE62B2250)]);
  static const login = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF8A6AE0), Color(0xFF86C9EE), Color(0xFFBFE3A0)]);
}

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.purple, primary: AppColors.purple, surface: Colors.white),
    scaffoldBackgroundColor: AppColors.mist,
  );
  final body = GoogleFonts.dmSansTextTheme(base.textTheme)
      .apply(bodyColor: AppColors.deep, displayColor: AppColors.deep);
  return base.copyWith(
    textTheme: body.copyWith(
      headlineMedium: GoogleFonts.fraunces(
          textStyle: body.headlineMedium, fontWeight: FontWeight.w700),
      headlineSmall: GoogleFonts.fraunces(
          textStyle: body.headlineSmall, fontWeight: FontWeight.w700),
      titleLarge:
          GoogleFonts.fraunces(textStyle: body.titleLarge, fontWeight: FontWeight.w600),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)))),
    chipTheme: base.chipTheme.copyWith(side: BorderSide.none),
  );
}
