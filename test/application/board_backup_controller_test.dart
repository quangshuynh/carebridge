// Export and import (issues #8 and #13): export never changes anything, and
// an import changes things only when valid, confirmed, and saved.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:carebridge/application/board_backup_controller.dart';
import 'package:carebridge/application/board_library_controller.dart';
import 'package:carebridge/application/preferences_controller.dart';
import 'package:carebridge/domain/backup/backup.dart';
import 'package:carebridge/domain/backup/backup_format.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backup_files.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_media_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/sample_boards.dart';
import '../support/temporary_folder.dart';

/// Settings that all differ from the standard ones.
const _changed = Preferences(
  display: DisplayPreferences(highContrast: true, wordSize: WordSize.largest),
  sound: SoundPreferences(volume: SpeechVolume.quiet, vibrates: false),
  touch: TouchPreferences(hold: HoldTime.medium),
  menuLanguage: MenuLanguage.vietnamese,
);
const _onlyWords = Preferences(
  display: DisplayPreferences(wordSize: WordSize.large),
);

final _original = ReadyMadeBoards.originalLibrary();

FakeMediaStore _fullMedia() => FakeMediaStore([
  (MediaKind.photo, samplePhotoBytes),
  (MediaKind.recording, sampleRecordingBytes),
]);

Uint8List _backupOf(
  Preferences preferences, [
  BoardLibrary? library,
  Map<MediaRef, Uint8List>? media,
]) => BackupFormat.encode(
  Backup(
    preferences: preferences,
    library: library ?? _original,
    media: media ?? const {},
  ),
);

Uint8List _json(Map<String, Object?> fields) =>
    utf8.encode(jsonEncode({'format': 'carebridge.board-backup', ...fields}));

/// One device: what it has saved, and the app running on it.
class _Device {
  _Device({
    Preferences? preferences,
    BoardLibrary? library,
    FakeMediaStore? media,
  }) : preferencesStore = FakePreferencesStore(preferences),
       boardStore = FakeBoardLibraryStore(library),
       media = media ?? FakeMediaStore();
  final FakePreferencesStore preferencesStore;
  final FakeBoardLibraryStore boardStore;
  final FakeMediaStore media;
  final files = FakeBackupFiles();
  late final preferences = PreferencesController(store: preferencesStore);
  late final library = BoardLibraryController(
    preferences: preferences,
    store: boardStore,
    now: () => DateTime(2026, 11, 3, 9),
  );
  late final backup = BoardBackupController(
    files: files,
    library: library,
    media: media,
    now: () => DateTime(2026, 11, 3, 9),
  );

  /// Everything that was on screen since the start.
  final shown = <(Preferences, BoardLibrary)>[];

  Future<_Device> start() async {
    await Future.wait([preferences.load(), library.load()]);
    void look() => shown.add((preferences.preferences, library.library));
    look();
    preferences.addListener(look);
    library.addListener(look);
    return this;
  }

  /// Chooses [bytes] as the file to import and confirms.
  Future<void> import(Uint8List bytes) async {
    files.fileToOpen = bytes;
    await backup.applyImport((await backup.chooseImport())!);
  }
}

