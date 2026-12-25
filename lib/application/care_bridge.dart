import 'dart:async';

import '../domain/board/board.dart';
import '../domain/board/board_library.dart';
import '../services/board_library_store.dart';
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
      library = BoardLibraryController(
        preferences: PreferencesController(store: services.preferences),
        store: services.boards,
        now: now,
      ),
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
        media: services.media,
        now: now,
      ),
    };
    _boards = library.library;
    library.addListener(_followLibrary);
  }

  final CareBridgeServices services;
  final DateTime Function()? _now;

  /// The caregiver's boards.
  final BoardLibraryController library;
  PreferencesController get preferences => library.preferences;

  /// The optional code asked for before settings open.
  final SettingsCodeController settingsCode;

  /// The communicator's side: the board in use.
  late final BoardController board;

  /// Export and import. Null when the device cannot keep files.
  late final BoardBackupController? backup;

  /// The boards as they were when they last changed.
  late BoardLibrary _boards;

  /// Reads everything saved on the device. Never fails: what cannot be read
  /// is replaced by what CareBridge starts with. Nobody waits for the
  /// clearing up that follows.
  Future<void> load() async {
    final startedAt = (_now ?? DateTime.now)();
    await Future.wait([
      preferences.load(),
      settingsCode.load(),
      library.load(),
      board.loadRecent(),
    ]);
    unawaited(_clearUnusedMedia(startedAt));
  }

  /// Deletes photographs and recordings that neither the boards nor an
  /// earlier version use: ones that were tried and not saved, or whose last
  /// version is gone. Only at startup, because undoing may need any other.
  Future<void> _clearUnusedMedia(DateTime startedAt) async {
    final (boards, media) = (services.boards, services.media);
    if (boards == null || media == null) return;
    // Damaged boards may name what is needed once they are recovered.
    if (library.condition != LibraryCondition.fine) return;
    try {
      await media.keepOnly(
        await boards.mediaInUse(),
        // Some devices keep the time of a file only roughly.
        olderThan: startedAt.subtract(const Duration(minutes: 1)),
      );
    } catch (_) {
      // They only take up space. The next start tries again.
    }
  }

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

  void _followLibrary() {
    final before = _boards;
    final after = _boards = library.library;
    if (identical(after, before)) return;
    board.showBoard(after.active, recentIsReady: _forgetRecent(before, after));
  }

  /// Forgets the recent choices of a board that is gone or no longer shows
  /// them, and those that are gone from it. A board that stays in use looks
  /// after its own.
  Future<void> _forgetRecent(BoardLibrary before, BoardLibrary after) async {
    final store = services.recentChoices;
    if (store == null) return;
    for (final board in before.boards) {
      final Board(:id, :options) = board;
      final staysInUse = id == before.activeId && id == after.activeId;
      if (staysInUse || !options.showsRecent) continue;
      final now = after.byId(id);
      try {
        final saved = await store.load(id);
        final kept = [
          if (now != null && now.options.showsRecent)
            for (final choiceId in saved)
              if (now.stillHas(choiceId, since: board)) choiceId,
        ];
        if (kept.length < saved.length) await store.save(id, kept);
      } catch (_) {
        // Recent choices are a convenience; the boards are what matters.
      }
    }
  }

  /// Deletes everything CareBridge keeps on the device, so it is as on its
  /// first day. What cannot be deleted never keeps the rest from it. Returns
  /// false when something is left.
  Future<bool> eraseEverything() async {
    unawaited(board.clearMessage());
    unawaited(board.forgetRecent());
    board.forgetSession();
    var isAllGone = true;
    for (final erase in <Future<void>? Function()>[
      library.erase,
      preferences.erase,
      settingsCode.erase,
      () => services.media?.keepOnly(const {}),
      // Last, after what the changes above still save.
      () => services.recentChoices?.erase(),
    ]) {
      try {
        await erase();
      } catch (_) {
        isAllGone = false;
      }
    }
    return isAllGone;
  }

  void dispose() {
    library.removeListener(_followLibrary);
    backup?.dispose();
    board.dispose();
    library.dispose();
    preferences.dispose();
    settingsCode.dispose();
  }
}
