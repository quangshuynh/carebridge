import 'package:flutter/foundation.dart';

import '../domain/preferences/preferences.dart';
import '../services/preferences_store.dart';

/// Owns the display, sound, and touch preferences. The board never waits for
/// storage: it starts with the standard preferences and switches once saved
/// ones are read. A change that cannot be saved is used all the same, until
/// the app closes.
class PreferencesController extends ChangeNotifier {
  PreferencesController({this.store});

  /// Null keeps preferences in memory only.
  final PreferencesStore? store;
  Preferences _preferences = Preferences.standard;
  bool _isSaved = true;
  bool _isDisposed = false;

  /// While the saved preferences are being read: the changes made meanwhile,
  /// to be made again on what was saved. Null at any other time, and once
  /// everything is replaced.
  List<Preferences Function(Preferences current)>? _early;

  Preferences get preferences => _preferences;

  /// False once a change could not be saved, until one can. It is then lost
  /// when the app closes.
  bool get isSaved => _isSaved;

  /// Reads saved preferences once at startup. A change made before the read
  /// finishes is newer, so it is kept; all others are as saved.
  Future<void> load() async {
    _early = [];
    Preferences? saved;
    try {
      saved = await store?.load();
    } catch (_) {
      // Unreadable storage leaves the standard preferences in place.
    }
    final early = _early;
    _early = null;
    if (early == null) return;
    _use(
      early.fold(saved ?? Preferences.standard, (now, change) => change(now)),
    );
    if (early.isNotEmpty) await save();
  }

  /// Changes some preferences at once; saving never delays or undoes it. One
  /// that could not be saved can be made again to try once more.
  Future<void> update(Preferences Function(Preferences current) change) async {
    final next = change(_preferences);
    if (_isDisposed || (next == _preferences && _isSaved)) return;
    _use(next);
    // Saved before the earlier ones are read, it would replace them all.
    if (_early case final early?) {
      early.add(change);
    } else {
      await save();
    }
  }

  /// Saves the preferences in use, and says with [isSaved] whether it could.
  Future<void> save() async {
    if (_isDisposed) return;
    try {
      await persist(_preferences);
    } catch (_) {
      _noteSaved(false);
    }
  }

  void _noteSaved(bool isSaved) {
    if (_isDisposed || isSaved == _isSaved) return;
    _isSaved = isSaved;
    notifyListeners();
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

  /// Replaces every preference. Unlike a single change, this is saved first
  /// and applied only once saved: if saving fails it throws and nothing
  /// changes, in memory or in storage.
  Future<void> replaceWith(Preferences preferences) async {
    await persist(preferences);
    adopt(preferences);
  }

  /// Saves [preferences] without using them yet, for a change that has to
  /// save something else too. Throws when it cannot.
  Future<void> persist(Preferences preferences) async {
    if (_isDisposed) throw StateError('Preferences are disposed.');
    await store?.save(preferences);
    _noteSaved(true);
  }

  /// Uses [preferences], already saved with [persist].
  void adopt(Preferences preferences) {
    _early = null;
    _use(preferences);
  }

  /// Forgets every saved preference and goes back to the standard ones.
  Future<void> erase() async {
    await store?.erase();
    adopt(Preferences.standard);
    _noteSaved(true);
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
