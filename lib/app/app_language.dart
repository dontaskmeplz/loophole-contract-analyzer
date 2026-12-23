enum AppLanguage { english, arabic }

extension AppLanguageLabels on AppLanguage {
  bool get isArabic => this == AppLanguage.arabic;

  String get toggleLabel => isArabic ? 'English' : 'العربية';
}
