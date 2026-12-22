import 'dart:io';

import 'package:carebridge/infrastructure/file_recent_choices_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/temporary_folder.dart';

void main() {
  late Directory folder;
  setUp(() async => folder = await temporaryFolder());
  FileRecentChoicesStore store() =>
      FileRecentChoicesStore(folder: () async => folder);
  File file() => File('${folder.path}/recent.json');

  test('each board keeps its own recent choices across a restart', () async {
    await store().save('board-1', ['food', 'drink']);
    await store().save('board-2', ['music']);
    expect(await store().load('board-1'), ['food', 'drink']);
    expect(await store().load('board-2'), ['music']);
    expect(await store().load('board-3'), isEmpty);
  });

  test('saves made at once all count, and the last one wins', () async {
    final recent = store();
    await Future.wait([
      recent.save('board-1', ['food']),
      recent.save('board-2', ['music']),
      recent.save('board-1', ['drink', 'food']),
    ]);
    expect(await recent.load('board-1'), ['drink', 'food']);
    expect(await recent.load('board-2'), ['music']);
  });

  test('saving none forgets a board, and erasing forgets them all', () async {
    final recent = store();
    await recent.save('board-1', ['food']);
    await recent.save('board-2', ['music']);
    await recent.save('board-1', []);
    expect(await recent.load('board-1'), isEmpty);
    expect(file().readAsStringSync(), isNot(contains('board-1')));
    await recent.erase();
    expect(await recent.load('board-2'), isEmpty);
    expect(file().existsSync(), isFalse);
    await recent.erase();
  });

  test('erasing also deletes a save that was interrupted', () async {
    await store().save('board-1', ['food']);
    final interrupted = File('${file().path}.new')
      ..writeAsStringSync('{"board-1": ["drink"');
    await store().erase();
    expect(interrupted.existsSync(), isFalse);
    expect(file().existsSync(), isFalse);
  });

  test('a damaged file counts as nothing and is replaced', () async {
    for (final damaged in ['', '{"board-1": ["fo', '[1]', '{"board-1": 3}']) {
      file()
        ..createSync(recursive: true)
        ..writeAsStringSync(damaged);
      expect(await store().load('board-1'), isEmpty, reason: damaged);
    }
    await store().save('board-1', ['food']);
    expect(await store().load('board-1'), ['food']);
  });

  test('a save after one that failed still works', () async {
    var isMissing = true;
    final recent = FileRecentChoicesStore(
      folder: () async =>
          isMissing ? throw const FileSystemException('no storage') : folder,
    );
    await expectLater(
      recent.save('board-1', ['food']),
      throwsA(isA<FileSystemException>()),
    );
    isMissing = false;
    await recent.save('board-1', ['food']);
    expect(await recent.load('board-1'), ['food']);
  });
}
