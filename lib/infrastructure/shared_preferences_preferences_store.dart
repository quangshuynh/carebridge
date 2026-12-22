import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/preferences/preferences.dart';
import '../domain/preferences/preferences_json.dart';
import '../services/preferences_store.dart';

/// Keeps preferences in the platform's app-private key-value storage as one
/// JSON value, so a save replaces all of them or none.
class SharedPreferencesPreferencesStore implements PreferencesStore {
  SharedPreferencesPreferencesStore({
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;
  final Future<SharedPreferences> Function() _preferences;

  static const key = 'preferences';

  /// The one preference earlier versions saved. Still written, so going back
  /// to one of them keeps the display readable.
  static const highContrastKey = 'display.highContrast';

  @override
  Future<Preferences?> load() async {
    final stored = await _preferences();
    final Object? saved = stored.get(key);
    if (saved is String) {
      try {
        return PreferencesJson.decodeSaved(jsonDecode(saved));
      } on FormatException {
        // Not JSON at all; high contrast may still be known below.
      }
    }
    final Object? highContrast = stored.get(highContrastKey);
    if (highContrast is! bool) return null;
    return Preferences(display: DisplayPreferences(highContrast: highContrast));
  }

  @override
  Future<void> save(Preferences preferences) async {
    final stored = await _preferences();
    final saved = await stored.setString(
      key,
      jsonEncode(PreferencesJson.encode(preferences)),
    );
    if (!saved) throw StateError('Preferences were not saved.');
    await stored.setBool(highContrastKey, preferences.display.highContrast);
  }

  @override
  Future<void> erase() async {
    final stored = await _preferences();
    for (final name in const [key, highContrastKey]) {
      if (!await stored.remove(name)) {
        throw StateError('Preferences were not removed.');
      }
    }
  }
}
