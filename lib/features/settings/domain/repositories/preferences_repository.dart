import '../entities/app_preferences.dart';

abstract interface class PreferencesRepository {
  Stream<AppPreferences> watch();

  Future<AppPreferences> read();

  Future<void> save(AppPreferences preferences);
}
