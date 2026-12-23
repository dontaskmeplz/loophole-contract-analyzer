import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_button.dart';
import '../../core/widgets/loophole_mark.dart';

class StartupScreen extends StatelessWidget {
  const StartupScreen({
    required this.language,
    required this.onLanguageChanged,
    super.key,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.topEnd,
                child: LanguageButton(
                  language: language,
                  onChanged: onLanguageChanged,
                ),
              ),
              const Spacer(flex: 5),
              const LoopholeMark(size: 64),
              const SizedBox(height: 24),
              Text(
                'Loophole',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Text(
                ar
                    ? 'اقرأ ما بين السطور قبل التوقيع'
                    : 'Read between the lines before you sign',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  minHeight: 5,
                  backgroundColor: AppColors.border,
                  valueColor: AlwaysStoppedAnimation(AppColors.ink),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                ar ? 'جارٍ تجهيز عقدك...' : 'Getting things ready...',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.mutedInk),
              ),
              const Spacer(flex: 7),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 16,
                    color: AppColors.mutedInk,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    ar
                        ? 'تحليل عقود مشفّر وآمن'
                        : 'Secure, private contract analysis',
                    style: Theme.of(context).textTheme.labelSmall
                        ?.copyWith(color: AppColors.mutedInk),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
