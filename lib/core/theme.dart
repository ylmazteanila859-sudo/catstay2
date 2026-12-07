import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const purple = Color(0xFF7456C9); // main brand colour
  static const lavender = Color(0xFFB9A2F0);
  static const lilacLight = Color(0xFFECE4FF);
  static const matcha = Color(0xFFA9CB84); // light matcha green
  static const matchaDeep = Color(0xFF6FA24F);
  static const sky = Color(0xFF9BD5F2); // light blue
  static const skyDeep = Color(0xFF4BA3D8);
  static const deep = Color(0xFF2B2250); // text (dark purple)
  static const mist = Color(0xFFF5F9FE); // page background (white-blue)
  static const sunrise = Color(0xFFF2A33A); // small accent
  static const available = Color(0xFF3F7A35); // rooms available
  static const full = Color(0xFFC23434); // no rooms
  static const pending = Color(0xFF865000);
  static const muted = Color(0xFF625D70); // secondary text on light surfaces
  static const unviewedTint = Color(
    0xFFEAF6DF,
  ); // light matcha card = not viewed yet
  static const viewedTint = Color(0xFFE8E8EC); // gray card = already viewed
  static const peach = Color(0xFFFFD9B8);
}

class AppGradients {
  static const primary = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF9378E8), Color(0xFF6A4BC0)],
  );
  static const matcha = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC3E2A4), Color(0xFF7DB05A)],
  );
  static const sky = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFCDEBFA), Color(0xFF8CCBEA)],
  );
  static const page = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Colors.white, Color(0xFFE6F3FC), Color(0xFFF1EAFB)],
  );
  static const heroOverlay = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x405A3FA8), Color(0xE62B2250)],
  );
  static const login = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0xFF8665E9),
      Color(0xFF6E7AE8),
      Color(0xFF69B7F2),
      Color(0xFFBFE7AF),
    ],
  );
  static const button = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF7A5DE7), Color(0xFF5AC0DA)],
  );
}

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      primary: AppColors.purple,
      secondary: AppColors.skyDeep,
      surface: isDark ? const Color(0xFF191727) : Colors.white,
      brightness: brightness,
    ),
    scaffoldBackgroundColor: isDark ? const Color(0xFF120F1D) : AppColors.mist,
    brightness: brightness,
  );
  final textColor = isDark ? Colors.white : AppColors.deep;
  final body = GoogleFonts.dmSansTextTheme(base.textTheme)
      .apply(bodyColor: textColor, displayColor: textColor);
  final fieldFill = isDark ? const Color(0xFF1E1A2D) : Colors.white;
  final borderColor = isDark
      ? AppColors.purple.withValues(alpha: 80 / 255)
      : AppColors.purple.withValues(alpha: 20 / 255);
  final mutedText = isDark
      ? Colors.white70
      : AppColors.deep.withValues(alpha: 191 / 255);

  return base.copyWith(
    textTheme: body.copyWith(
      headlineMedium: GoogleFonts.fraunces(
        textStyle: body.headlineMedium,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: GoogleFonts.fraunces(
        textStyle: body.headlineSmall,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.fraunces(
        textStyle: body.titleLarge,
        fontWeight: FontWeight.w600,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: fieldFill.withValues(alpha: (isDark ? 220 : 230) / 255),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: TextStyle(color: mutedText),
      prefixIconColor: AppColors.purple,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.purple, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.full, width: 1.2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: Colors.white,
        backgroundColor: AppColors.purple,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 0,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      side: BorderSide.none,
      labelStyle: TextStyle(color: textColor),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.purple.withValues(alpha: (isDark ? 64 : 31) / 255);
          }
          return Colors.transparent;
        }),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? Colors.white : AppColors.deep;
          }
          return isDark
              ? Colors.white70
              : AppColors.deep.withValues(alpha: 179 / 255);
        }),
        shape: WidgetStateProperty.all(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    ),
  );
}
