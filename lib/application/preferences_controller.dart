import 'package:flutter/foundation.dart';

import '../domain/preferences/preferences.dart';
import '../services/preferences_store.dart';

/// Owns the display, sound, and touch preferences. The board never waits for
/// storage: it starts with the standard preferences and switches once saved
/// ones are read. A storage failure keeps a change for this session.
class PreferencesController extends ChangeNotifier {
  PreferencesController({this.store});

  /// Null keeps preferences in memory only.
  final PreferencesStore? store;
  Preferences _preferences = Preferences.standard;
  bool _changedThisSession = false;
  bool _isDisposed = false;

  Preferences get preferences => _preferences;

  /// Reads saved preferences once at startup. A change made before the read
  /// finishes is newer, so it is kept.
  Future<void> load() async {
    Preferences? saved;
    try {
      saved = await store?.load();
    } catch (_) {
      // Unreadable storage leaves the standard preferences in place.
    }
    if (_changedThisSession || saved == null) return;
    _use(saved);
  }

  /// Changes some preferences at once; saving never delays or undoes it.
  Future<void> update(Preferences Function(Preferences current) change) async {
    final next = change(_preferences);
    if (_isDisposed || next == _preferences) return;
    _changedThisSession = true;
    _use(next);
    try {
      await store?.save(next);
    } catch (_) {}
  }

  Future<void> updateDisplay(
    DisplayPreferences Function(DisplayPreferences current) change,
  ) => update((current) => current.copyWith(display: change(current.display)));

  Future<void> updateSound(
    SoundPreferences Function(SoundPreferences current) change,
  ) => update((current) => current.copyWith(sound: change(current.sound)));

  Future<void> updateTouch(
    TouchPreferences Function(TouchPreferences current) change,
  ) => update((current) => current.copyWith(touch: change(current.touch)));

  /// Replaces every preference with [restored], as when a backup is
  /// imported. Unlike a single change, this is saved first and applied only
  /// once saved: if saving fails it throws and nothing changes, in memory or
  /// in storage.
  Future<void> replaceWith(Preferences restored) async {
    if (_isDisposed) throw StateError('Preferences are disposed.');
    await store?.save(restored);
    _changedThisSession = true;
    _use(restored);
  }

  /// Forgets every saved preference and goes back to the standard ones.
  Future<void> erase() async {
    await store?.erase();
    _changedThisSession = true;
    _use(Preferences.standard);
  }

  void _use(Preferences preferences) {
    if (_isDisposed || preferences == _preferences) return;
    _preferences = preferences;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
