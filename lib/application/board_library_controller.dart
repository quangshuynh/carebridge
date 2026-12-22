import 'package:flutter/foundation.dart';

import '../domain/board/board.dart';
import '../domain/board/board_library.dart';
import '../domain/board/board_problem.dart';
import '../domain/preferences/preferences.dart';
import '../domain/vocabulary/ready_made_boards.dart';
import '../services/board_library_store.dart';
import 'preferences_controller.dart';

enum BoardEditOutcome {
  /// The change is saved and shown.
  saved,

  /// The change was invalid; [BoardEditResult.problem] says why.
  rejected,

  /// The change could not be saved, so nothing changed.
  saveFailed,

  /// Another change was still saving, or saved boards were still loading.
  ignored,
}

/// What the caregiver did, so they can be told what happened.
enum BoardEditKind { change, undo, redo, restore, startOver, import }

@immutable
class BoardEditResult {
  const BoardEditResult(
    this.outcome, {
    this.kind = BoardEditKind.change,
    this.problem,
  });
  final BoardEditOutcome outcome;
  final BoardEditKind kind;
  final BoardProblem? problem;

  bool get isSaved => outcome == BoardEditOutcome.saved;
}

/// Something undo or redo can go back to: the boards, and the settings where
/// those were replaced together with them.
typedef _Step = ({BoardLibrary boards, Preferences? settings});

