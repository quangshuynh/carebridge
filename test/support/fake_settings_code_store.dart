import 'dart:async';

import 'package:carebridge/domain/settings_code.dart';
import 'package:carebridge/services/settings_code_store.dart';

class FakeSettingsCodeStore implements SettingsCodeStore {
  FakeSettingsCodeStore([String? digits])
    : saved = digits == null ? null : SettingsCode.of(digits);
  SettingsCode? saved;
  Object? loadError;
  Object? saveError;
  Object? eraseError;
  Completer<void>? pendingLoad;
  Completer<void>? pendingSave;

  @override
  Future<SettingsCode?> load() async {
    final read = saved;
    await pendingLoad?.future;
    if (loadError != null) throw loadError!;
    return read;
  }

  @override
  Future<void> save(SettingsCode code) async {
    await pendingSave?.future;
    if (saveError != null) throw saveError!;
    saved = code;
  }

  @override
  Future<void> erase() async {
    if (eraseError != null) throw eraseError!;
    saved = null;
  }
}
