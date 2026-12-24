import 'package:flutter/material.dart';

abstract final class AppColors {
  static const navy = Color(0xFF1D3557);
  static const steel = Color(0xFF457B9D);
  static const aqua = Color(0xFFA8DADC);
  static const honeydew = Color(0xFFF1FAEE);
  static const imperialRed = Color(0xFFE63946);

  static bool _isDarkMode = false;

  static void setDarkMode(bool value) => _isDarkMode = value;

  static bool get isDarkMode => _isDarkMode;

  static Color get ink => _isDarkMode ? honeydew : navy;
  static Color get secondaryInk => _isDarkMode ? aqua : const Color(0xFF334E6E);
  static Color get mutedInk => _isDarkMode ? aqua : steel;
  static Color get border => _isDarkMode ? steel : const Color(0xFFC1D5D8);
  static Color get white => _isDarkMode ? navy : const Color(0xFFFFFFFF);
  static Color get background =>
      _isDarkMode ? const Color(0xFF10243A) : honeydew;
  static Color get surface => _isDarkMode ? navy : const Color(0xFFE5F0E3);
  static Color get softSurface => _isDarkMode ? const Color(0xFF2A4B6C) : aqua;
  static Color get red => imperialRed;
  static Color get amber => _isDarkMode ? aqua : navy;
  static Color get green => _isDarkMode ? aqua : steel;
  static Color get errorBackground =>
      red.withValues(alpha: _isDarkMode ? 0.2 : 0.1);
  static Color get errorBorder =>
      red.withValues(alpha: _isDarkMode ? 0.55 : 0.35);
  static Color get warningBackground =>
      (_isDarkMode ? steel : aqua).withValues(alpha: _isDarkMode ? 0.35 : 0.38);
  static Color get successBackground =>
      steel.withValues(alpha: _isDarkMode ? 0.35 : 0.14);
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
          primaryContainer: AppColors.softSurface,
          onPrimaryContainer: AppColors.ink,
          surface: AppColors.white,
          onSurface: AppColors.ink,
          secondary: AppColors.green,
          onSecondary: AppColors.white,
          secondaryContainer: AppColors.softSurface,
          onSecondaryContainer: AppColors.ink,
          tertiary: AppColors.aqua,
          onTertiary: AppColors.navy,
          tertiaryContainer: AppColors.aqua,
          onTertiaryContainer: AppColors.navy,
          error: AppColors.red,
          onError: AppColors.navy,
          errorContainer: AppColors.errorBackground,
          onErrorContainer: AppColors.red,
          outline: AppColors.border,
          outlineVariant: AppColors.border,
          surfaceContainerLow: AppColors.surface,
          surfaceContainer: AppColors.softSurface,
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
