import 'package:flutter/material.dart';

class LokmaColors {
  static const terracotta = Color(0xFFC8553D);
  static const saffron = Color(0xFFF2A65A);
  static const cream = Color(0xFFFFF8F0);
  static const olive = Color(0xFF4F7A4F);
  static const ink = Color(0xFF2B2118);
  static const muted = Color(0xFF7A6A5C);
  static const aiPurple = Color(0xFF6C4AB6);
  static const aiTint = Color(0xFFF3EEFF);
  static const aiGradient = LinearGradient(
    colors: [Color(0xFF6C4AB6), Color(0xFFC8553D)],
  );
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: LokmaColors.terracotta,
    primary: LokmaColors.terracotta,
    secondary: LokmaColors.saffron,
    surface: LokmaColors.cream,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: LokmaColors.cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: LokmaColors.cream,
      foregroundColor: LokmaColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFF0E4D7)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
  );
}
