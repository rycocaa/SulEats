import 'package:flutter/material.dart';

class CommunityTheme {
  static const background = Color(0xFFFFF9F2);
  static const ink = Color(0xFF302317);
  static const brand = Color(0xFFED690B);
  static const action = Color(0xFFB74A00);
  static const peach = Color(0xFFFFE5CD);
  static const card = Color(0xFFFFFFFF);

  static ThemeData apply(ThemeData theme) => theme.copyWith(
    scaffoldBackgroundColor: background,
    colorScheme: theme.colorScheme.copyWith(
      primary: action,
      onPrimary: Colors.white,
      primaryContainer: peach,
      onPrimaryContainer: ink,
      surface: card,
      onSurface: ink,
    ),
    textTheme: theme.textTheme.apply(bodyColor: ink, displayColor: ink),
  );
}
