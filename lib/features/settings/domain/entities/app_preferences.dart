import '../../../../core/theme/app_theme_mode.dart';

class AppPreferences {
  const AppPreferences({
    required this.themeMode,
    required this.localeCode,
    required this.perServerConcurrency,
    required this.globalConcurrency,
  });

  final AppThemeMode themeMode;
  final String localeCode;
  final int perServerConcurrency;
  final int globalConcurrency;

  static const defaults = AppPreferences(
    themeMode: AppThemeMode.system,
    localeCode: 'system',
    perServerConcurrency: 2,
    globalConcurrency: 4,
  );

  AppPreferences copyWith({
    AppThemeMode? themeMode,
    String? localeCode,
    int? perServerConcurrency,
    int? globalConcurrency,
  }) {
    return AppPreferences(
      themeMode: themeMode ?? this.themeMode,
      localeCode: localeCode ?? this.localeCode,
      perServerConcurrency: perServerConcurrency ?? this.perServerConcurrency,
      globalConcurrency: globalConcurrency ?? this.globalConcurrency,
    );
  }
}
