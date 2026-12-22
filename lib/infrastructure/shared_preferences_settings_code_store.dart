import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/settings_code.dart';
import '../domain/strict_json.dart';
import '../services/settings_code_store.dart';

/// Keeps the salt and hash of the settings code, never its digits, in the
/// platform's app-private key-value storage.
class SharedPreferencesSettingsCodeStore implements SettingsCodeStore {
  SharedPreferencesSettingsCodeStore({
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;
  final Future<SharedPreferences> Function() _preferences;

  static const key = 'settings.code';

  /// Throws [FormatException] when what is saved is not a code.
  @override
  Future<SettingsCode?> load() async {
    final Object? saved = (await _preferences()).get(key);
    if (saved == null) return null;
    if (saved is! String) throw const FormatException('not text');
    final object = StrictJsonObject(jsonDecode(saved), 'settings code');
    final code = SettingsCode(
      salt: object.read<String>('salt'),
      hash: object.read<String>('hash'),
    );
    object.finish();
    return code;
  }

  @override
  Future<void> save(SettingsCode code) async {
    final saved = await (await _preferences()).setString(
      key,
      jsonEncode({'salt': code.salt, 'hash': code.hash}),
    );
    if (!saved) throw StateError('The settings code was not saved.');
  }

  @override
  Future<void> erase() async {
    final removed = await (await _preferences()).remove(key);
    if (!removed) throw StateError('The settings code was not removed.');
  }
}