void main() {
  late _Device device;

  /// Everything must be as it was: in memory, in storage, and to listeners.
  void expectUnchanged(Preferences preferences, BoardLibrary library) {
    expect(device.preferences.preferences, preferences);
    expect(device.library.library, library);
    expect(device.preferencesStore.saveCount, 0);
    expect(device.boardStore.saveCount, 0);
    expect(device.shown.toSet(), {(preferences, library)});
  }

  group('export', () {
    setUp(
      () async => device = await _Device(
        preferences: _changed,
        library: fullLibrary(),
        media: _fullMedia(),
      ).start(),
    );

    test('saves everything and changes nothing', () async {
      expect(await device.backup.export(), isTrue);

      expect(device.backup.outcome, BackupOutcome.exported);
      expect(device.backup.leftOut, 0);
      expect(device.files.savedNames, ['carebridge-backup-2026-11-03.zip']);
      final saved = BackupFormat.decode(device.files.savedFiles.single);
      expect(saved.preferences, _changed);
      expect(saved.library, fullLibrary());
      expect(saved.media, {
        samplePhoto: samplePhotoBytes,
        sampleRecording: sampleRecordingBytes,
      });
      expectUnchanged(_changed, fullLibrary());
    });

    test('exporting twice produces identical files', () async {
      await device.backup.export();
      await device.backup.export();
      expect(device.files.savedFiles[0], device.files.savedFiles[1]);
    });

    test('a photograph or recording lost from the device is left out and '
        'counted, and everything else is still saved', () async {
      device.media.files.remove(samplePhoto);
      await device.backup.export();

      expect(device.backup.outcome, BackupOutcome.exported);
      expect(device.backup.leftOut, 1);
      final saved = BackupFormat.decode(device.files.savedFiles.single);
      final swim = saved.library!.active.byId('custom-1')!;
      expect(swim.picture, const NoPicture());
      expect(swim.media, [sampleRecording]);
      expect(saved.media.keys, [sampleRecording]);
      expectUnchanged(_changed, fullLibrary());
    });

    test('a file too large to write is reported', () async {
      final huge = Uint8List(BackupFormat.maxBytes);
      final photo = MediaRef.of(MediaKind.photo, huge);
      device = await _Device(
        library: libraryOf([
          englishChoice('huge', picture: PhotoPicture(photo)),
        ]),
        media: FakeMediaStore([(MediaKind.photo, huge)]),
      ).start();
      await device.backup.export();
      expect(device.backup.outcome, BackupOutcome.exportTooLarge);
      expect(device.files.saveCount, 0);
    });

    test('cancelling saves nothing and says so', () async {
      device.files.saveAccepted = false;
      await device.backup.export();
      expect(device.backup.outcome, BackupOutcome.exportCancelled);
      expect(device.files.savedFiles, isEmpty);
      expectUnchanged(_changed, fullLibrary());
    });

    test('an unavailable destination or write failure is reported', () async {
      device.files.saveError = const FileSystemException('Read-only');
      await device.backup.export();
      expect(device.backup.outcome, BackupOutcome.exportFailed);
      expect(device.backup.isBusy, isFalse);
      expectUnchanged(_changed, fullLibrary());
    });

    test('nothing is said of the last backup once another begins', () async {
      device.media.files.remove(samplePhoto);
      await device.backup.export();
      expect(device.backup.outcome, BackupOutcome.exported);
      expect(device.backup.leftOut, 1);

      final heard = <(BackupOutcome?, int)>[];
      device.backup.addListener(
        () => heard.add((device.backup.outcome, device.backup.leftOut)),
      );
      await device.backup.export();
      expect(heard, [(null, 0), (BackupOutcome.exported, 1)]);
    });

    test('a repeated request while saving is ignored', () async {
      device.files.pendingSave = Completer<void>();
      final first = device.backup.export();
      expect(device.backup.isBusy, isTrue);
      expect(await device.backup.export(), isFalse);
      expect(await device.backup.chooseImport(), isNull);
      device.files.pendingSave!.complete();
      expect(await first, isTrue);
      expect(device.files.saveCount, 1);
      expect(device.files.openCount, 0);
    });

    test('nothing is exported while the saved boards are still being '
        'read', () async {
      device = _Device(library: fullLibrary());
      device.boardStore.pendingLoad = Completer();
      final starting = device.start();
      expect(await device.backup.export(), isFalse);
      expect(device.files.saveCount, 0);
      device.boardStore.pendingLoad!.complete();
      await starting;
      device.media.files.addAll(_fullMedia().files);
      expect(await device.backup.export(), isTrue);
    });
  });

  group('import', () {
    final whole = _backupOf(_changed, fullLibrary(), _fullMedia().files);
    setUp(() async => device = await _Device(preferences: _onlyWords).start());

    test('a valid backup is offered, then replaces settings, boards, '
        'photographs, and recordings together once confirmed', () async {
      device.files.fileToOpen = _backupOf(
        _changed,
        fullLibrary(),
        _fullMedia().files,
      );
      final chosen = await device.backup.chooseImport();
      // Nothing changes until the caregiver confirms.
      expect(device.backup.isBusy, isTrue);
      expect(device.media.files, isEmpty);
      expectUnchanged(_onlyWords, _original);

      await device.backup.applyImport(chosen!);
      expect(device.backup.outcome, BackupOutcome.imported);
      expect(device.backup.isBusy, isFalse);
      expect(device.preferences.preferences, _changed);
      expect(device.preferencesStore.saved, _changed);
      expect(device.library.library, fullLibrary());
      expect(device.boardStore.saved, fullLibrary());
      expect(device.media.files, _fullMedia().files);
    });

    test('the boards it replaces are kept as an earlier version and can be '
        'brought back', () async {
      final before = libraryOf([englishChoice('home')]);
      device = await _Device(library: before).start();
      await device.import(_backupOf(_changed));

      final kept = device.boardStore.kept.single;
      expect(kept.reason, VersionReason.import);
      expect(kept.library, before);
    });

    test('all of it can be taken back', () async {
      final before = libraryOf([englishChoice('home')]);
      device = await _Device(preferences: _onlyWords, library: before).start();
      expect(device.backup.canUndoImport, isFalse);
      await device.import(whole);
      expect(device.backup.canUndoImport, isTrue);

      device.boardStore.saveError = StateError('disk full');
      await device.backup.undoImport();
      expect(device.backup.outcome, BackupOutcome.importUndoFailed);
      expect(device.preferences.preferences, _changed);
      expect(device.backup.canUndoImport, isTrue, reason: 'to try again');

      device.boardStore.saveError = null;
      await device.backup.undoImport();
      expect(device.backup.outcome, BackupOutcome.importUndone);
      expect(device.boardStore.saved, before);
      expect(device.preferences.preferences, _onlyWords);
      expect(device.preferencesStore.saved, _onlyWords);
      expect(device.backup.canUndoImport, isFalse);
    });

    test('can still be taken back after a look at the board and an '
        'export', () async {
      final before = libraryOf([englishChoice('home')]);
      device = await _Device(preferences: _onlyWords, library: before).start();
      await device.import(whole);
      device.backup.clearOutcome();
      expect(device.backup.canUndoImport, isTrue);
      await device.backup.export();
      expect(device.backup.canUndoImport, isTrue);

      await device.backup.undoImport();
      expect(device.backup.outcome, BackupOutcome.importUndone);
      expect(device.library.library, before);
      expect(device.preferences.preferences, _onlyWords);
      expect(device.backup.canUndoImport, isFalse);
    });

    test('is not offered to be taken back once the boards changed', () async {
      await device.import(whole);
      await device.library.edit('board-1', (board) => board.withName('Other'));
      expect(device.backup.canUndoImport, isFalse);
      await device.backup.undoImport();
      expect(device.library.library.byId('board-1')!.name, 'Other');
      expect(device.backup.outcome, BackupOutcome.imported);
    });

    test('declining the confirmation changes nothing', () async {
      device.files.fileToOpen = _backupOf(_changed, fullLibrary(), {
        ..._fullMedia().files,
      });
      await device.backup.chooseImport();
      device.backup.declineImport();
      expect(device.backup.outcome, BackupOutcome.importCancelled);
      expect(device.backup.isBusy, isFalse);
      expect(device.media.files, isEmpty);
      expectUnchanged(_onlyWords, _original);
    });

    test('cancelling the file picker changes nothing', () async {
      expect(await device.backup.chooseImport(), isNull);
      expect(device.backup.outcome, BackupOutcome.importCancelled);
      expectUnchanged(_onlyWords, _original);
    });

    test('a file that cannot be read changes nothing', () async {
      device.files.openError = const FileSystemException('Permission denied');
      expect(await device.backup.chooseImport(), isNull);
      expect(device.backup.outcome, BackupOutcome.importUnreadable);
      expectUnchanged(_onlyWords, _original);
    });

    final rejected = <String, (Uint8List, BackupProblem)>{
      'malformed JSON': (utf8.encode('{"format":'), BackupProblem.notBackup),
      'a future version': (
        _json({
          'schemaVersion': 4,
          'settings': {'highContrast': true},
        }),
        BackupProblem.newerVersion,
      ),
      'an invalid value': (
        _json({
          'schemaVersion': 1,
          'settings': {'highContrast': 'yes'},
        }),
        BackupProblem.invalidContent,
      ),
      'a file cut off partway': (
        Uint8List.sublistView(whole, 0, whole.length ~/ 2),
        BackupProblem.invalidContent,
      ),
      'an oversized file': (
        Uint8List(BackupFormat.maxBytes + 1),
        BackupProblem.tooLarge,
      ),
    };
    rejected.forEach((name, testCase) {
      final (bytes, problem) = testCase;
      test('$name is rejected and everything survives', () async {
        device.files.fileToOpen = bytes;
        expect(await device.backup.chooseImport(), isNull);
        expect(device.backup.outcome, BackupOutcome.importRejected);
        expect(device.backup.problem, problem);
        expect(device.backup.isBusy, isFalse);
        expect(device.media.files, isEmpty);
        expectUnchanged(_onlyWords, _original);
      });
    });

    test('a backup with duplicate choice ids is rejected', () async {
      final duplicated = [
        for (final id in ['food', 'food'])
          {
            'id': id,
            'label': 'Food',
            'phrase': 'Food, please.',
            'icon': 'food',
            'color': 'orange',
            'visible': true,
          },
      ];
      device.files.fileToOpen = _json({
        'schemaVersion': 2,
        'settings': {'highContrast': true},
        'board': {'choices': duplicated},
      });
      expect(await device.backup.chooseImport(), isNull);
      expect(device.backup.problem, BackupProblem.invalidContent);
      expectUnchanged(_onlyWords, _original);
    });

    test('if a photograph cannot be saved, nothing else is', () async {
      device.media.addError = const FileSystemException('disk full');
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);
      expectUnchanged(_onlyWords, _original);
    });

    test('if the boards cannot be saved, nothing changes', () async {
      device.boardStore.saveError = StateError('disk full');
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);
      expectUnchanged(_onlyWords, _original);
    });

    test('if what is replaced cannot be kept first, nothing is '
        'replaced', () async {
      device.boardStore.keepError = StateError('disk full');
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);
      expectUnchanged(_onlyWords, _original);
    });

    test('if the settings cannot be saved, the boards are not replaced '
        'either', () async {
      device.preferencesStore.saveError = StateError('disk full');
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);
      expectUnchanged(_onlyWords, _original);
    });

    test('if the boards cannot be replaced after all, the settings are saved '
        'back', () async {
      device.boardStore.replaceError = StateError('disk full');
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);
      expect(device.preferencesStore.saved, _onlyWords);
      expect(device.shown.toSet(), {(_onlyWords, _original)});
    });

    test('an import is not applied while saved boards are still being '
        'read', () async {
      device = _Device(library: libraryOf([englishChoice('home')]));
      device.boardStore.pendingLoad = Completer();
      final starting = device.start();
      await device.import(whole);
      expect(device.backup.outcome, BackupOutcome.importFailed);

      device.boardStore.pendingLoad!.complete();
      await starting;
      expect(device.library.active.byId('home'), isNotNull);
      expect(device.boardStore.saveCount, 0);
    });

    test('a later valid import still works after a rejected one', () async {
      device.files.fileToOpen = utf8.encode('not json');
      await device.backup.chooseImport();
      await device.import(whole);
      expect(device.preferences.preferences, _changed);
    });

    test('imported settings are kept when saved ones finish loading '
        'later', () async {
      device = _Device(preferences: _onlyWords);
      device.preferencesStore.pendingLoad = Completer();
      final starting = device.start();
      await Future<void>.delayed(Duration.zero);
      await device.import(whole);
      device.preferencesStore.pendingLoad!.complete();
      await starting;
      expect(device.preferences.preferences, _changed);
    });

    group('of an older backup', () {
      final version1 = _json({
        'schemaVersion': 1,
        'settings': {'highContrast': true},
      });

      test('without choices changes high contrast and leaves the boards and '
          'every newer setting alone', () async {
        final boards = fullLibrary();
        device = await _Device(
          preferences: _onlyWords,
          library: boards,
        ).start();
        await device.import(version1);
        expect(device.backup.outcome, BackupOutcome.importedWithoutChoices);
        expect(device.backup.canUndoImport, isFalse);
        expect(
          device.preferences.preferences,
          _onlyWords.copyWith(
            display: _onlyWords.display.copyWith(highContrast: true),
          ),
        );
        expect(device.library.library, boards);
        expect(device.boardStore.saveCount, 0);
      });

      test('without choices never offers to take back the import before '
          'it', () async {
        await device.import(whole);
        expect(device.backup.canUndoImport, isTrue);
        await device.import(version1);
        expect(device.backup.canUndoImport, isFalse);
      });

      test('with nothing set goes back to the default contrast', () async {
        device = await _Device(preferences: _changed).start();
        await device.import(_json({'schemaVersion': 1, 'settings': {}}));
        expect(device.preferences.preferences.display.highContrast, isFalse);
      });

      test('with choices replaces the boards by its one board', () async {
        device = await _Device(library: fullLibrary()).start();
        await device.import(
          File('test/fixtures/backups/version-2.json').readAsBytesSync(),
        );
        expect(device.backup.outcome, BackupOutcome.imported);
        expect(device.library.library.boards, hasLength(1));
        expect(device.boardStore.saved, device.library.library);
      });
    });
  });

  group('with real temporary files', () {
    late Directory directory;
    late TemporaryDirectoryBackupFiles diskFiles;

    setUp(() async {
      directory = await temporaryFolder();
      diskFiles = TemporaryDirectoryBackupFiles(directory);
    });

    BoardBackupController backupOn(_Device device) => BoardBackupController(
      files: diskFiles,
      library: device.library,
      media: device.media,
      now: () => DateTime(2026, 1, 2),
    );

    test('a backup exported on one device restores identically on '
        'another', () async {
      final source = await _Device(
        preferences: _changed,
        library: fullLibrary(),
        media: _fullMedia(),
      ).start();
      await backupOn(source).export();
      final exported = File(
        '${directory.path}/carebridge-backup-2026-01-02.zip',
      );
      expect(directory.listSync(), [isA<File>()]);

      final target = await _Device().start();
      diskFiles.chosen = exported;
      final restore = backupOn(target);
      await restore.applyImport((await restore.chooseImport())!);

      expect(restore.outcome, BackupOutcome.imported);
      expect(target.preferencesStore.saved, _changed);
      expect(target.boardStore.saved, fullLibrary());
      expect(target.media.files, source.media.files);

      // Exported again there, it is the same file, byte for byte.
      final first = await exported.readAsBytes();
      await restore.export();
      expect(await exported.readAsBytes(), first);
    });

    test('a failed write leaves no backup file behind', () async {
      final device = await _Device().start();
      diskFiles.failWrite = true;
      final backup = backupOn(device);
      await backup.export();
      expect(backup.outcome, BackupOutcome.exportFailed);
      expect(directory.listSync(), isEmpty);
    });

    test('a large backup, read and written beside the app, arrives '
        'whole', () async {
      final large = Uint8List.fromList(
        List.generate(1024 * 1024, (i) => (i * 31) % 256),
      );
      final photo = MediaRef.of(MediaKind.photo, large);
      final library = libraryOf([
        englishChoice('beach', picture: PhotoPicture(photo)),
      ]);
      final source = await _Device(
        library: library,
        media: FakeMediaStore([(MediaKind.photo, large)]),
      ).start();
      await backupOn(source).export();
      final target = await _Device().start();
      diskFiles.chosen = File(
        '${directory.path}/carebridge-backup-2026-01-02.zip',
      );
      final restore = backupOn(target);
      await restore.applyImport((await restore.chooseImport())!);
      expect(restore.outcome, BackupOutcome.imported);
      expect(target.boardStore.saved, library);
      expect(target.media.files[photo], large);
    });
  });
}
