// The example on the documentation page is one CareBridge really accepts.
import 'dart:convert';
import 'dart:io';

import 'package:carebridge/domain/backup/backup_format.dart';
import 'package:carebridge/domain/board/board_json.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/preferences/preferences_json.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the documented backup is valid and written the same way', () {
    final page = File('docs/backup.md').readAsStringSync();
    final example = RegExp(
      r'```json\r?\n(.*?)```',
      dotAll: true,
    ).firstMatch(page)![1]!;
    final backup = jsonDecode(example) as Map<String, Object?>;
    expect(backup.keys, ['format', 'schemaVersion', 'settings', 'library']);
    expect(backup['format'], BackupFormat.formatId);
    expect(backup['schemaVersion'], BackupFormat.schemaVersion);

    final preferences = PreferencesJson.decode(backup['settings']);
    expect(preferences, Preferences.standard);
    expect(
      jsonEncode(PreferencesJson.encode(preferences)),
      jsonEncode(backup['settings']),
    );
    final library = BoardJson.decodeLibrary(backup['library']);
    expect(
      jsonEncode(BoardJson.encodeLibrary(library)),
      jsonEncode(backup['library']),
    );
  });
}
