import '../domain/preferences/preferences.dart';

/// Where preferences are kept on the device.
abstract interface class PreferencesStore {
  /// Null when nothing has been saved.
  Future<Preferences?> load();
  Future<void> save(Preferences preferences);
  Future<void> erase();
}
