import 'dart:async';

import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/services/preferences_store.dart';

class FakePreferencesStore implements PreferencesStore {
  FakePreferencesStore([this.saved]);
  Preferences? saved;
  int saveCount = 0;
  Object? loadError;
  Object? saveError;
  Completer<void>? pendingLoad;

  @override
  Future<Preferences?> load() async {
    await pendingLoad?.future;
    if (loadError != null) throw loadError!;
    return saved;
  }

  @override
  Future<void> save(Preferences preferences) async {
    if (saveError != null) throw saveError!;
    saveCount++;
    saved = preferences;
  }

  @override
  Future<void> erase() async => saved = null;
}
