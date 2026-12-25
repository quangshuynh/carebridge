// What connects the parts: what a backup leaves out, which recent choices are
// forgotten with a board, and erasing everything.
import 'package:carebridge/application/care_bridge.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_page.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:carebridge/services/care_bridge_services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backup_files.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_media_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_recent_choices_store.dart';
import '../support/fake_settings_code_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';

class _Preferences extends FakePreferencesStore {
  _Preferences(super.saved);
  Object? eraseError;

  @override
  Future<void> erase() async {
    if (eraseError != null) throw eraseError!;
    await super.erase();
  }
}

class _Media extends FakeMediaStore {
  _Media(super.files);
  Object? deleteError;

  @override
  Future<void> keepOnly(Set<MediaRef> used, {DateTime? olderThan}) async {
    if (deleteError != null) throw deleteError!;
    await super.keepOnly(used, olderThan: olderThan);
  }
}

class _RecentChoices extends FakeRecentChoicesStore {
  _RecentChoices(super.saved);
  Object? eraseError;

  @override
  Future<void> erase() async {
    if (eraseError != null) throw eraseError!;
    await super.erase();
  }
}

void main() {
  late FakeBoardLibraryStore boards;
  late _Preferences preferences;
  late FakeSettingsCodeStore code;
  late _Media media;
  late _RecentChoices recent;
  late FakeBackupFiles backups;
  late CareBridge app;

  Future<void> start(
    BoardLibrary library, [
    Map<String, List<String>> recentIds = const {},
  ]) async {
    boards = FakeBoardLibraryStore(library);
    preferences = _Preferences(
      const Preferences(
        display: DisplayPreferences(highContrast: true),
        menuLanguage: MenuLanguage.vietnamese,
      ),
    );
    code = FakeSettingsCodeStore('1234');
    media = _Media([
      (MediaKind.photo, samplePhotoBytes),
      (MediaKind.recording, sampleRecordingBytes),
    ]);
    recent = _RecentChoices(recentIds);
    backups = FakeBackupFiles();
    app = CareBridge(
      CareBridgeServices(
        speech: FakeSpeechService(),
        boards: boards,
        preferences: preferences,
        settingsCode: code,
        media: media,
        recentChoices: recent,
        backupFiles: backups,
      ),
    );
    addTearDown(app.dispose);
    await app.load();
  }

  test('everything saved is read at startup, the code too', () async {
    await start(fullLibrary());
    expect(app.board.board.id, 'board-2');
    expect(app.preferences.preferences.display.highContrast, isTrue);
    expect(app.settingsCode.matches('4321'), isFalse);
  });

  test('a backup is the same with a code as without one', () async {
    await start(fullLibrary());
    expect(app.settingsCode.isOn, isTrue);
    await app.backup!.export();
    await app.settingsCode.turnOff();
    await app.backup!.export();
    final [withCode, without] = backups.savedFiles;
    expect(withCode, without);
  });

  group('recent choices', () {
    const showsRecent = BoardOptions(showsRecent: true);
    final library = BoardLibrary(
      activeId: 'board-1',
      boards: [
        for (final id in ['board-1', 'board-2'])
          boardOf(
            [
              englishChoice('food'),
              englishChoice('drink'),
              englishChoice('custom-1'),
            ],
            id: id,
            options: showsRecent,
          ),
      ],
    );
    const saved = {
      'board-1': ['drink'],
      'board-2': ['food', 'custom-1'],
    };

    test('stay with a board while another one is used', () async {
      await start(library, saved);
      await app.library.change((library) => library.withActive('board-2'));
      await app.library.change((library) => library.withActive('board-1'));
      await pumpEventQueue();
      expect(recent.saved, saved);
    });

    test('are forgotten when they are turned off on any board', () async {
      for (final id in ['board-1', 'board-2']) {
        await start(library, saved);
        await app.library.edit(
          id,
          (board) => board.withOptions(const BoardOptions()),
        );
        await pumpEventQueue();
        expect(recent.saved.keys, isNot(contains(id)));
        expect(recent.saved, hasLength(1));
      }
    });

    test('are forgotten with a deleted board, whose id a new one may '
        'get', () async {
      await start(library, saved);
      await app.library.change((library) => library.withRemoved('board-2'));
      await pumpEventQueue();
      expect(recent.saved, {
        'board-1': ['drink'],
      });
    });

    test('are forgotten when a replaced board no longer shows them', () async {
      await start(library.withActive('board-2'), saved);
      await app.library.startOver();
      await pumpEventQueue();
      expect(recent.saved, isEmpty);
    });

    test('forget a choice deleted from a board that is not in use', () async {
      await start(library, saved);
      await app.library.edit(
        'board-2',
        (board) => board.withRemoved('custom-1'),
      );
      await pumpEventQueue();
      expect(recent.saved['board-2'], ['food']);
    });

    test('forget a choice whose id an import gave to another', () async {
      final other = BoardLibrary(
        activeId: 'board-2',
        boards: [
          for (final board in library.boards)
            boardOf(
              [
                englishChoice('food'),
                englishChoice('drink'),
                englishChoice('custom-1', label: 'Hospital'),
              ],
              id: board.id,
              options: showsRecent,
            ),
        ],
      );
      // Whichever board is in use before and after.
      for (final before in ['board-1', 'board-2']) {
        await start(library.withActive(before), saved);
        await app.library.change((_) => other);
        await pumpEventQueue();
        expect(recent.saved, {
          'board-1': ['drink'],
          'board-2': ['food'],
        });
        app.board.openPage(BoardPage.recent);
        expect([for (final choice in app.board.slots) choice!.id], ['food']);
      }
    });

    test('that cannot be forgotten never stop a change', () async {
      await start(library, saved);
      recent.error = StateError('io');
      final result = await app.library.change(
        (library) => library.withRemoved('board-2'),
      );
      await pumpEventQueue();
      expect(result.isSaved, isTrue);
      expect(app.library.library.boards, hasLength(1));
    });
  });

  group('photographs and recordings', () {
    /// CareBridge opened again with everything it saved.
    Future<void> openAgain() async {
      final next = CareBridge(app.services);
      addTearDown(next.dispose);
      await next.load();
      await pumpEventQueue();
    }

    test('stay as long as a board or an earlier version uses them', () async {
      await start(fullLibrary());
      await pumpEventQueue();
      expect(media.files, hasLength(2));

      await app.library.startOver();
      expect(boards.saved!.media, isEmpty);
      await openAgain();
      expect(media.files, hasLength(2), reason: 'the version still has them');

      boards.kept.clear();
      expect(media.files, hasLength(2), reason: 'undoing may need them');
      await openAgain();
      expect(media.files, isEmpty);
    });

    test('stay when it is not certain what is in use', () async {
      await start(fullLibrary());
      boards
        ..savedText = null
        ..mediaError = StateError('io');
      await openAgain();
      expect(media.files, hasLength(2));

      boards
        ..mediaError = null
        ..condition = LibraryCondition.unreadable;
      await openAgain();
      expect(media.files, hasLength(2));
    });

    test('that cannot be deleted never keep CareBridge from opening', () async {
      await start(fullLibrary());
      media.deleteError = StateError('io');
      await openAgain();
      expect(media.files, hasLength(2));
    });
  });

  group('erasing everything', () {
    const recentIds = {
      'board-1': ['rest'],
      'board-2': ['drink'],
    };

    void expectAsOnTheFirstDay() {
      expect(app.library.library, ReadyMadeBoards.originalLibrary());
      expect(app.library.canUndo, isFalse);
      expect(app.board.board, ReadyMadeBoards.originalLibrary().active);
      expect(app.board.message, isNull);
      expect(app.board.sessionEvents, isEmpty);
      expect(app.preferences.preferences, Preferences.standard);
      expect(app.settingsCode.isOn, isFalse);
    }

    test('deletes every store and starts again as on the first day', () async {
      await start(fullLibrary(), recentIds);
      await app.library.edit('board-2', (board) => board.withName('Other'));
      await app.board.activate(app.board.board.byId('drink')!);
      expect(boards.kept, isNotEmpty);

      expect(await app.eraseEverything(), isTrue);
      await pumpEventQueue();
      expectAsOnTheFirstDay();
      expect(boards.savedText, isNull);
      expect(boards.kept, isEmpty);
      expect(preferences.saved, isNull);
      expect(code.saved, isNull);
      expect(media.files, isEmpty);
      expect(recent.saved, isEmpty);
    });

    test('forgets the choices of this session too', () async {
      await start(ReadyMadeBoards.originalLibrary());
      await app.board.activate(app.board.board.byId('food')!);
      await app.eraseEverything();
      expect(app.board.message, isNull);
      await app.library.edit(
        'board-1',
        (board) => board.withOptions(const BoardOptions(showsRecent: true)),
      );
      await pumpEventQueue();
      app.board.openPage(BoardPage.recent);
      expect(app.board.slots, isEmpty);
    });

    test('goes on when one store fails, and says that something is '
        'left', () async {
      final failures = <String, void Function(Object? error)>{
        'boards': (error) => boards.eraseError = error,
        'preferences': (error) => preferences.eraseError = error,
        'code': (error) => code.eraseError = error,
        'media': (error) => media.deleteError = error,
        'recent': (error) => recent.eraseError = error,
      };
      for (final MapEntry(key: failing, value: fail) in failures.entries) {
        await start(fullLibrary(), recentIds);
        fail(StateError('disk'));
        expect(await app.eraseEverything(), isFalse, reason: failing);
        await pumpEventQueue();
        expect(
          {
            'boards': boards.savedText != null,
            'preferences': preferences.saved != null,
            'code': code.saved != null,
            'media': media.files.isNotEmpty,
          },
          {
            for (final name in ['boards', 'preferences', 'code', 'media'])
              name: name == failing,
          },
          reason: failing,
        );
        // What is left is still shown as it is, not hidden.
        expect(app.library.library == fullLibrary(), failing == 'boards');
        expect(app.settingsCode.isOn, failing == 'code');

        fail(null);
        expect(await app.eraseEverything(), isTrue, reason: failing);
        expectAsOnTheFirstDay();
      }
    });

    test('without any store starts again all the same', () async {
      app = CareBridge(CareBridgeServices(speech: FakeSpeechService()));
      addTearDown(app.dispose);
      await app.load();
      await app.library.edit('board-1', (board) => board.withName('Other'));
      expect(await app.eraseEverything(), isTrue);
      expectAsOnTheFirstDay();
    });
  });
}
