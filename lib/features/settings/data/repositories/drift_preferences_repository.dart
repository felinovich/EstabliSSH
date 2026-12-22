import '../../../../core/database/app_database.dart';
import '../../../../core/localization/languages.dart';
import '../../../../core/theme/app_theme_mode.dart';
import '../../domain/entities/app_preferences.dart';
import '../../domain/repositories/preferences_repository.dart';

class DriftPreferencesRepository implements PreferencesRepository {
  DriftPreferencesRepository(this._database);

  final AppDatabase _database;

  @override
  Stream<AppPreferences> watch() {
    return _database.select(_database.settings).watch().map((rows) {
      return _fromRows(rows);
    });
  }

  @override
  Future<AppPreferences> read() async {
    final rows = await _database.select(_database.settings).get();
    return _fromRows(rows);
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    if (!validLanguage(preferences.localeCode)) throw ArgumentError('locale');
    await _database.batch((batch) {
      batch.insertAllOnConflictUpdate(_database.settings, [
        SettingsCompanion.insert(
          key: 'theme',
          value: _themeToDb(preferences.themeMode),
        ),
        SettingsCompanion.insert(key: 'locale', value: preferences.localeCode),
        SettingsCompanion.insert(
          key: 'perServerConcurrency',
          value: preferences.perServerConcurrency.toString(),
        ),
        SettingsCompanion.insert(
          key: 'globalConcurrency',
          value: preferences.globalConcurrency.toString(),
        ),
      ]);
    });
  }

  AppPreferences _fromRows(List<Setting> rows) {
    final values = <String, String>{for (final row in rows) row.key: row.value};
    final perServer = int.tryParse(values['perServerConcurrency'] ?? '') ?? 2;
    final global = int.tryParse(values['globalConcurrency'] ?? '') ?? 4;
    return AppPreferences(
      themeMode: _themeFromDb(values['theme']),
      localeCode: validLanguage(values['locale'])
          ? values['locale']!
          : 'system',
      perServerConcurrency: perServer > 0 ? perServer : 2,
      globalConcurrency: global > 0 ? global : 4,
    );
  }

  AppThemeMode _themeFromDb(String? value) {
    switch (value) {
      case 'light':
        return AppThemeMode.light;
      case 'dark':
        return AppThemeMode.dark;
      case 'system':
      default:
        return AppThemeMode.system;
    }
  }

  String _themeToDb(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return 'light';
      case AppThemeMode.dark:
        return 'dark';
      case AppThemeMode.system:
        return 'system';
    }
  }
}
