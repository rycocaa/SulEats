import 'package:flutter/material.dart';

class AppTheme {
  // Core Design Guide Palette
  static const Color background = Color(0xFFFCFAF6); // Cream
  static const Color primaryOrange = Color(0xFFE9680B); // Primary
  static const Color textPrimary = Color(0xFF382B1E); // Brown
  static const Color secondaryGreen = Color(0xFFEDF0E3); // Light green

  // Supporting UI Tones
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFE7DFD5);
  static const Color textSecondary = Color(0xFF6E6053);
  static const Color peachBg = Color(0xFFFDF0E6);
  static const Color cardYellow = Color(0xFFF2C15A);
  static const Color cardRust = Color(0xFFB23A22);
  static const Color greenText = Color(0xFF2D5A3D);

  // Design Guide Dimensions
  static const double cardRadius = 16.0;
  static const double buttonHeight = 52.0; // Within 50–52 px standard
  static const double screenPadding = 20.0;

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryOrange,
        primary: primaryOrange,
        secondary: secondaryGreen,
        surface: background,
        onSurface: textPrimary,
      ),
      fontFamily: 'Plus Jakarta Sans',
      textTheme: const TextTheme(
        displayLarge: TextStyle(fontWeight: FontWeight.w700),
        displayMedium: TextStyle(fontWeight: FontWeight.w700),
        displaySmall: TextStyle(fontWeight: FontWeight.w700),
        headlineLarge: TextStyle(fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(fontWeight: FontWeight.w700),
        headlineSmall: TextStyle(fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontWeight: FontWeight.w700),
        titleSmall: TextStyle(fontWeight: FontWeight.w700),
        bodyLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w400),
        bodyMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w400),
        bodySmall: TextStyle(fontWeight: FontWeight.w400),
        labelLarge: TextStyle(fontWeight: FontWeight.w600),
        labelMedium: TextStyle(fontWeight: FontWeight.w500),
        labelSmall: TextStyle(fontWeight: FontWeight.w500),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surface,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size.fromHeight(buttonHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
