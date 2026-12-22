// Which buttons a board needs, and how many choices fit on a page.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_page.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/board/board_grid_layout.dart';
import 'package:carebridge/presentation/board/board_plan.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

/// The space devices leave for the board.
const _areas = [
  Size(358, 731),
  Size(288, 455),
  Size(718, 337),
  Size(536, 288),
  Size(720, 932),
  Size(976, 676),
];

BoardPlan _plan(
  Board board, {
  Size area = const Size(358, 731),
  bool showsMessage = true,
}) => BoardPlan.of(
  board,
  area: area,
  spacing: area.shortestSide >= 550 ? 20 : 12,
  showsMessage: showsMessage,
);

List<BoardChoice> _choices(int count, {String prefix = 'c'}) => [
  for (var i = 1; i <= count; i++) englishChoice('$prefix$i'),
];

void main() {
  test('the original board has no buttons but the one for settings', () {
    for (final area in _areas) {
      final plan = _plan(ReadyMadeBoards.originalLibrary().active, area: area);
      expect(plan.buttons, isEmpty);
      expect(plan.pageLayout, isNull);
    }
  });

  test('another page adds the way back and a sign of which page is open', () {
    final folder = englishChoice('food', inside: _choices(2));
    expect(_plan(boardOf([folder])).buttons, [
      BoardButton.back,
      BoardButton.place,
    ]);
    expect(
      _plan(boardOf([folder.copyWith(isVisible: false)])).buttons,
      isEmpty,
      reason: 'a hidden folder cannot be opened',
    );
    expect(
      _plan(
        boardOf(
          _choices(2),
          options: const BoardOptions(showsFavorites: true, showsClear: true),
        ),
      ).buttons,
      [
        BoardButton.back,
        BoardButton.place,
        BoardButton.favorites,
        BoardButton.clear,
      ],
    );
  });

  test('a board that fits on its pages needs no buttons to turn them', () {
    final board = boardOf(
      _choices(6),
      options: const BoardOptions(choicesPerPage: 6),
    );
    expect(_plan(board).buttons, isEmpty);
    expect(_plan(boardOf(_choices(7), options: board.options)).buttons, [
      BoardButton.place,
      BoardButton.previous,
      BoardButton.next,
    ]);
  });

  test('one long folder gives every page the buttons to turn, so they never '
      'come and go', () {
    final plan = _plan(
      boardOf([
        englishChoice('food', inside: _choices(9)),
      ], options: const BoardOptions(choicesPerPage: 4)),
    );
    expect(plan.buttons, [
      BoardButton.back,
      BoardButton.place,
      BoardButton.previous,
      BoardButton.next,
    ]);
  });

  test('recent choices, which come and go, get the buttons to turn from the '
      'start', () {
    final plan = _plan(
      boardOf(
        _choices(2),
        options: const BoardOptions(choicesPerPage: 6, showsRecent: true),
      ),
    );
    expect(plan.buttons, contains(BoardButton.next));
  });

  test('a page never has more choices than asked for, never smaller ones '
      'than can be touched, and never scrolls', () {
    for (final area in _areas) {
      for (final wanted in BoardOptions.pageSizes) {
        for (final showsMessage in [true, false]) {
          final plan = _plan(
            boardOf(
              _choices(24),
              quickAnswers: _choices(4, prefix: 'q'),
              options: BoardOptions(
                choicesPerPage: wanted,
                showsFavorites: true,
                showsRecent: true,
                showsClear: true,
              ),
            ),
            area: area,
            showsMessage: showsMessage,
          );
          final layout = plan.pageLayout!;
          final reason = '$wanted on $area, message $showsMessage';
          expect(layout.places, inInclusiveRange(1, wanted), reason: reason);
          expect(
            layout.cellSize.shortestSide,
            greaterThanOrEqualTo(BoardPlan.minCellExtentOnSmallScreen),
            reason: reason,
          );
          expect(layout.scrolls, isFalse, reason: reason);
          expect(
            layout.columns * layout.rows,
            greaterThanOrEqualTo(layout.places),
            reason: reason,
          );
        }
      }
    }
  });

  test('as many choices as the caregiver asked for are shown wherever they '
      'fit', () {
    BoardPlan plan(int choices, Size area) => _plan(
      boardOf(_choices(24), options: BoardOptions(choicesPerPage: choices)),
      area: area,
    );
    for (final choices in [1, 2, 3, 4, 6, 8, 9, 12, 16, 20, 24]) {
      expect(
        plan(choices, const Size(720, 932)).pageLayout!.places,
        choices,
        reason: 'a tablet has space for $choices',
      );
    }
    expect(plan(12, const Size(358, 731)).pageLayout!.places, 12);
    expect(plan(24, const Size(288, 455)).pageLayout!.places, lessThan(12));
  });

  test('choices only get smaller where a page would be down to a few', () {
    BoardGridLayout page(int choices, Size area) => _plan(
      boardOf(_choices(24), options: BoardOptions(choicesPerPage: choices)),
      area: area,
    ).pageLayout!;
    // Large enough for many, though not for all that were asked for.
    for (final area in const [Size(398, 819), Size(718, 337)]) {
      final layout = page(24, area);
      expect(layout.places, inExclusiveRange(6, 24), reason: '$area');
      expect(
        layout.cellSize.shortestSide,
        greaterThanOrEqualTo(BoardPlan.minCellExtent),
        reason: '$area',
      );
    }
    final small = page(24, const Size(288, 400));
    expect(small.places, greaterThanOrEqualTo(6));
    expect(small.cellSize.shortestSide, lessThan(BoardPlan.minCellExtent));
  });

  test('the grid follows from the number of places, not from how many are '
      'filled', () {
    final options = const BoardOptions(choicesPerPage: 6);
    final few = _plan(
      boardOf([englishChoice('food', inside: _choices(1))], options: options),
    );
    final many = _plan(
      boardOf([englishChoice('food', inside: _choices(6))], options: options),
    );
    expect(few.pageLayout!.cellSize, many.pageLayout!.cellSize);
    expect(few.pageLayout!.columns, many.pageLayout!.columns);
  });

  test('every page that can be opened is known', () {
    final board = boardOf([
      englishChoice(
        'food',
        inside: [englishChoice('fruit', inside: _choices(1))],
      ),
      englishChoice(
        'hidden',
        isVisible: false,
        inside: [
          englishChoice('unreachable', inside: _choices(1, prefix: 'u')),
        ],
      ),
    ], options: const BoardOptions(showsRecent: true));
    expect(BoardPage.openOn(board), const [
      BoardPage.home,
      BoardPage.folder('food'),
      BoardPage.folder('fruit'),
      BoardPage.recent,
    ]);
  });
}
