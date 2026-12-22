import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

Matcher throwsProblem(BoardProblem problem) => throwsA(
  isA<BoardException>().having((error) => error.problem, 'problem', problem),
);

void main() {
  final library = libraryOf([englishChoice('a')]);
  final second = library.withAdded(boardOf([englishChoice('b')], name: 'Two'));

  test('adds a board under a new id without switching to it', () {
    expect(second.boards.map((board) => board.id), ['board-1', 'board-2']);
    expect(second.activeId, 'board-1');
    expect(second.byId('board-2')!.name, 'Two');
  });

  test('switches between boards, keeping each as it was', () {
    final switched = second.withActive('board-2');
    expect(switched.active.name, 'Two');
    expect(switched.boards, second.boards);
  });

  test('copies a board beside the one it came from', () {
    final copied = second.withCopy('board-1', name: 'Copy');
    expect(copied.boards.map((board) => board.id), [
      'board-1',
      'board-3',
      'board-2',
    ]);
    expect(copied.byId('board-3')!.choices, library.active.choices);
  });

  group('a name for one more board', () {
    BoardLibrary named(List<String> names) => BoardLibrary(
      activeId: 'board-1',
      boards: [
        for (final (index, name) in names.indexed)
          boardOf([englishChoice('a')], id: 'board-${index + 1}', name: name),
      ],
    );
    String copyOf(String name) => '$name (copy)';

    test('is the wanted one until another board has it', () {
      expect(named(['Home']).availableName('School'), 'School');
      expect(named(['Home']).availableName('Home'), 'Home 2');
      expect(named(['Home', 'Home 2']).availableName('Home'), 'Home 3');
    });

    test('of a copy says that it is one', () {
      expect(
        named(['Home']).availableName('Home', write: copyOf),
        'Home (copy)',
      );
      expect(
        named(['Home', 'Home (copy)']).availableName('Home', write: copyOf),
        'Home (copy) 2',
      );
    });

    test('is cut so that it is always valid', () {
      const limit = BoardLimits.maxBoardNameLength;
      for (final name in [
        'x' * limit,
        '${'x' * (limit - 8)} yz abcd',
        '🏖️' * limit,
        'ế' * limit,
      ]) {
        var library = named([name]);
        for (var i = 0; i < 11; i++) {
          final copy = library.availableName(name, write: copyOf);
          expect(BoardText.boardNameProblem(copy), isNull, reason: copy);
          expect(copy, contains('(copy)'));
          expect(
            library.boards.map((board) => board.name),
            isNot(contains(copy)),
          );
          library = library.withCopy('board-1', name: copy);
        }
      }
    });
  });

  test('changing one board leaves the others alone', () {
    final changed = second.withBoard(
      second.byId('board-2')!.withName('Renamed'),
    );
    expect(changed.byId('board-2')!.name, 'Renamed');
    expect(changed.byId('board-1'), second.byId('board-1'));
  });

  test('says why a change would be refused without making it', () {
    expect(
      second.problemWith('board-1', (board) => board.withRemoved('a')),
      BoardProblem.noneVisible,
    );
    expect(
      second.problemWith('board-2', (board) => board.withRemoved('b')),
      isNull,
    );
    expect(
      second.problemWith('board-9', (board) => board),
      BoardProblem.unknownBoard,
    );
  });

  test('never deletes the board in use', () {
    expect(
      () => second.withRemoved('board-1'),
      throwsProblem(BoardProblem.boardInUse),
    );
    expect(second.withRemoved('board-2'), library);
    expect(
      () => second.withRemoved('board-9'),
      throwsProblem(BoardProblem.unknownBoard),
    );
  });

  test('the board in use always has something to choose', () {
    expect(
      () =>
          library.withBoard(library.active.withVisibility('a', visible: false)),
      throwsProblem(BoardProblem.noneVisible),
    );
    expect(
      () => library.withBoard(library.active.withRemoved('a')),
      throwsProblem(BoardProblem.noneVisible),
    );
    // Another board can be prepared empty, but not used until it has a
    // choice.
    final prepared = library.withAdded(boardOf([], name: 'Empty'));
    expect(
      () => prepared.withActive('board-2'),
      throwsProblem(BoardProblem.noneVisible),
    );
  });

  test('holds a limited number of boards', () {
    var full = library;
    while (!full.isFull) {
      full = full.withAdded(boardOf([englishChoice('x')]));
    }
    expect(full.boards, hasLength(BoardLimits.maxBoards));
    expect(
      () => full.withAdded(boardOf([englishChoice('x')])),
      throwsProblem(BoardProblem.tooManyBoards),
    );
  });

  test('refuses repeated boards and an unknown board in use', () {
    expect(
      BoardLibrary(
        boards: [library.active, library.active],
        activeId: 'board-1',
      ).validate,
      throwsProblem(BoardProblem.duplicateId),
    );
    expect(
      BoardLibrary(boards: [library.active], activeId: 'board-7').validate,
      throwsProblem(BoardProblem.unknownBoard),
    );
  });
}
