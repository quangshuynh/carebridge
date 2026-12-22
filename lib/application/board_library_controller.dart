import 'package:flutter/foundation.dart';

import '../domain/board/board.dart';
import '../domain/board/board_library.dart';
import '../domain/board/board_problem.dart';
import '../domain/vocabulary/ready_made_boards.dart';
import '../services/board_library_store.dart';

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
enum BoardEditKind { change, undo, redo, restore, startOver }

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

/// Owns the caregiver's boards. The original choices are shown until saved
/// boards are read, and when nothing usable is saved. Every change is saved
/// first and shown only once saved, so what the board shows is always what
/// will be there after a restart.
class BoardLibraryController extends ChangeNotifier {
  BoardLibraryController({this.store, DateTime Function()? now})
    : _now = now ?? DateTime.now,
      _isLoaded = store == null;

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
  final _undoSteps = <BoardLibrary>[];
  final _redoSteps = <BoardLibrary>[];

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

  Future<BoardEditResult> undo() => _step(BoardEditKind.undo);

  Future<BoardEditResult> redo() => _step(BoardEditKind.redo);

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

  Future<BoardEditResult> _apply(
    BoardEditKind kind,
    VersionReason reason,
    BoardLibrary Function(BoardLibrary library) change,
  ) async {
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
    final previous = _library;
    if (next == previous && _condition == LibraryCondition.fine) {
      return _finish(BoardEditResult(BoardEditOutcome.saved, kind: kind));
    }
    final result = await _save(next, kind, reason);
    if (result.isSaved) {
      _undoSteps.add(previous);
      if (_undoSteps.length > maxUndoSteps) _undoSteps.removeAt(0);
      _redoSteps.clear();
    }
    return _finish(result);
  }

  Future<BoardEditResult> _step(BoardEditKind kind) async {
    final (from, to) = kind == BoardEditKind.undo
        ? (_undoSteps, _redoSteps)
        : (_redoSteps, _undoSteps);
    if (!_canChange || from.isEmpty) return _ignored(kind);
    final previous = _library;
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
    BoardLibrary next,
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
    _library = next;
    return BoardEditResult(BoardEditOutcome.saved, kind: kind);
  }

  /// Saves [next], keeping the boards as they are now as an earlier version
  /// first. Everything but an ordinary change replaces all boards at once,
  /// so it only goes ahead when that worked.
  Future<void> _persist(BoardLibrary next, VersionReason reason) async {
    final store = this.store;
    if (store == null) return;
    final isOrdinary = reason == VersionReason.changes;
    if (isOrdinary ? _keptThisVisit == null : _keptThisVisit != _library) {
      try {
        await store.keepVersion(_library, reason: reason, at: _now());
        _keptThisVisit = _library;
      } catch (_) {
        if (!isOrdinary) rethrow;
      }
    }
    await store.save(next);
  }

  /// Saves [next] without showing it, for an import that must save settings
  /// too before anything changes. Throws when it cannot.
  Future<void> persist(BoardLibrary next) async {
    if (!_canChange) throw StateError('The boards cannot be saved right now.');
    next.validate();
    _isSaving = true;
    try {
      await _persist(next, VersionReason.import);
    } finally {
      _isSaving = false;
    }
  }

  /// Shows [library], already saved with [persist].
  void adopt(BoardLibrary library) {
    if (_isDisposed) return;
    _undoSteps.add(_library);
    _redoSteps.clear();
    _condition = LibraryCondition.fine;
    _lastResult = null;
    _library = library;
    _notify();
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
