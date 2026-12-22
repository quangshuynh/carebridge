import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../application/board_controller.dart';
import '../../domain/board/board.dart';
import '../../domain/board/board_page.dart';
import 'board_frame.dart';
import 'board_grid_layout.dart';

/// The buttons a board may have besides its choices, in their order.
enum BoardButton {
  back,

  /// Not a button: shows which page is open.
  place,
  favorites,
  recent,
  clear,
  previous,
  next,
}

/// What a board offers on a screen of one size, and where. It is the same on
/// every page: a button that has nothing to do at the moment is turned off
/// rather than taken away.
@immutable
class BoardPlan {
  const BoardPlan._({
    required this.frame,
    required this.buttons,
    required this.pageLayout,
  });

  factory BoardPlan.of(
    Board board, {
    required Size area,
    required double spacing,
    required bool showsMessage,
  }) {
    final options = board.options;
    final pages = BoardPage.openOn(board);

    BoardPlan plan({required bool turns}) {
      final buttons = [
        if (pages.length > 1) BoardButton.back,
        if (pages.length > 1 || turns) BoardButton.place,
        if (options.showsFavorites) BoardButton.favorites,
        if (options.showsRecent) BoardButton.recent,
        if (options.showsClear) BoardButton.clear,
        if (turns) ...[BoardButton.previous, BoardButton.next],
      ];
      final frame = BoardFrame.resolve(
        area: area,
        spacing: spacing,
        showsMessage: showsMessage,
        quickAnswers: board.slotsIn(BoardPlace.quickAnswers).length,
        buttons: buttons.length,
        endsWithPair: turns,
      );
      return BoardPlan._(
        frame: frame,
        buttons: buttons,
        pageLayout: switch (options.choicesPerPage) {
          null => null,
          final choices => _page(choices, frame.grid.size, spacing),
        },
      );
    }

    final turning = plan(turns: true);
    final places = turning.pageLayout?.places;
    if (places == null) return plan(turns: false);
    int placesOn(BoardPage page) => page == BoardPage.recent
        ? BoardController.maxRecent
        : page.slotsOn(board).length;
    return pages.any((page) => placesOn(page) > places)
        ? turning
        : plan(turns: false);
  }

  static BoardGridLayout _page(int choices, Size area, double spacing) {
    BoardGridLayout page(double minCellExtent) => BoardGridLayout.page(
      choices: choices,
      area: area,
      spacing: spacing,
      minCellExtent: minCellExtent,
    );
    final layout = page(minCellExtent);
    return layout.places < math.min(choices, _enoughChoices)
        ? page(minCellExtentOnSmallScreen)
        : layout;
  }

  /// The smallest choice on a page with a fixed number of choices.
  static const minCellExtent = 96.0;

  /// The smallest on a screen that would otherwise show fewer than
  /// [_enoughChoices]: still a large target, with fewer pages to turn.
  static const minCellExtentOnSmallScreen = 84.0;
  static const _enoughChoices = 6;

  final BoardFrame frame;
  final List<BoardButton> buttons;

  /// The grid every page has when the caregiver fixed the number of choices
  /// on one. Null when each page shows all of its choices at once.
  final BoardGridLayout? pageLayout;
}
