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
    required this._spacing,
    this._everyPage,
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
      return BoardPlan._(
        frame: BoardFrame.resolve(
          area: area,
          spacing: spacing,
          showsMessage: showsMessage,
          quickAnswers: board.slotsIn(BoardPlace.quickAnswers).length,
          buttons: buttons.length,
          endsWithPair: turns,
        ),
        buttons: buttons,
        spacing: spacing,
      );
    }

    final calm = plan(turns: false);
    final turning = plan(turns: true);
    if (options.choicesPerPage case final number?) {
      // The places are those there are with the buttons to turn pages, so all
      // choices keep theirs when one more needs the first further page.
      final places = turning._page(number);
      final needsMore = pages.any((page) {
        final choices = page == BoardPage.recent
            ? BoardController.maxRecent
            : page.slotsOn(board).length;
        return choices > places.places;
      });
      final withoutTurning = calm._with(places);
      // In a window of an unusual shape, only the other plan has room for
      // these places.
      return needsMore || !withoutTurning._isLargeEnough
          ? turning._with(places)
          : withoutTurning;
    }
    // As many recent choices as fit are enough. They are not worth buttons
    // that every other page would have as well.
    final needsMore = pages.any(
      (page) =>
          page != BoardPage.recent && !calm.fits(page.slotsOn(board).length),
    );
    return needsMore ? turning : calm;
  }

  /// The smallest a choice gets, still a large target. Where more are wanted
  /// than fit at this size, there are further pages.
  static const minCellExtent = 84.0;

  final BoardFrame frame;
  final List<BoardButton> buttons;
  final double _spacing;

  /// The grid of every page alike, when a caregiver chose a number of
  /// choices.
  final BoardGridLayout? _everyPage;

  BoardPlan _with(BoardGridLayout places) => BoardPlan._(
    frame: frame,
    buttons: buttons,
    spacing: _spacing,
    everyPage: places.filling(frame.grid.size, spacing: _spacing),
  );

  bool get _isLargeEnough =>
      (_everyPage?.cellSize.shortestSide ?? 0) >= minCellExtent;

  /// Whether pages can be turned.
  bool get turns => buttons.contains(BoardButton.next);

  /// Whether a page with [choices] choices shows them all at once.
  bool fits(int choices) => layoutFor(choices).places >= choices;

  /// The grid of a page with [choices] choices. When it has fewer places, the
  /// other choices follow on the page after it.
  BoardGridLayout layoutFor(int choices) {
    if (_everyPage case final layout?) return layout;
    final most = _page(choices);
    if (most.places >= choices || !turns) return most;
    // As few pages as possible, and the choices as large as they fit on those.
    final pages = (choices / most.places).ceil();
    return BoardGridLayout.largest(
      choices: (choices / pages).ceil(),
      area: frame.grid.size,
      spacing: _spacing,
    );
  }

  /// As many of [choices] choices as fit on one page.
  BoardGridLayout _page(int choices) => BoardGridLayout.page(
    choices: choices,
    area: frame.grid.size,
    spacing: _spacing,
    minCellExtent: minCellExtent,
  );
}
