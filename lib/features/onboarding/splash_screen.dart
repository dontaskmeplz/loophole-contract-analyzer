import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_button.dart';
import '../../core/widgets/loophole_mark.dart';
import '../auth/auth_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({
    required this.language,
    required this.onLanguageChanged,
    required this.onContinue,
    super.key,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final VoidCallback onContinue;

  Future<void> _openAuth(BuildContext context) async {
    final signedIn = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(language: language, initialSignUp: true),
      ),
    );
    if (signedIn == true) onContinue();
  }

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const LoopholeMark(size: 38),
                  const SizedBox(width: 10),
                  Text(
                    'Loophole',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const Spacer(),
                  LanguageButton(
                    language: language,
                    onChanged: onLanguageChanged,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _ClausePreview(isArabic: ar),
              const SizedBox(height: 30),
              Text(
                ar
                    ? 'اقرأ ما بين السطور قبل ما تمضي.'
                    : 'Read between the lines before you sign.',
                style: Theme.of(context).textTheme.headlineLarge,
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: 10),
              Text(
                ar
                    ? 'ارفع أي عقد عشان تكتشف البنود المهمة وتفهمها بكلام واضح.'
                    : 'Upload any contract to spot important clauses and understand them in plain language.',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                onPressed: () => _openAuth(context),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(ar ? 'ابدأ الآن' : 'Get started'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.ink,
                  foregroundColor: AppColors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 5),
              TextButton(
                onPressed: onContinue,
                child: Text(
                  ar ? 'المتابعة كضيف' : 'Continue as guest',
                  style: TextStyle(
                    color: AppColors.secondaryInk,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ar
                    ? 'التحليل للمساعدة على الفهم، وليس استشارة قانونية.'
                    : 'A contract helper, not a substitute for legal advice.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.mutedInk),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClausePreview extends StatelessWidget {
  const _ClausePreview({required this.isArabic});

  final bool isArabic;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                isArabic ? 'بند 8.2 • عدم منافسة' : 'CLAUSE 8.2 • NON-COMPETE',
                style: TextStyle(
                  color: AppColors.secondaryInk,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.25,
                ),
              ),
            ),
            _StatusPill(
              text: isArabic ? 'علامة حمراء' : 'Red flag',
              color: AppColors.red,
              background: AppColors.errorBackground,
            ),
          ],
        ),
        const SizedBox(height: 16),
        _PreviewLine(widthFactor: 0.94),
        const SizedBox(height: 8),
        _PreviewLine(widthFactor: 0.76),
        const SizedBox(height: 8),
        Container(
          height: 4,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: AppColors.red),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome_outlined, size: 18),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  isArabic
                      ? 'مدة 24 شهرًا قد تكون واسعة. راجع إمكانية تقليلها.'
                      : 'A 24-month restriction may be unusually broad. Review whether it can be shortened.',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PreviewLine extends StatelessWidget {
  const _PreviewLine({required this.widthFactor});

  final double widthFactor;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    widthFactor: widthFactor,
    alignment: AlignmentDirectional.centerStart,
    child: Container(
      height: 9,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(99),
      ),
    ),
  );
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.text,
    required this.color,
    required this.background,
  });

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 6, color: color),
        const SizedBox(width: 5),
        Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
      ],
    ),
  );
}
