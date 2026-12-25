import 'package:flutter/widgets.dart';

/// Grid geometry that shows a number of choices at once, as large as the
/// space allows, so targets stay put instead of scrolling under a finger.
@immutable
class BoardGridLayout {
  const BoardGridLayout._({
    required this.places,
    required this.columns,
    required this.rows,
    required this.cellSize,
  });

  /// Picks the column count that gives the largest cells for [choices] choices
  /// in [area].
  factory BoardGridLayout.largest({
    required int choices,
    required Size area,
    required double spacing,
  }) {
    var bestColumns = 1;
    var bestSize = Size.zero;
    for (var columns = 1; columns <= choices; columns++) {
      final size = _cellSize(
        area,
        columns: columns,
        rows: (choices / columns).ceil(),
        spacing: spacing,
      );
      // Strictly larger only: among equals, fewer columns leave fewer gaps.
      if (size.shortestSide > bestSize.shortestSide + 0.5) {
        bestColumns = columns;
        bestSize = size;
      }
    }
    return BoardGridLayout._(
      places: choices,
      columns: bestColumns,
      rows: (choices / bestColumns).ceil(),
      cellSize: bestSize,
    );
  }

  /// As many of [choices] choices as fit in [area] without getting smaller
  /// than [minCellExtent], though at least one.
  factory BoardGridLayout.page({
    required int choices,
    required Size area,
    required double spacing,
    required double minCellExtent,
  }) {
    for (var places = choices; ; places--) {
      final layout = BoardGridLayout.largest(
        choices: places,
        area: area,
        spacing: spacing,
      );
      if (places <= 1 || layout.cellSize.shortestSide >= minCellExtent) {
        return layout;
      }
    }
  }

  static Size _cellSize(
    Size area, {
    required int columns,
    required int rows,
    required double spacing,
  }) => Size(
    (area.width - spacing * (columns - 1)) / columns,
    (area.height - spacing * (rows - 1)) / rows,
  );

  /// How many choices it was made for.
  final int places;
  final int columns;
  final int rows;
  final Size cellSize;

  /// The same places, filling another [area].
  BoardGridLayout filling(Size area, {required double spacing}) =>
      BoardGridLayout._(
        places: places,
        columns: columns,
        rows: rows,
        cellSize: _cellSize(
          area,
          columns: columns,
          rows: rows,
          spacing: spacing,
        ),
      );
}
