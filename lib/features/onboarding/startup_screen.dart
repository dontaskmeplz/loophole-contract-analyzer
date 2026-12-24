import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/theme/app_theme.dart';

class StartupScreen extends StatelessWidget {
  const StartupScreen({required this.language, super.key});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final loadingText = language.isArabic
        ? 'جارٍ تجهيز التطبيق...'
        : 'Getting things ready...';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/loophole_splash_mark.png',
                  width: 72,
                  height: 74,
                  color: AppColors.ink,
                  colorBlendMode: BlendMode.srcIn,
                  filterQuality: FilterQuality.high,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 16),
                Text(
                  'Loophole',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 112,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 3,
                      backgroundColor: AppColors.border,
                      valueColor: AlwaysStoppedAnimation(AppColors.ink),
                      semanticsLabel: loadingText,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  loadingText,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.mutedInk),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
