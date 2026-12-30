import 'package:flutter/material.dart';

/// Lokma's look: white ground, near-black actions, one warm orange accent,
/// a soft peach tint for anything the AI says. Taken from the approved design.
class LokmaColors {
  // Core palette.
  static const ink = Color(0xFF141414); // text and primary buttons
  static const accent = Color(0xFFEA580C); // logo, icons, highlights
  static const accentDeep = Color(0xFFC2410C); // accent text (passes contrast)
  static const aiTint = Color(0xFFFFE8D4); // AI bubbles and panels
  static const aiTintSoft = Color(0xFFFFF1E6); // AI chips
  static const aiInk = Color(0xFF7C2D12); // text on the AI tint
  static const muted = Color(0xFF5C5C5C);
  static const subtle = Color(0xFF6B6B6B);
  static const line = Color(0xFFE3E3E3);
  static const divider = Color(0xFFECECEC);
  static const field = Color(0xFFFAFAFA);
  static const chip = Color(0xFFF2F2F2);
  static const panel = Color(0xFFF7F7F7);
  static const safe = Color(0xFF067647);
  static const safeTint = Color(0xFFECFDF3);
  static const safeInk = Color(0xFF05603A);
  static const warn = Color(0xFFB42318);
  static const warnTint = Color(0xFFFEF0EF);
  static const warnLine = Color(0xFFF8C9C4);
  static const warnInk = Color(0xFF912018);

  // Older names kept so every screen moves to the new look at once.
  static const terracotta = accentDeep;
  static const saffron = accent;
  static const cream = Colors.white;
  static const olive = safe;
  static const aiPurple = accentDeep;

  static const cardShadow = [
    BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0D000000), blurRadius: 16, offset: Offset(0, 6)),
  ];
}

const _pill = StadiumBorder();

ThemeData buildTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: LokmaColors.accent,
        brightness: Brightness.light,
      ).copyWith(
        primary: LokmaColors.ink,
        onPrimary: Colors.white,
        secondary: LokmaColors.accent,
        onSecondary: Colors.white,
        tertiary: LokmaColors.accentDeep,
        surface: Colors.white,
        onSurface: LokmaColors.ink,
        onSurfaceVariant: LokmaColors.muted,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: LokmaColors.panel,
        surfaceContainer: LokmaColors.panel,
        surfaceContainerHigh: LokmaColors.chip,
        surfaceContainerHighest: LokmaColors.chip,
        outline: LokmaColors.line,
        outlineVariant: LokmaColors.divider,
        error: LokmaColors.warn,
      );
  const title = TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'PlexArabic',
    fontFamilyFallback: const ['PlexHebrew'],
    scaffoldBackgroundColor: Colors.white,
    splashFactory: InkSparkle.splashFactory,
    textTheme: const TextTheme(
      headlineMedium: title,
      headlineSmall: title,
      titleLarge: title,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: LokmaColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: LokmaColors.ink,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: LokmaColors.divider),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: LokmaColors.divider,
      thickness: 1,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: LokmaColors.ink,
        foregroundColor: Colors.white,
        minimumSize: const Size(64, 50),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: _pill,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: LokmaColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(64, 50),
        shape: _pill,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: LokmaColors.ink,
        minimumSize: const Size(64, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        side: const BorderSide(color: LokmaColors.line),
        shape: _pill,
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: LokmaColors.ink,
        minimumSize: const Size(44, 44),
        shape: _pill,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: LokmaColors.ink,
        minimumSize: const Size(44, 44),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: LokmaColors.chip,
      selectedColor: LokmaColors.ink,
      secondarySelectedColor: LokmaColors.ink,
      checkmarkColor: Colors.white,
      side: BorderSide.none,
      shape: _pill,
      // One style for every chip kind: white on the dark selected chip.
      // (FilterChip ignores secondaryLabelStyle, so a plain colour left its
      // selected label black on black.)
      labelStyle: TextStyle(
        color: WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : LokmaColors.ink,
        ),
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      secondaryLabelStyle: const TextStyle(
        color: Colors.white,
        fontSize: 14,
        height: 1.2,
        fontWeight: FontWeight.w600,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: LokmaColors.field,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LokmaColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LokmaColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: LokmaColors.accentDeep, width: 2),
      ),
      hintStyle: const TextStyle(color: LokmaColors.subtle),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? LokmaColors.ink
            : const Color(0xFFC9C9C9),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: LokmaColors.ink,
        selectedForegroundColor: Colors.white,
        side: const BorderSide(color: LokmaColors.line),
      ),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: LokmaColors.ink,
      unselectedLabelColor: LokmaColors.subtle,
      indicatorColor: LokmaColors.accent,
      dividerColor: LokmaColors.divider,
      labelStyle: TextStyle(fontWeight: FontWeight.w700),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      height: 70,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: s.contains(WidgetState.selected)
              ? LokmaColors.accentDeep
              : LokmaColors.subtle,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          size: 24,
          color: s.contains(WidgetState.selected)
              ? LokmaColors.accentDeep
              : LokmaColors.subtle,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: LokmaColors.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      contentTextStyle: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.w600,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      showDragHandle: true,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: LokmaColors.accent,
    ),
  );
}
