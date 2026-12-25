import 'package:flutter/material.dart';

import '../../app/app_language.dart';
import '../../core/services/supabase_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/language_button.dart';
import 'legal_glossary_screen.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    required this.language,
    required this.onLanguageChanged,
    required this.email,
    required this.fullName,
    required this.contractCount,
    required this.onShowHistory,
    required this.onSignIn,
    required this.onSignOut,
    required this.isDarkMode,
    required this.onDarkModeChanged,
  });

  final AppLanguage language;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final String? email;
  final String? fullName;
  final int contractCount;
  final VoidCallback onShowHistory;
  final VoidCallback onSignIn;
  final VoidCallback onSignOut;
  final bool isDarkMode;
  final ValueChanged<bool> onDarkModeChanged;

  @override
  Widget build(BuildContext context) {
    final ar = language.isArabic;
    final displayName = fullName ?? email ?? (ar ? 'مستخدم ضيف' : 'Guest user');
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                ar ? 'الملف الشخصي' : 'Profile',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            IconButton(
              tooltip: email == null
                  ? (ar ? 'تسجيل الدخول' : 'Sign in')
                  : (ar ? 'تسجيل الخروج' : 'Sign out'),
              onPressed: email == null
                  ? onSignIn
                  : () => _confirmSignOut(context, ar),
              icon: Icon(
                email == null ? Icons.login_rounded : Icons.logout_rounded,
              ),
              style: IconButton.styleFrom(
                side: BorderSide(color: AppColors.border),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Card(
          color: AppColors.surface,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.ink,
                  foregroundColor: AppColors.white,
                  child: Text(
                    _initials(displayName, ar),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        email ??
                            (SupabaseConfig.isConfigured
                                ? (ar ? 'لم تسجل الدخول' : 'Not signed in')
                                : (ar
                                      ? 'الاتصال غير مهيأ'
                                      : 'Connection not configured')),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        _ProfileAction(
          icon: Icons.folder_open_outlined,
          title: ar ? 'العقود المحفوظة' : 'Saved contracts',
          trailing: Text(
            '$contractCount',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          onTap: onShowHistory,
        ),
        const SizedBox(height: 9),
        _ProfileAction(
          icon: Icons.menu_book_outlined,
          title: ar ? 'قاموس قانوني مبسّط' : 'Legal glossary',
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: AppColors.mutedInk,
          ),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LegalGlossaryScreen(language: language),
            ),
          ),
        ),
        const SizedBox(height: 9),
        _ProfileAction(
          icon: Icons.dark_mode_outlined,
          title: ar ? 'الوضع الداكن' : 'Dark mode',
          trailing: Switch(value: isDarkMode, onChanged: onDarkModeChanged),
          onTap: () => onDarkModeChanged(!isDarkMode),
        ),
        const SizedBox(height: 9),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Icon(Icons.translate_rounded, color: AppColors.ink),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  ar ? 'لغة التطبيق' : 'App language',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              LanguageButton(language: language, onChanged: onLanguageChanged),
            ],
          ),
        ),
        if (email == null) ...[
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onSignIn,
            icon: const Icon(Icons.login_rounded),
            label: Text(
              ar ? 'تسجيل الدخول أو إنشاء حساب' : 'Sign in or create account',
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmSignOut(BuildContext context, bool isArabic) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(isArabic ? 'تسجيل الخروج؟' : 'Sign out?'),
        content: Text(
          isArabic
              ? 'تقدر ترجع لحسابك بتسجيل الدخول مرة تانية.'
              : 'You can return to your account by signing in again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(isArabic ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isArabic ? 'تسجيل الخروج' : 'Sign out'),
          ),
        ],
      ),
    );
    if (confirmed == true) onSignOut();
  }

  String _initials(String value, bool isArabic) {
    final words = value.trim().split(RegExp(r'\s+'));
    if (words.length > 1)
      return '${words.first[0]}${words.last[0]}'.toUpperCase();
    return value.isEmpty ? (isArabic ? 'ض' : 'G') : value[0].toUpperCase();
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.trailing,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.white,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        constraints: const BoxConstraints(minHeight: 52),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.ink),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            trailing,
          ],
        ),
      ),
    ),
  );
}
