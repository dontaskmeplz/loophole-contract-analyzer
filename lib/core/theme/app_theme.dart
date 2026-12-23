import 'package:flutter/material.dart';

abstract final class AppColors {
  static bool _isDarkMode = false;

  static void setDarkMode(bool value) => _isDarkMode = value;

  static bool get isDarkMode => _isDarkMode;

  static Color get ink =>
      _isDarkMode ? const Color(0xFFF4F4F5) : const Color(0xFF111113);
  static Color get secondaryInk =>
      _isDarkMode ? const Color(0xFFD4D4D8) : const Color(0xFF52525B);
  static Color get mutedInk =>
      _isDarkMode ? const Color(0xFFA1A1AA) : const Color(0xFF71717A);
  static Color get border =>
      _isDarkMode ? const Color(0xFF3F3F46) : const Color(0xFFE4E4E7);
  static Color get white =>
      _isDarkMode ? const Color(0xFF18181B) : const Color(0xFFFFFFFF);
  static Color get background =>
      _isDarkMode ? const Color(0xFF101013) : const Color(0xFFFFFFFF);
  static Color get surface =>
      _isDarkMode ? const Color(0xFF27272A) : const Color(0xFFF8F8FA);
  static Color get softSurface =>
      _isDarkMode ? const Color(0xFF202024) : const Color(0xFFF2F2F5);
  static Color get red =>
      _isDarkMode ? const Color(0xFFFCA5A5) : const Color(0xFFB91C1C);
  static Color get amber =>
      _isDarkMode ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
  static Color get green =>
      _isDarkMode ? const Color(0xFF6EE7B7) : const Color(0xFF047857);
  static Color get errorBackground =>
      _isDarkMode ? const Color(0xFF3F1D22) : const Color(0xFFFEF2F2);
  static Color get errorBorder =>
      _isDarkMode ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA);
  static Color get warningBackground =>
      _isDarkMode ? const Color(0xFF3A2A10) : const Color(0xFFFFFBEB);
  static Color get successBackground =>
      _isDarkMode ? const Color(0xFF12352B) : const Color(0xFFECFDF5);
}

abstract final class AppTheme {
  static ThemeData get light => _build(Brightness.light);

  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.ink,
          brightness: brightness,
        ).copyWith(
          primary: AppColors.ink,
          onPrimary: AppColors.white,
          surface: AppColors.white,
          onSurface: AppColors.ink,
          secondary: AppColors.secondaryInk,
          onSecondary: AppColors.white,
          error: AppColors.red,
          onError: AppColors.white,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.white,
        foregroundColor: AppColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      textTheme: TextTheme(
        headlineLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 28,
          height: 1.21,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 24,
          height: 1.25,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: TextStyle(
          color: AppColors.ink,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
          color: AppColors.ink,
          fontSize: 15,
          height: 1.35,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: AppColors.secondaryInk,
          fontSize: 15,
          height: 1.47,
        ),
        bodyMedium: TextStyle(
          color: AppColors.secondaryInk,
          fontSize: 14,
          height: 1.43,
        ),
        bodySmall: TextStyle(
          color: AppColors.secondaryInk,
          fontSize: 12,
          height: 1.5,
        ),
        labelMedium: TextStyle(
          color: AppColors.mutedInk,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.ink, width: 1.4),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: AppColors.ink,
          ),
        ),
      ),
    );
  }
}
