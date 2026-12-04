import 'package:flutter/material.dart';

abstract final class OnboardingTheme {
  static const cream = Color(0xFFFFF9F2);
  static const paper = Color(0xFFFFFDF9);
  static const ink = Color(0xFF302317);
  static const muted = Color(0xFF665548);
  static const orange = Color(0xFFED690B);
  static const action = Color(0xFFB74A00);
  static const peach = Color(0xFFFFE5CD);
  static const border = Color(0xFFEADCCD);
  static const _font = 'Plus Jakarta Sans';
  static const logo = 'assets/logo/logo_name.png';

  static ThemeData of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.copyWith(
      scaffoldBackgroundColor: cream,
      colorScheme: theme.colorScheme.copyWith(
        primary: action,
        onPrimary: Colors.white,
        surface: cream,
        onSurface: ink,
      ),
      textTheme: theme.textTheme.apply(fontFamily: _font, bodyColor: ink),
      primaryTextTheme: theme.primaryTextTheme.apply(fontFamily: _font),
    );
  }

  static ButtonStyle get primaryButton => FilledButton.styleFrom(
    backgroundColor: action,
    foregroundColor: Colors.white,
    minimumSize: const Size.fromHeight(52),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  );
}
