import 'package:carebridge/presentation/board/board_grid_layout.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  BoardGridLayout largest(Size area, {int choices = 6}) =>
      BoardGridLayout.largest(choices: choices, area: area, spacing: 12);

  BoardGridLayout page(Size area, {int choices = 6}) => BoardGridLayout.page(
    choices: choices,
    area: area,
    spacing: 12,
    minCellExtent: 120,
  );

  test('tall areas use two columns of three rows', () {
    final layout = largest(const Size(358, 620));
    expect((layout.columns, layout.rows), (2, 3));
  });

  test('wide areas use three columns of two rows', () {
    final layout = largest(const Size(620, 330));
    expect((layout.columns, layout.rows), (3, 2));
  });

  test('cells exactly fill the area', () {
    const area = Size(358, 620);
    for (final layout in [largest(area), page(area)]) {
      expect(layout.places, 6);
      expect(
        layout.cellSize.width * layout.columns + 12 * (layout.columns - 1),
        moreOrLessEquals(area.width),
      );
      expect(
        layout.cellSize.height * layout.rows + 12 * (layout.rows - 1),
        moreOrLessEquals(area.height),
      );
    }
  });

  test('a page has as many choices as fit without getting too small', () {
    // Two rows of 120 and the space between them are 252 high.
    expect(page(const Size(400, 252)).places, 6);
    expect(page(const Size(400, 251)).places, 3);
    expect(page(const Size(380, 251)).places, 2);
    expect(page(const Size(400, 252), choices: 24).places, 6);
    expect(page(const Size(400, 252), choices: 4).places, 4);
  });

  test('a page has at least one place, however little space there is', () {
    final layout = page(const Size(90, 60));
    expect(layout.places, 1);
    expect(layout.cellSize, const Size(90, 60));
  });

  test('an empty page has no rows', () {
    expect(largest(const Size(400, 400), choices: 0).rows, 0);
    expect(page(const Size(400, 400), choices: 0).places, 0);
  });
}
