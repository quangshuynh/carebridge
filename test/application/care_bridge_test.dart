// What connects the parts: what a backup leaves out.
import 'package:carebridge/application/care_bridge.dart';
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
}
