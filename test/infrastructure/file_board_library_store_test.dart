import 'dart:convert';
import 'dart:io';

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/infrastructure/file_board_library_store.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sample_boards.dart';
import '../support/temporary_folder.dart';

void main() {
  late Directory folder;
  late File saved;
  final small = libraryOf([englishChoice('a')]);
  final other = libraryOf([englishChoice('b')]);
  final now = DateTime.utc(2026, 12, 22, 9, 30);

  FileBoardLibraryStore store({
    Future<BoardLibrary?> Function()? earlierBoard,
    Future<void> Function()? eraseEarlierBoard,
  }) => FileBoardLibraryStore(
    folder: () async => folder,
    earlierBoard: earlierBoard,
    eraseEarlierBoard: eraseEarlierBoard,
  );

  Future<void> keep(BoardLibrary library, int minute) => store().keepVersion(
    library,
    reason: VersionReason.changes,
    at: now.add(Duration(minutes: minute)),
  );

  setUp(() async {
    folder = Directory('${(await temporaryFolder()).path}/carebridge');
    saved = File('${folder.path}/boards.json');
  });

  test('has nothing before the first save', () async {
    final result = await store().load();
    expect(result.library, isNull);
    expect(result.condition, LibraryCondition.fine);
    expect(folder.existsSync(), isFalse, reason: 'reading writes nothing');
  });

  test('reads back exactly what was saved', () async {
    await store().save(fullLibrary());
    final result = await store().load();
    expect(result.library, fullLibrary());
    expect(result.condition, LibraryCondition.fine);
    expect(folder.listSync(), hasLength(1), reason: 'no draft is left');
  });

  test('uses an earlier board only until something is saved', () async {
    var reads = 0;
    Future<BoardLibrary?> earlier() async {
      reads++;
      return other;
    }

    final upgrading = store(earlierBoard: earlier);
    expect((await upgrading.load()).library, other);
    expect(folder.existsSync(), isFalse, reason: 'nothing is copied over yet');
    await upgrading.save(small);
    expect((await upgrading.load()).library, small);
    expect(reads, 1);
  });

  test('ignores a save that was interrupted', () async {
    await store().save(small);
    await File('${saved.path}.new').writeAsString('{"format":"carebri');
    expect((await store().load()).library, small);
    await store().save(other);
    expect((await store().load()).library, other);
  });

  group('saving something else alongside', () {
    test('happens when only replacing the boards is left to do', () async {
      await store().save(small);
      await store().save(
        other,
        alongside: () async {
          expect((await store().load()).library, small);
          expect(File('${saved.path}.new').existsSync(), isTrue);
        },
      );
      expect((await store().load()).library, other);
    });

    test('keeps the saved boards when it fails', () async {
      await store().save(small);
      await expectLater(
        store().save(other, alongside: () async => throw StateError('full')),
        throwsStateError,
      );
      expect((await store().load()).library, small);
    });

    test('does not happen when the boards cannot be written', () async {
      await store().save(small);
      await Directory('${saved.path}.new').create();
      var wasCalled = false;
      await expectLater(
        store().save(other, alongside: () async => wasCalled = true),
        throwsA(isA<FileSystemException>()),
      );
      expect(wasCalled, isFalse);
    });
  });

  test('refuses to save a board that breaks a rule', () async {
    await store().save(small);
    final broken = BoardLibrary(boards: [boardOf([])], activeId: 'board-1');
    await expectLater(store().save(broken), throwsA(isA<BoardException>()));
    await expectLater(keep(broken, 1), throwsA(isA<BoardException>()));
    expect((await store().load()).library, small);
    expect(await store().versions(), isEmpty);
  });

  test('a failed save leaves the saved boards alone', () async {
    await store().save(small);
    // A folder where the draft belongs makes writing it fail.
    await Directory('${saved.path}.new').create();
    await expectLater(store().save(other), throwsA(isA<FileSystemException>()));
    expect((await store().load()).library, small);
  });

  group('damaged boards', () {
    Future<void> damage() async {
      await saved.parent.create(recursive: true);
      await saved.writeAsString('{"format":"carebridge.boards","sch');
    }

    test('are replaced by the newest version that can be read', () async {
      await keep(small, 1);
      await keep(other, 2);
      await keep(small, 3);
      final newest = Directory('${folder.path}/versions')
          .listSync()
          .cast<File>()
          .reduce((a, b) => a.path.compareTo(b.path) > 0 ? a : b);
      await newest.writeAsString('damaged too');
      await damage();
      final result = await store().load();
      expect(result.library, other);
      expect(result.condition, LibraryCondition.recovered);
    });

    test('fall back to an earlier board, then to nothing', () async {
      await damage();
      final earlier = await store(earlierBoard: () async => other).load();
      expect(earlier.library, other);
      expect(earlier.condition, LibraryCondition.recovered);

      for (final none in [
        store(),
        store(earlierBoard: () => Future.error(Exception('unreadable'))),
      ]) {
        final result = await none.load();
        expect(result.library, isNull);
        expect(result.condition, LibraryCondition.unreadable);
      }
    });

    test('are still known to be damaged after a save that failed', () async {
      await keep(other, 1);
      await damage();
      await Directory('${saved.path}.new').create();
      await expectLater(
        store().save(small),
        throwsA(isA<FileSystemException>()),
      );
      // From before the update, and long out of date.
      final result = await store(earlierBoard: () async => small).load();
      expect(result.library, other);
      expect(result.condition, LibraryCondition.recovered);
    });

    test('are kept aside, not lost, by the next save', () async {
      await damage();
      final text = await saved.readAsString();
      await store().save(small);
      expect((await store().load()).library, small);
      expect(
        await File('${folder.path}/boards-unreadable.json').readAsString(),
        text,
      );
      await store().save(other);
      expect(
        await File('${folder.path}/boards-unreadable.json').readAsString(),
        text,
        reason: 'a later save must not replace what was kept',
      );
    });

    test('include boards from a newer CareBridge', () async {
      await store().save(small);
      final json =
          jsonDecode(await saved.readAsString()) as Map<String, Object?>;
      for (final (what, value) in [('schemaVersion', 2), ('unknown', true)]) {
        await saved.writeAsString(jsonEncode({...json, what: value}));
        final result = await store().load();
        expect(result.library, isNull, reason: what);
        expect(result.condition, LibraryCondition.unreadable, reason: what);
      }
    });
  });

  group('earlier versions', () {
    test('are listed newest first with why and when they were kept', () async {
      await keep(small, 1);
      await store().keepVersion(
        other,
        reason: VersionReason.import,
        at: now.add(const Duration(minutes: 2)),
      );
      final versions = await store().versions();
      expect(versions.map((version) => version.library), [other, small]);
      expect(versions.first.reason, VersionReason.import);
      expect(versions.first.savedAt, now.add(const Duration(minutes: 2)));
    });

    test('keep only the newest', () async {
      const extra = 3;
      for (var i = 0; i < FileBoardLibraryStore.maxVersions + extra; i++) {
        await keep(small, i);
      }
      final versions = await store().versions();
      expect(versions, hasLength(FileBoardLibraryStore.maxVersions));
      expect(versions.last.savedAt, now.add(const Duration(minutes: extra)));
    });

    test('stay in order, with the time that was shown, when the clock was '
        'set back', () async {
      for (var i = 1; i <= FileBoardLibraryStore.maxVersions; i++) {
        await keep(small, i);
      }
      final earlier = DateTime.utc(2015);
      await store().keepVersion(
        other,
        reason: VersionReason.reset,
        at: earlier,
      );
      final versions = await store().versions();
      expect(versions, hasLength(FileBoardLibraryStore.maxVersions));
      expect(versions.first.library, other);
      expect(versions.first.savedAt, earlier);
      expect(versions.last.savedAt, now.add(const Duration(minutes: 2)));

      await saved.writeAsString('damaged');
      expect((await store().load()).library, other);
    });

    test('ignore files that are not versions', () async {
      await keep(small, 1);
      await File('${folder.path}/versions/notes.txt').writeAsString('hello');
      expect(await store().versions(), hasLength(1));
      // It comes last in the order of names.
      await keep(other, 2);
      expect((await store().versions()).first.library, other);
    });
  });

  test('erasing leaves nothing behind', () async {
    await store().save(small);
    await keep(small, 1);
    await store().erase();
    expect((await store().load()).library, isNull);
    expect(await store().versions(), isEmpty);
    expect(folder.listSync(), isEmpty);
  });

  test('erasing takes the earlier board with it, which would come back '
      'otherwise', () async {
    BoardLibrary? earlier = other;
    final upgraded = store(
      earlierBoard: () async => earlier,
      eraseEarlierBoard: () async => earlier = null,
    );
    await upgraded.save(small);
    await upgraded.erase();
    expect((await upgraded.load()).library, isNull);
  });

  test('when the earlier board cannot be erased, nothing is, so the boards '
      'shown are still the saved ones', () async {
    final upgraded = store(
      earlierBoard: () async => other,
      eraseEarlierBoard: () async => throw StateError('storage'),
    );
    await upgraded.save(small);
    await expectLater(upgraded.erase(), throwsStateError);
    expect((await upgraded.load()).library, small);
  });

  group('names the photographs and recordings in use', () {
    BoardLibrary withPhoto(MediaRef photo) => libraryOf([
      englishChoice('a', picture: PhotoPicture(photo, showsWhole: false)),
    ]);
    MediaRef photo(int number) => MediaRef.of(MediaKind.photo, [number]);

    test('by the boards and by every earlier version', () async {
      expect(await store().mediaInUse(), isEmpty);
      expect(folder.existsSync(), isFalse, reason: 'reading writes nothing');
      await store().save(fullLibrary());
      await keep(withPhoto(photo(1)), 1);
      await keep(withPhoto(photo(2)), 2);
      expect(await store().mediaInUse(), {
        samplePhoto,
        sampleRecording,
        photo(1),
        photo(2),
      });
    });

    test('by boards and versions that cannot be read', () async {
      await store().save(withPhoto(photo(1)));
      await keep(withPhoto(photo(2)), 1);
      for (final file in [
        saved,
        ...Directory('${folder.path}/versions').listSync().cast<File>(),
      ]) {
        final text = await file.readAsString();
        await file.writeAsString(text.substring(0, text.length - 5));
      }
      expect((await store().load()).condition, LibraryCondition.unreadable);
      expect(await store().mediaInUse(), {photo(1), photo(2)});
      // The first save after that puts a copy of the damaged boards aside.
      await store().save(small);
      expect(await store().mediaInUse(), {photo(1), photo(2)});
    });
  });
}
