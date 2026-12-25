import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../domain/backup/backup.dart';
import '../domain/backup/backup_format.dart';
import '../domain/board/board_choice.dart';
import '../domain/board/board_library.dart';
import '../domain/board/media_ref.dart';
import '../services/backup_files.dart';
import '../services/media_store.dart';
import 'board_library_controller.dart';
import 'preferences_controller.dart';

/// The result of the latest backup action, shown to the caregiver.
enum BackupOutcome {
  exported,
  exportCancelled,
  exportFailed,

  /// Too many or too large photographs and recordings for one file.
  exportTooLarge,
  imported,

  /// An older backup, which holds one setting and no choices.
  importedWithoutChoices,

  /// The import was taken back, or could not be.
  importUndone,
  importUndoFailed,
  importCancelled,

  /// The chosen file could not be read at all.
  importUnreadable,

  /// The file was read but is not an acceptable backup; see
  /// [BoardBackupController.problem].
  importRejected,

  /// The backup was valid but could not be saved, so nothing changed.
  importFailed,
}

/// Exports and imports settings, boards, photographs, and recordings as one
/// local file the caregiver handles themselves. Import replaces them only
/// after the whole file is valid, the caregiver confirms, and everything new
/// is saved.
class BoardBackupController extends ChangeNotifier {
  BoardBackupController({
    required this.files,
    required this.library,
    this.media,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
  final BackupFiles files;
  final BoardLibraryController library;

  /// The photographs and recordings. Null when the device keeps none.
  final MediaStore? media;
  final DateTime Function() _now;

  /// Files at least this large are read and written beside the app rather
  /// than in it, so its screen never freezes.
  static const _largeFile = 512 * 1024;

  bool _isBusy = false;
  bool _isDisposed = false;
  BackupOutcome? _outcome;
  BackupProblem? _problem;
  int _leftOut = 0;

  /// True from the start of an export or import until its outcome is known,
  /// including while an import waits for confirmation. Requests made while
  /// busy are ignored.
  bool get isBusy => _isBusy;
  BackupOutcome? get outcome => _outcome;

  /// Why the latest import was rejected, when [outcome] is
  /// [BackupOutcome.importRejected].
  BackupProblem? get problem => _problem;

  /// How many photographs and recordings the latest export went without
  /// because their files are no longer on the device.
  int get leftOut => _leftOut;

  PreferencesController get preferences => library.preferences;

  /// Whether [undoImport] can take back the latest import: no board was
  /// changed since. Right after a backup without boards, which is not a step
  /// for undo, it would take back the import before that one.
  bool get canUndoImport =>
      library.canUndoImport && _outcome != BackupOutcome.importedWithoutChoices;

  /// Forgets the last outcome, for example when settings are opened again.
  void clearOutcome() {
    if (_outcome == null || _isBusy) return;
    _forgetOutcome();
    _notify();
  }

  void _forgetOutcome() {
    _outcome = null;
    _problem = null;
    _leftOut = 0;
  }

  /// Saves everything to a file the caregiver chooses. Never changes
  /// anything. Returns false when ignored as a repeat, or because saved
  /// boards are still being read.
  Future<bool> export() async {
    if (!library.isLoaded || !_begin()) return false;
    BackupOutcome outcome;
    try {
      final (backup, leftOut) = await _current();
      _leftOut = leftOut;
      final saved = await files.save(
        fileName: BackupFormat.fileNameFor(_now()),
        bytes: await _encode(backup),
      );
      outcome = saved ? BackupOutcome.exported : BackupOutcome.exportCancelled;
    } on BackupException {
      outcome = BackupOutcome.exportTooLarge;
    } catch (_) {
      outcome = BackupOutcome.exportFailed;
    }
    _finish(outcome);
    return true;
  }

  /// What a backup made now holds, and how many photographs and recordings
  /// it has to go without.
  Future<(Backup, int)> _current() async {
    final boards = library.library;
    final found = <MediaRef, Uint8List>{};
    final missing = <MediaRef>{};
    var size = 0;
    for (final ref in boards.media) {
      final content = await media?.read(ref);
      if (content == null) {
        missing.add(ref);
        continue;
      }
      found[ref] = content;
      size += content.length;
      // No need to hold the rest in memory as well.
      if (size > BackupFormat.maxBytes) {
        throw const BackupException(
          BackupProblem.tooLarge,
          'photographs and recordings',
        );
      }
    }
    final backup = Backup(
      preferences: preferences.preferences,
      library: missing.isEmpty ? boards : _without(missing, boards),
      media: found,
    );
    return (backup, missing.length);
  }

  /// The boards without the photographs and recordings in [missing], which
  /// show and say nothing any more.
  static BoardLibrary _without(Set<MediaRef> missing, BoardLibrary boards) {
    BoardChoice clean(BoardChoice choice) => choice.copyWith(
      picture: switch (choice.picture) {
        PhotoPicture(:final photo) when missing.contains(photo) =>
          const NoPicture(),
        final picture => picture,
      },
      words: {
        for (final MapEntry(key: language, value: words)
            in choice.words.entries)
          language: missing.contains(words.recording)
              ? words.withRecording(null)
              : words,
      },
    );
    return BoardLibrary(
      activeId: boards.activeId,
      boards: [for (final board in boards.boards) board.withEvery(clean)],
    );
  }

  static Future<Uint8List> _encode(Backup backup) async {
    final size = backup.media.values.fold(0, (sum, file) => sum + file.length);
    if (size < _largeFile) return BackupFormat.encode(backup);
    return Isolate.run(() => BackupFormat.encode(backup));
  }

  static Future<Backup> _decode(Uint8List bytes) async {
    if (bytes.length < _largeFile) return BackupFormat.decode(bytes);
    return Isolate.run(() => BackupFormat.decode(bytes));
  }

  /// Lets the caregiver choose a file and checks all of it. Returns the
  /// backup awaiting [applyImport] or [declineImport], or null when nothing
  /// is to be applied (cancelled, unreadable, rejected, or ignored as a
  /// repeat). Nothing is changed here.
  Future<Backup?> chooseImport() async {
    if (!_begin()) return null;
    final Uint8List? bytes;
    try {
      bytes = await files.open(maxBytes: BackupFormat.maxBytes);
    } on FileTooLargeException {
      _finish(BackupOutcome.importRejected, problem: BackupProblem.tooLarge);
      return null;
    } catch (_) {
      _finish(BackupOutcome.importUnreadable);
      return null;
    }
    if (bytes == null) {
      _finish(BackupOutcome.importCancelled);
      return null;
    }
    try {
      return await _decode(bytes);
    } catch (error) {
      _finish(
        BackupOutcome.importRejected,
        problem: error is BackupException
            ? error.problem
            : BackupProblem.invalidContent,
      );
      return null;
    }
  }

  /// Replaces the settings and boards with those in [backup], or neither.
  /// Nothing on screen changes until both are saved. A version 1 backup has
  /// no boards and leaves them as they are.
  Future<void> applyImport(Backup backup) async {
    if (!_isBusy || _isDisposed) return;
    final settings = backup.preferencesOver(preferences.preferences);
    try {
      // Named after their content, these never replace anything, and unused
      // ones are cleared away at the next start.
      for (final MapEntry(key: ref, value: content) in backup.media.entries) {
        await media?.add(ref.kind, content);
      }
      if (backup.library case final boards?) {
        final result = await library.import(boards, settings);
        _finish(
          result.isSaved ? BackupOutcome.imported : BackupOutcome.importFailed,
        );
      } else {
        await preferences.replaceWith(settings);
        _finish(BackupOutcome.importedWithoutChoices);
      }
    } catch (_) {
      _finish(BackupOutcome.importFailed);
    }
  }

  /// Brings back the settings and boards from before the latest import.
  Future<void> undoImport() async {
    if (!canUndoImport || !_begin()) return;
    final result = await library.undo();
    _finish(
      result.isSaved
          ? BackupOutcome.importUndone
          : BackupOutcome.importUndoFailed,
    );
  }

  /// The caregiver chose not to replace anything.
  void declineImport() {
    if (!_isBusy) return;
    _finish(BackupOutcome.importCancelled);
  }

  bool _begin() {
    if (_isBusy || _isDisposed) return false;
    _isBusy = true;
    _forgetOutcome();
    _notify();
    return true;
  }

  void _finish(BackupOutcome outcome, {BackupProblem? problem}) {
    _isBusy = false;
    _outcome = outcome;
    _problem = problem;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
