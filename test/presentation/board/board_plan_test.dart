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

/// Windows of all shapes, as on a split screen.
final _windows = [
  for (final width in [180.0, 290.0, 328.0, 379.0, 460.0, 700.0, 1100.0])
    for (final height in [180.0, 268.0, 307.0, 390.0, 520.0, 640.0, 900.0])
      Size(width, height),
];

double _spacingOf(Size area) => area.shortestSide >= 550 ? 20 : 12;

BoardPlan _plan(
  Board board, {
  Size area = const Size(358, 731),
  bool showsMessage = true,
}) => BoardPlan.of(
  board,
  area: area,
  spacing: _spacingOf(area),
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
      expect(plan.layoutFor(6).places, 6);
    }
  });

  group('all at once', () {
    const buttonsToTurn = [
      BoardButton.place,
      BoardButton.previous,
      BoardButton.next,
    ];

    test('shows every choice on one page wherever each is still large enough, '
        'and on as few pages as possible elsewhere', () {
      for (final area in _areas) {
        for (var count = 1; count <= 24; count++) {
          final plan = _plan(boardOf(_choices(count)), area: area);
          final layout = plan.layoutFor(count);
          final pages = (count / layout.places).ceil();
          final reason = '$count on $area';
          expect(
            layout.cellSize.shortestSide,
            greaterThanOrEqualTo(BoardPlan.minCellExtent),
            reason: reason,
          );
          expect(
            plan.buttons,
            pages == 1 ? isEmpty : buttonsToTurn,
            reason: reason,
          );
          if (pages == 1) continue;
          final roomier = pages > 2
              ? plan
              : _plan(boardOf(_choices(1)), area: area);
          final onFewerPages = BoardGridLayout.largest(
            choices: (count / (pages - 1)).ceil(),
            area: roomier.frame.grid.size,
            spacing: _spacingOf(area),
          );
          expect(
            onFewerPages.cellSize.shortestSide,
            lessThan(BoardPlan.minCellExtent),
            reason: '$reason: with a page less they would be too small',
          );
        }
      }
    });

    test('shows 12 to 18 choices on one page of most phones, and all 24 of a '
        'tablet', () {
      int most(Size area) => [
        for (var count = 1; count <= 24; count++)
          if (!_plan(boardOf(_choices(count)), area: area).turns) count,
      ].last;
      for (final phone in const [
        Size(288, 516),
        Size(328, 536),
        Size(358, 731),
        Size(361, 771),
        Size(536, 288),
        Size(718, 337),
        Size(768, 328),
      ]) {
        expect(most(phone), inInclusiveRange(12, 18), reason: '$phone');
      }
      expect(most(const Size(720, 932)), 24);
      expect(most(const Size(976, 676)), 24);
    });

    test('gives every page the buttons to turn when one folder needs them, '
        'and shows the choices of the others all at once', () {
      final plan = _plan(
        boardOf([
          englishChoice('food', inside: _choices(24)),
          ..._choices(2, prefix: 'other'),
        ]),
      );
      expect(plan.buttons, [BoardButton.back, ...buttonsToTurn]);
      expect(plan.fits(24), isFalse);
      expect(plan.layoutFor(3).places, 3);
      expect(plan.layoutFor(3).cellSize.shortestSide, greaterThan(150));
    });

    test('has as many recent choices as fit, without buttons to turn', () {
      final plan = _plan(
        boardOf(_choices(2), options: const BoardOptions(showsRecent: true)),
        area: const Size(288, 455),
      );
      expect(plan.buttons, [
        BoardButton.back,
        BoardButton.place,
        BoardButton.recent,
      ]);
      expect(plan.fits(12), isFalse);
      expect(plan.layoutFor(12).places, greaterThanOrEqualTo(6));
    });
  });

  test('with a set number, all choices keep their row and column when one more '
      'needs the first further page', () {
    for (final area in [..._areas, ..._windows]) {
      for (final number in BoardOptions.pageSizes) {
        final options = BoardOptions(choicesPerPage: number);
        BoardPlan plan(int count) =>
            _plan(boardOf(_choices(count), options: options), area: area);
        final one = plan(1).layoutFor(1);
        final reason = '$number on $area';
        if (one.places == 24) continue;
        final more = plan(one.places + 1);
        expect(more.turns, isTrue, reason: reason);
        final layout = more.layoutFor(one.places + 1);
        expect(
          (layout.places, layout.columns, layout.rows),
          (one.places, one.columns, one.rows),
          reason: reason,
        );
        if (_areas.contains(area)) {
          expect(plan(one.places).turns, isFalse, reason: reason);
          expect(
            layout.cellSize.shortestSide,
            greaterThan(one.cellSize.shortestSide * 0.7),
            reason: '$reason: only a little smaller',
          );
        }
      }
    }
  });

  test('in a window of any size, every choice can be reached and is large '
      'enough', () {
    final quickAnswers = _choices(4, prefix: 'q');
    for (final area in _windows) {
      for (final number in [null, ...BoardOptions.pageSizes]) {
        for (final hasButtons in [false, true]) {
          for (final quick in [0, 1, 4]) {
            for (var count = 1; count <= 24; count++) {
              final plan = _plan(
                boardOf(
                  _choices(count),
                  quickAnswers: quickAnswers.sublist(0, quick),
                  options: BoardOptions(
                    choicesPerPage: number,
                    showsFavorites: hasButtons,
                    showsClear: hasButtons,
                  ),
                ),
                area: area,
              );
              final layout = plan.layoutFor(count);
              final canBeReached =
                  layout.places >= count || (plan.turns && layout.places > 0);
              final isLargeEnough =
                  layout.cellSize.shortestSide >= BoardPlan.minCellExtent;
              if (canBeReached && isLargeEnough) continue;
              fail(
                '$count choices, $number wanted, in $area with $quick quick '
                'answers, buttons $hasButtons: ${layout.places} places of '
                '${layout.cellSize}, turns ${plan.turns}',
              );
            }
          }
        }
      }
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

  test('a page never has more choices than asked for, nor smaller ones than '
      'can be touched', () {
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
          final layout = plan.layoutFor(24);
          final reason = '$wanted on $area, message $showsMessage';
          expect(layout.places, inInclusiveRange(1, wanted), reason: reason);
          expect(
            layout.cellSize.shortestSide,
            greaterThanOrEqualTo(BoardPlan.minCellExtent),
            reason: reason,
          );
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
        plan(choices, const Size(720, 932)).layoutFor(24).places,
        choices,
        reason: 'a tablet has space for $choices',
      );
    }
    expect(plan(12, const Size(358, 731)).layoutFor(24).places, 12);
    expect(plan(24, const Size(288, 455)).layoutFor(24).places, lessThan(12));
  });

  test('where fewer fit than were asked for, a page has as many as stay large '
      'enough', () {
    for (final area in _areas) {
      for (final wanted in BoardOptions.pageSizes) {
        final plan = _plan(
          boardOf(_choices(24), options: BoardOptions(choicesPerPage: wanted)),
          area: area,
        );
        final places = plan.layoutFor(24).places;
        if (places == wanted) continue;
        final oneMore = BoardGridLayout.largest(
          choices: places + 1,
          area: plan.frame.grid.size,
          spacing: _spacingOf(area),
        );
        expect(
          oneMore.cellSize.shortestSide,
          lessThan(BoardPlan.minCellExtent),
          reason: '$wanted on $area',
        );
      }
    }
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
    expect(few.layoutFor(1).cellSize, many.layoutFor(6).cellSize);
    expect(few.layoutFor(1).columns, many.layoutFor(6).columns);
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
