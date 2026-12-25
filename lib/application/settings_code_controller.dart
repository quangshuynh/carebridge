import 'package:flutter/foundation.dart';

import '../domain/settings_code.dart';
import '../services/settings_code_store.dart';

/// Owns the optional code asked for before settings open. A code that cannot
/// be read counts as none, so nobody is ever locked out.
class SettingsCodeController extends ChangeNotifier {
  SettingsCodeController({this.store});

  /// Null keeps the code in memory only.
  final SettingsCodeStore? store;
  SettingsCode? _code;
  bool _changedThisSession = false;
  bool _isDisposed = false;

  /// Whether a code is asked for.
  bool get isOn => _code != null;

  /// Reads the saved code once at startup. A change made before the read
  /// finishes is newer, so it is kept.
  Future<void> load() async {
    SettingsCode? saved;
    try {
      saved = await store?.load();
    } catch (_) {
      // Settings open without a code.
    }
    if (_changedThisSession || saved == null) return;
    _use(saved);
  }

  bool matches(String digits) => _code?.matches(digits) ?? true;

  /// Asks for [digits] from now on. Returns false, with nothing changed, when
  /// they could not be saved.
  Future<bool> turnOn(String digits) async {
    final code = SettingsCode.of(digits);
    try {
      await store?.save(code);
    } catch (_) {
      return false;
    }
    _change(code);
    return true;
  }

  /// Returns false when the code could not be removed and is still on.
  Future<bool> turnOff() async {
    try {
      await erase();
    } catch (_) {
      return false;
    }
    return true;
  }

  /// Removes the code. Throws when it could not be, and it is still on.
  Future<void> erase() async {
    await store?.erase();
    _change(null);
  }

  void _change(SettingsCode? code) {
    _changedThisSession = true;
    _use(code);
  }

  void _use(SettingsCode? code) {
    if (_isDisposed) return;
    _code = code;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