/// Owns the caregiver's boards. The original choices are shown until saved
/// boards are read, and when nothing usable is saved. Every change is saved
/// first and shown only once saved, so what the board shows is always what
/// will be there after a restart.
class BoardLibraryController extends ChangeNotifier {
  BoardLibraryController({
    required this.preferences,
    this.store,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _isLoaded = store == null;

  /// Replaced together with the boards by [import].
  final PreferencesController preferences;

  /// Null keeps the boards in memory only.
  final BoardLibraryStore? store;
  final DateTime Function() _now;

  static const maxUndoSteps = 50;

  BoardLibrary _library = ReadyMadeBoards.originalLibrary();
  LibraryCondition _condition = LibraryCondition.fine;
  bool _isLoaded;
  bool _isSaving = false;
  bool _isDisposed = false;
  BoardEditResult? _lastResult;
  final _undoSteps = <_Step>[];
  final _redoSteps = <_Step>[];

  /// The boards last kept as an earlier version during this visit to
  /// settings, so one visit does not fill the list with its every step.
  BoardLibrary? _keptThisVisit;

  BoardLibrary get library => _library;

  /// The board in use.
  Board get active => _library.active;

  /// False until saved boards have been read. Changes wait for it, so an
  /// early edit can never overwrite what the caregiver saved.
  bool get isLoaded => _isLoaded;

  /// Whether the saved boards could be read. Until the next change is saved,
  /// damaged ones are left as they are.
  LibraryCondition get condition => _condition;
  bool get isSaving => _isSaving;

  /// The result of the latest change, for the caregiver.
  BoardEditResult? get lastResult => _lastResult;

  bool get canUndo => _undoSteps.isNotEmpty;
  bool get canRedo => _redoSteps.isNotEmpty;

  /// Whether [undo] would take back an [import], as nothing was changed
  /// since.
  bool get canUndoImport => _undoSteps.lastOrNull?.settings != null;

  Future<void> load() async {
    if (_isLoaded) return;
    SavedLibrary saved;
    try {
      saved = await store!.load();
      saved.library?.validate();
    } catch (_) {
      saved = const SavedLibrary(null, LibraryCondition.unreadable);
    }
    if (_isDisposed || _isLoaded) return;
    _isLoaded = true;
    _condition = saved.condition;
    if (saved.library case final library?) _library = library;
    _notify();
  }

  /// Called when the caregiver opens settings. The first change after it
  /// also keeps the boards as they were before the visit.
  void beginVisit() {
    _keptThisVisit = null;
    clearResult();
  }

  /// Forgets the latest result, for example when another page is opened.
  void clearResult() {
    if (_lastResult == null || _isSaving) return;
    _lastResult = null;
    _notify();
  }

  /// Changes one board.
  Future<BoardEditResult> edit(
    String boardId,
    Board Function(Board board) change,
  ) => this.change((library) {
    final board = library.byId(boardId);
    if (board == null) {
      throw BoardException(BoardProblem.unknownBoard, 'no board "$boardId"');
    }
    return library.withBoard(change(board));
  });

  /// Changes the boards as a whole.
  Future<BoardEditResult> change(
    BoardLibrary Function(BoardLibrary library) change,
  ) => _apply(BoardEditKind.change, VersionReason.changes, change);

  Future<BoardEditResult> undo() => _goBack(BoardEditKind.undo);

  Future<BoardEditResult> redo() => _goBack(BoardEditKind.redo);

  Future<List<LibraryVersion>> versions() async =>
      await store?.versions() ?? [];

  Future<BoardEditResult> restore(LibraryVersion version) => _apply(
    BoardEditKind.restore,
    VersionReason.restore,
    (_) => version.library,
  );

  /// Goes back to the one board with the original choices.
  Future<BoardEditResult> startOver() => _apply(
    BoardEditKind.startOver,
    VersionReason.reset,
    (_) => ReadyMadeBoards.originalLibrary(),
  );

  /// Replaces all boards and settings by those of a backup, or neither.
  Future<BoardEditResult> import(BoardLibrary boards, Preferences settings) =>
      _apply(
        BoardEditKind.import,
        VersionReason.import,
        (_) => boards,
        settings: settings,
      );

  Future<BoardEditResult> _apply(
    BoardEditKind kind,
    VersionReason reason,
    BoardLibrary Function(BoardLibrary library) change, {
    Preferences? settings,
  }) async {
    if (!_canChange) return _ignored(kind);
    final BoardLibrary next;
    try {
      next = change(_library)..validate();
    } on BoardException catch (error) {
      return _finish(
        BoardEditResult(
          BoardEditOutcome.rejected,
          kind: kind,
          problem: error.problem,
        ),
      );
    }
    final step = (boards: next, settings: settings);
    final previous = _nowFor(step);
    if (step == previous && _condition == LibraryCondition.fine) {
      return _finish(BoardEditResult(BoardEditOutcome.saved, kind: kind));
    }
    final result = await _save(step, kind, reason);
    if (result.isSaved) {
      _undoSteps.add(previous);
      if (_undoSteps.length > maxUndoSteps) _undoSteps.removeAt(0);
      _redoSteps.clear();
    }
    return _finish(result);
  }

  /// What to go back to after [step].
  _Step _nowFor(_Step step) => (
    boards: _library,
    settings: step.settings == null ? null : preferences.preferences,
  );

  Future<BoardEditResult> _goBack(BoardEditKind kind) async {
    final (from, to) = kind == BoardEditKind.undo
        ? (_undoSteps, _redoSteps)
        : (_redoSteps, _undoSteps);
    if (!_canChange || from.isEmpty) return _ignored(kind);
    final previous = _nowFor(from.last);
    final result = await _save(from.last, kind, VersionReason.changes);
    if (result.isSaved) {
      from.removeLast();
      to.add(previous);
    }
    return _finish(result);
  }

  bool get _canChange => !_isDisposed && _isLoaded && !_isSaving;

  static BoardEditResult _ignored(BoardEditKind kind) =>
      BoardEditResult(BoardEditOutcome.ignored, kind: kind);

  Future<BoardEditResult> _save(
    _Step next,
    BoardEditKind kind,
    VersionReason reason,
  ) async {
    _isSaving = true;
    _notify();
    try {
      await _persist(next, reason);
    } catch (_) {
      return BoardEditResult(BoardEditOutcome.saveFailed, kind: kind);
    } finally {
      _isSaving = false;
    }
    _condition = LibraryCondition.fine;
    _library = next.boards;
    if (next.settings case final settings?) preferences.adopt(settings);
    return BoardEditResult(BoardEditOutcome.saved, kind: kind);
  }

  /// Saves [next], keeping the boards as they are now as an earlier version
  /// first. Everything but an ordinary change replaces all boards at once,
  /// so it only goes ahead when that worked.
  Future<void> _persist(_Step next, VersionReason reason) async {
    final settings = next.settings;
    final store = this.store;
    if (store == null) {
      if (settings != null) await preferences.persist(settings);
      return;
    }
    final isOrdinary = reason == VersionReason.changes;
    if (isOrdinary ? _keptThisVisit == null : _keptThisVisit != _library) {
      try {
        await store.keepVersion(_library, reason: reason, at: _now());
        _keptThisVisit = _library;
      } catch (_) {
        if (!isOrdinary) rethrow;
      }
    }
    if (settings == null) return store.save(next.boards);
    final before = preferences.preferences;
    var areSettingsSaved = false;
    try {
      await store.save(
        next.boards,
        alongside: () async {
          await preferences.persist(settings);
          areSettingsSaved = true;
        },
      );
    } catch (_) {
      if (areSettingsSaved) {
        try {
          await preferences.persist(before);
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Deletes every board and earlier version from the device. Throws, and
  /// keeps showing the boards, when it cannot.
  Future<void> erase() async {
    if (!_canChange) throw StateError('The boards cannot be erased right now.');
    _isSaving = true;
    try {
      await store?.erase();
    } finally {
      _isSaving = false;
    }
    _undoSteps.clear();
    _redoSteps.clear();
    _keptThisVisit = null;
    _condition = LibraryCondition.fine;
    _lastResult = null;
    _library = ReadyMadeBoards.originalLibrary();
    _notify();
  }

  BoardEditResult _finish(BoardEditResult result) {
    _lastResult = result;
    _notify();
    return result;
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
