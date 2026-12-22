import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:establissh/core/database/app_database.dart';
import 'package:establissh/core/theme/app_theme_mode.dart';
import 'package:establissh/features/settings/data/repositories/drift_preferences_repository.dart';
import 'package:establissh/features/settings/domain/entities/app_preferences.dart';

void main() {
  late AppDatabase database;
  late DriftPreferencesRepository repository;

  setUp(() {
    database = AppDatabase(executor: NativeDatabase.memory());
    repository = DriftPreferencesRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('lee valores predeterminados en instalación inicial', () async {
    final preferences = await repository.read();
    expect(preferences.themeMode, AppThemeMode.system);
    expect(preferences.localeCode, 'system');
    expect(preferences.perServerConcurrency, 2);
    expect(preferences.globalConcurrency, 4);
  });

  test('persiste preferencias', () async {
    const updated = AppPreferences(
      themeMode: AppThemeMode.dark,
      localeCode: 'en',
      perServerConcurrency: 3,
      globalConcurrency: 6,
    );

    await repository.save(updated);
    final preferences = await repository.read();
    expect(preferences.themeMode, AppThemeMode.dark);
    expect(preferences.localeCode, 'en');
    expect(preferences.perServerConcurrency, 3);
    expect(preferences.globalConcurrency, 6);
  });
}
