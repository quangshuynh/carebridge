// What connects the parts: what a backup leaves out, and which recent choices
// are forgotten with a board.
import 'package:carebridge/application/care_bridge.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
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

void main() {
  late FakeBoardLibraryStore boards;
  late FakePreferencesStore preferences;
  late FakeSettingsCodeStore code;
  late FakeMediaStore media;
  late FakeRecentChoicesStore recent;
  late FakeBackupFiles backups;
  late CareBridge app;

  Future<void> start(
    BoardLibrary library, [
    Map<String, List<String>> recentIds = const {},
  ]) async {
    boards = FakeBoardLibraryStore(library);
    preferences = FakePreferencesStore(
      const Preferences(
        display: DisplayPreferences(highContrast: true),
        menuLanguage: MenuLanguage.vietnamese,
      ),
    );
    code = FakeSettingsCodeStore('1234');
    media = FakeMediaStore([
      (MediaKind.photo, samplePhotoBytes),
      (MediaKind.recording, sampleRecordingBytes),
    ]);
    recent = FakeRecentChoicesStore(recentIds);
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
}
