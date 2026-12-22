import '../domain/settings_code.dart';

/// Where the settings code is kept, on this device only and apart from the
/// boards, so it is never part of a backup.
abstract interface class SettingsCodeStore {
  /// Null when settings open without a code.
  Future<SettingsCode?> load();
  Future<void> save(SettingsCode code);
  Future<void> erase();
}
