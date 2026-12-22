import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

import 'board.dart';
import 'board_problem.dart';
import 'board_text.dart';
import 'media_ref.dart';

/// Every board a caregiver has saved and which one is in use. There is
/// always at least one board, and the board in use always has something to
/// choose. Every operation returns a new, fully valid library or throws
/// [BoardException] and changes nothing.
@immutable
class BoardLibrary {
  BoardLibrary({required Iterable<Board> boards, required this.activeId})
    : boards = List.unmodifiable(boards);

  final List<Board> boards;
  final String activeId;

  static const _idPrefix = 'board-';

  Board get active => byId(activeId)!;

  bool get isFull => boards.length >= BoardLimits.maxBoards;

  Board? byId(String id) {
    for (final board in boards) {
      if (board.id == id) return board;
    }
    return null;
  }

  /// Every photograph and recording any board uses.
  Set<MediaRef> get media => {for (final board in boards) ...board.media};

  /// The id the next added board gets.
  String get nextBoardId {
    var highest = 0;
    for (final board in boards) {
      if (!board.id.startsWith(_idPrefix)) continue;
      final number = int.tryParse(board.id.substring(_idPrefix.length));
      if (number != null && number > highest) highest = number;
    }
    return '$_idPrefix${highest + 1}';
  }

  /// A valid name for one more board: [name] as [write] puts it, cut when it
  /// is too long and numbered when another board is already called that.
  String availableName(
    String name, {
    String Function(String name) write = _asItIs,
  }) {
    final taken = {for (final board in boards) board.name};
    for (var number = 1; ; number++) {
      final ending = number == 1 ? '' : ' $number';
      var characters = name.characters;
      String written() => BoardText.normalize('${write('$characters')}$ending');
      while (BoardText.length(written()) > BoardLimits.maxBoardNameLength) {
        characters = characters.skipLast(1);
      }
      if (!taken.contains(written())) return written();
    }
  }

  static String _asItIs(String name) => name;

  /// Replaces the board with the same id.
  BoardLibrary withBoard(Board board) {
    _require(board.id);
    return BoardLibrary(
      boards: [
        for (final other in boards) other.id == board.id ? board : other,
      ],
      activeId: activeId,
    )..validate();
  }

  /// Why [change] to one board would be refused, so that what cannot be done
  /// is never offered. Null when it would go ahead.
  BoardProblem? problemWith(
    String boardId,
    Board Function(Board board) change,
  ) {
    try {
      // The board checks itself, and the other boards stay as they are.
      final changed = change(_require(boardId));
      return boardId == activeId && !changed.isUsable
          ? BoardProblem.noneVisible
          : null;
    } on BoardException catch (error) {
      return error.problem;
    }
  }

  /// Adds [board] under [nextBoardId], without switching to it.
  BoardLibrary withAdded(Board board) => BoardLibrary(
    boards: [
      ...boards,
      board.copyWith(id: nextBoardId),
    ],
    activeId: activeId,
  )..validate();

  /// Adds a copy of a board under a new name, right after it.
  BoardLibrary withCopy(String id, {required String name}) {
    final copy = _require(id).copyWith(id: nextBoardId, name: name);
    return BoardLibrary(
      boards: [
        for (final board in boards) ...[board, if (board.id == id) copy],
      ],
      activeId: activeId,
    )..validate();
  }

  BoardLibrary withActive(String id) {
    _require(id);
    return BoardLibrary(boards: boards, activeId: id)..validate();
  }

  BoardLibrary withRemoved(String id) {
    _require(id);
    if (id == activeId) {
      throw BoardException(BoardProblem.boardInUse, 'board "$id" is in use');
    }
    return BoardLibrary(
      boards: boards.where((board) => board.id != id),
      activeId: activeId,
    )..validate();
  }

  Board _require(String id) =>
      byId(id) ??
      (throw BoardException(BoardProblem.unknownBoard, 'no board "$id"'));

  /// Throws [BoardException] for the first rule the library breaks.
  void validate() {
    if (boards.length > BoardLimits.maxBoards) {
      throw BoardException(
        BoardProblem.tooManyBoards,
        '${boards.length} boards exceeds ${BoardLimits.maxBoards}',
      );
    }
    final ids = <String>{};
    for (final board in boards) {
      board.validate();
      if (!ids.add(board.id)) {
        throw BoardException(
          BoardProblem.duplicateId,
          'board id "${board.id}" appears more than once',
        );
      }
    }
    if (!_require(activeId).isUsable) {
      throw const BoardException(
        BoardProblem.noneVisible,
        'the board in use must show at least one choice',
      );
    }
  }

  @override
  bool operator ==(Object other) =>
      other is BoardLibrary &&
      other.activeId == activeId &&
      listEquals(other.boards, boards);

  @override
  int get hashCode => Object.hash(activeId, Object.hashAll(boards));
}
