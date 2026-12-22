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
          final choices => BoardGridLayout.page(
            choices: choices,
            area: frame.grid.size,
            spacing: spacing,
            minCellExtent: minPageCellExtent,
          ),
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

  /// The smallest choice on a page with a fixed number of choices.
  static const minPageCellExtent = 96.0;

  final BoardFrame frame;
  final List<BoardButton> buttons;

  /// The grid every page has when the caregiver fixed the number of choices
  /// on one. Null when each page shows all of its choices at once.
  final BoardGridLayout? pageLayout;
}
