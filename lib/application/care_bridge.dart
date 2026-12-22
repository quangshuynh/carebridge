import '../domain/board/board.dart';
import '../services/care_bridge_services.dart';
import 'board_backup_controller.dart';
import 'board_controller.dart';
import 'board_library_controller.dart';
import 'preferences_controller.dart';
import 'settings_code_controller.dart';

/// The app behind the screens: one controller for each part, connected to
/// each other here and nowhere else.
class CareBridge {
  CareBridge(this.services, {DateTime Function()? now})
    : _now = now,
      library = BoardLibraryController(store: services.boards, now: now),
      preferences = PreferencesController(store: services.preferences),
      settingsCode = SettingsCodeController(store: services.settingsCode) {
    board = BoardController(
      speechService: services.speech,
      board: library.active,
      tactileFeedback: services.tactileFeedback,
      recentStore: services.recentChoices,
      preferences: () => preferences.preferences,
      now: now,
    );
    backup = switch (services.backupFiles) {
      null => null,
      final files => BoardBackupController(
        files: files,
        library: library,
        preferences: preferences,
        media: services.media,
        now: now,
      ),
    };
    library.addListener(_showActiveBoard);
  }

  final CareBridgeServices services;
  final DateTime Function()? _now;

  /// The caregiver's boards.
  final BoardLibraryController library;
  final PreferencesController preferences;

  /// The optional code asked for before settings open.
  final SettingsCodeController settingsCode;

  /// The communicator's side: the board in use.
  late final BoardController board;

  /// Export and import. Null when the device cannot keep files.
  late final BoardBackupController? backup;

  /// Reads everything saved on the device. Never fails: what cannot be read
  /// is replaced by what CareBridge starts with.
  Future<void> load() => Future.wait([
    preferences.load(),
    settingsCode.load(),
    library.load(),
    board.loadRecent(),
  ]);

  /// [board] as the communicator would use it, to try out: what is chosen on
  /// it is not remembered. Whoever asked for it disposes of it. Unless
  /// [speaks], nothing is said.
  BoardController previewOf(Board board, {bool speaks = true}) =>
      BoardController(
        speechService: services.speech,
        board: board,
        tactileFeedback: services.tactileFeedback,
        preferences: () => speaks
            ? preferences.preferences
            : preferences.preferences.withoutSpeech,
        now: _now,
      );

  void _showActiveBoard() => board.showBoard(library.active);

  void dispose() {
    library.removeListener(_showActiveBoard);
    backup?.dispose();
    board.dispose();
    library.dispose();
    preferences.dispose();
    settingsCode.dispose();
  }
}
