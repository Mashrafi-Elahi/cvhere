import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color canvas = Color(0xFFF7F3EA);
  static const Color paper = Color(0xFFFFFEFA);
  static const Color white = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF101B2D);
  static const Color slate = Color(0xFF667085);
  static const Color cobalt = Color(0xFF2457D6);
  static const Color cobaltDark = Color(0xFF1948BC);
  static const Color selected = Color(0xFFEAF0FF);
  static const Color border = Color(0xFFD8D3C8);
  static const Color success = Color(0xFF16865C);
  static const Color warning = Color(0xFFF59E0B);
  static const Color softBlue = Color(0xFFF3F6FF);
}

ThemeData buildTheme() {
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: AppColors.cobalt,
    brightness: Brightness.light,
    surface: AppColors.paper,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    fontFamily: 'Inter',
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        color: AppColors.ink,
        fontFamily: 'Georgia',
        fontSize: 72,
        height: 0.98,
        letterSpacing: -2.4,
        fontWeight: FontWeight.w500,
      ),
      headlineLarge: TextStyle(
        color: AppColors.ink,
        fontFamily: 'Georgia',
        fontSize: 48,
        height: 1.04,
        letterSpacing: -1.2,
        fontWeight: FontWeight.w500,
      ),
      headlineMedium: TextStyle(
        color: AppColors.ink,
        fontFamily: 'Georgia',
        fontSize: 34,
        height: 1.1,
        fontWeight: FontWeight.w500,
      ),
      titleLarge: TextStyle(
        color: AppColors.ink,
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        color: AppColors.ink,
        fontSize: 15,
        height: 1.3,
        fontWeight: FontWeight.w700,
      ),
      bodyLarge: TextStyle(
        color: AppColors.slate,
        fontSize: 19,
        height: 1.55,
      ),
      bodyMedium: TextStyle(
        color: AppColors.slate,
        fontSize: 15,
        height: 1.5,
      ),
      labelLarge: TextStyle(
        color: AppColors.ink,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      hintStyle: const TextStyle(color: Color(0xFF98A2B3), fontSize: 13),
      labelStyle: const TextStyle(color: AppColors.slate, fontSize: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.cobalt, width: 1.5),
      ),
    ),
  );
}
