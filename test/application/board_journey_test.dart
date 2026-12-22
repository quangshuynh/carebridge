// A family's boards through everything that happens to them, with the stores
// the app really uses: set up, closed and opened again, saved to a backup
// file, brought to another device, changed there, and brought back. Order,
// words, pictures, recordings, and what is hidden must never change on the
// way.
import 'dart:io';
import 'dart:typed_data';

import 'package:carebridge/application/board_backup_controller.dart';
import 'package:carebridge/application/care_bridge.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/domain/vocabulary/ready_made_choices.dart';
import 'package:carebridge/infrastructure/file_board_library_store.dart';
import 'package:carebridge/infrastructure/file_media_store.dart';
import 'package:carebridge/infrastructure/file_recent_choices_store.dart';
import 'package:carebridge/services/care_bridge_services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_backup_files.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';
import '../support/temporary_folder.dart';

/// One device with files of its own.
class _Device {
  _Device(this.folder);
  final Directory folder;
  final preferences = FakePreferencesStore();
  final backups = FakeBackupFiles();
  final speech = FakeSpeechService();
  late final media = FileMediaStore(folder: () async => folder);
  CareBridge? _open;
  CareBridge get app => _open!;

  static Future<_Device> start() async {
    final device = _Device(await temporaryFolder());
    await device.open();
    addTearDown(() => device.app.dispose());
    return device;
  }

  /// Opens CareBridge, closing it first when it is open.
  Future<void> open() async {
    _open?.dispose();
    _open = CareBridge(
      CareBridgeServices(
        speech: speech,
        boards: FileBoardLibraryStore(folder: () async => folder),
        preferences: preferences,
        recentChoices: FileRecentChoicesStore(folder: () async => folder),
        media: media,
        backupFiles: backups,
      ),
    );
    await app.load();
  }

  Future<void> edit(Board Function(Board board) change) async {
    final result = await app.library.edit(app.library.active.id, change);
    expect(result.isSaved, isTrue, reason: '${result.problem}');
  }

  Future<Uint8List> export() async {
    await app.backup!.export();
    expect(app.backup!.outcome, BackupOutcome.exported);
    expect(app.backup!.leftOut, 0);
    return backups.savedFiles.last;
  }

  Future<void> import(Uint8List file) async {
    backups.fileToOpen = file;
    await app.backup!.applyImport((await app.backup!.chooseImport())!);
    expect(app.backup!.outcome, BackupOutcome.imported);
  }
}

/// What a communicator finds on every page of [board], place by place.
Map<String, List<String>> _pagesOf(Board board) {
  final pages = <String, List<String>>{};
  void look(String name, List<BoardChoice?> slots) {
    pages[name] = [
      for (final choice in slots)
        choice == null
            ? 'empty'
            : [
                choice.id,
                for (final language in choice.languagesFor(
                  board.languages.shown,
                ))
                  choice.words[language]!.label,
                choice.picture,
                choice.colorId,
              ].join(' '),
    ];
    for (final choice in slots.nonNulls) {
      if (choice.opensFolder) {
        look('$name/${choice.id}', board.slotsIn(BoardPlace.folder(choice.id)));
      }
    }
  }

  look('home', board.slotsIn(BoardPlace.home));
  look('quick answers', board.slotsIn(BoardPlace.quickAnswers));
  return pages;
}

