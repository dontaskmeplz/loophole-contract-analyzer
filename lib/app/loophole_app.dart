import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';
import '../core/services/supabase_config.dart';
import '../core/theme/app_theme.dart';
import '../features/home/app_shell.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/startup_screen.dart';

class LoopholeApp extends StatefulWidget {
  const LoopholeApp({super.key, this.initializeSupabase});

  final Future<void> Function()? initializeSupabase;

  @override
  State<LoopholeApp> createState() => _LoopholeAppState();
}

class _LoopholeAppState extends State<LoopholeApp> {
  AppLanguage _language = AppLanguage.english;
  bool _isDarkMode = false;
  bool _isInitializing = true;
  bool _hasStarted = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _isDarkMode = preferences.getBool('loophole_dark_mode') ?? false;
      _language = preferences.getString('loophole_language') == 'arabic'
          ? AppLanguage.arabic
          : AppLanguage.english;
    } catch (error) {
      debugPrint('App preference load failed: $error');
    }
    try {
      await (widget.initializeSupabase ?? SupabaseConfig.initialize)();
    } catch (error, stackTrace) {
      debugPrint('Supabase startup failed: $error\n$stackTrace');
    }
    if (!mounted) return;

    setState(() {
      _isInitializing = false;
      _hasStarted =
          SupabaseConfig.isInitialized &&
          SupabaseConfig.client.auth.currentSession != null;
    });
  }

  Future<void> _setLanguage(AppLanguage language) async {
    setState(() => _language = language);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString('loophole_language', language.name);
    } catch (error) {
      debugPrint('Language preference save failed: $error');
    }
  }

  Future<void> _setDarkMode(bool value) async {
    setState(() => _isDarkMode = value);
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('loophole_dark_mode', value);
    } catch (error) {
      debugPrint('Theme preference save failed: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = _language == AppLanguage.arabic;
    AppColors.setDarkMode(_isDarkMode);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Loophole',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: _isInitializing
          ? StartupScreen(language: _language)
          : _hasStarted
          ? AppShell(
              language: _language,
              onLanguageChanged: _setLanguage,
              isDarkMode: _isDarkMode,
              onDarkModeChanged: _setDarkMode,
            )
          : SplashScreen(
              language: _language,
              onLanguageChanged: _setLanguage,
              onContinue: () => setState(() => _hasStarted = true),
            ),
    );
  }
}