void main() {
  /// Sets up a board the way a caregiver would, one saved change at a time.
  Future<void> setUpBoards(_Device device) async {
    final photo = await device.media.add(MediaKind.photo, samplePhotoBytes);
    final recording = await device.media.add(
      MediaKind.recording,
      sampleRecordingBytes,
    );
    BoardChoice ready(String id) =>
        ReadyMadeChoices.byId(id).toChoice(VietnameseSelf.con);
    await device.edit(
      (board) => board.withLanguages(
        BoardLanguages(
          shown: const [BoardLanguage.vietnamese, BoardLanguage.english],
          spoken: const [BoardLanguage.vietnamese],
        ),
      ),
    );
    await device.edit(
      (board) => ReadyMadeChoices.withVietnameseSelf(board, VietnameseSelf.con),
    );
    await device.edit(
      (board) => board.withAdded(
        BoardPlace.home,
        ChoiceDraft(
          words: {
            BoardLanguage.english: const ChoiceWords(
              label: 'The pond',
              phrase: 'I want to see the ducks.',
            ),
            BoardLanguage.vietnamese: ChoiceWords(
              label: 'Hồ vịt',
              phrase: 'Con muốn coi vịt.',
              recording: recording,
            ),
          },
          picture: PhotoPicture(photo, showsWhole: true),
          colorId: 'teal',
        ),
      ),
    );
    await device.edit((board) => board.withFolder('drink', opens: true));
    for (final id in ['water', 'milk', 'tea']) {
      await device.edit(
        (board) => board.withInserted(BoardPlace.folder('drink'), ready(id)),
      );
    }
    for (final id in ['yes', 'no', 'stop']) {
      await device.edit(
        (board) => board.withInserted(BoardPlace.quickAnswers, ready(id)),
      );
    }
    await device.edit((board) => board.withMoved('help', -3));
    await device.edit((board) => board.withMoved('tea', -2));
    await device.edit((board) => board.withVisibility('rest', visible: false));
    await device.edit((board) => board.withVisibility('milk', visible: false));
    await device.edit((board) => board.withFavorite('food', favorite: true));
    await device.edit(
      (board) => board.withOptions(
        const BoardOptions(
          choicesPerPage: 4,
          keepsPlaces: true,
          showsFavorites: true,
          showsClear: true,
        ),
      ),
    );
    final result = await device.app.library.change(
      (library) => library.withAdded(
        ReadyMadeBoards.build(
          ReadyMadeBoard.everyday,
          name: 'Ở trường',
          languages: BoardLanguages.english,
          self: VietnameseSelf.omitted,
        ),
      ),
    );
    expect(result.isSaved, isTrue);
    device.app.preferences.update(
      (preferences) => preferences.copyWith(
        display: const DisplayPreferences(
          darkBackground: true,
          wordSize: WordSize.large,
        ),
        touch: const TouchPreferences(hold: HoldTime.short),
        menuLanguage: MenuLanguage.vietnamese,
      ),
    );
    await pumpEventQueue();
  }

  test('boards stay exactly as they were set up through a restart, a backup, '
      'and another device', () async {
    final first = await _Device.start();
    await setUpBoards(first);
    final boards = first.app.library.library;
    final pages = _pagesOf(boards.active);
    expect(pages['home']!.map((slot) => slot.split(' ').first), [
      'help',
      'food',
      'drink',
      'drive',
      'empty',
      'finished',
      'custom-1',
    ], reason: 'moved to the front, and hidden without moving the others');
    expect(pages['home/drink']!.map((slot) => slot.split(' ').first), [
      'tea',
      'water',
      'empty',
    ]);

    Future<void> expectAsSetUp(_Device device) async {
      expect(device.app.library.library, boards);
      expect(_pagesOf(device.app.board.board), pages);
      expect(
        device.app.preferences.preferences,
        first.app.preferences.preferences,
      );
      for (final (ref, bytes) in [
        (samplePhoto, samplePhotoBytes),
        (sampleRecording, sampleRecordingBytes),
      ]) {
        expect(await device.media.read(ref), bytes);
      }
    }

    await first.open();
    await expectAsSetUp(first);

    final backup = await first.export();
    final second = await _Device.start();
    expect(second.app.library.library, isNot(boards));
    await second.import(backup);
    await expectAsSetUp(second);
    await second.open();
    await expectAsSetUp(second);
    expect(await second.export(), backup, reason: 'nothing was added or lost');

    // What is chosen there is said as it was recorded and worded.
    await second.app.board.activate(second.app.board.board.byId('custom-1')!);
    expect(second.speech.requests.single.single.text, 'Con muốn coi vịt.');
    expect(second.speech.requests.single.single.recording, sampleRecording);

    // Changed there, and brought back to the first device.
    await second.edit((board) => board.withVisibility('rest', visible: true));
    await second.edit((board) => board.withRemoved('custom-1'));
    final changed = second.app.library.library;
    await first.import(await second.export());
    expect(first.app.library.library, changed);

    // Nothing is lost: the first device can still go back, also after a
    // restart, and the photograph and recording are still there.
    await first.open();
    final version = (await first.app.library.versions()).first;
    expect(version.library, boards);
    expect((await first.app.library.restore(version)).isSaved, isTrue);
    await expectAsSetUp(first);
  });

  test(
    'a board saved by an interrupted session opens as it last was',
    () async {
      final device = await _Device.start();
      await setUpBoards(device);
      final boards = device.app.library.library;
      // As if the device lost power while the next change was being written.
      await File('${device.folder.path}/boards.json.new')
          .writeAsString('{"format":"carebridge.boards","libr');
      await device.open();
      expect(device.app.library.library, boards);
    },
  );
}
