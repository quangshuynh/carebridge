import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Where the parts of the board go. It follows from the size of the screen
/// and from what the board offers, never from what was chosen or which page
/// is open, so nothing moves under a finger.
@immutable
class BoardFrame {
  const BoardFrame._({
    required this.size,
    required this.message,
    required this.corner,
    required this.grid,
    required this.quickAnswers,
    required this.buttons,
  });

  factory BoardFrame.resolve({
    required Size area,
    required double spacing,
    required bool showsMessage,
    required int quickAnswers,
    required int buttons,
    bool endsWithPair = false,
  }) {
    final parts = _Parts(
      area: area,
      spacing: spacing,
      showsMessage: showsMessage,
      quickAnswers: quickAnswers,
      buttons: buttons,
      endsWithPair: endsWithPair,
    );
    final isShort =
        area.width > area.height && area.height < sidePanelMaxHeight;
    if (!isShort) return parts.stacked();
    final beside = parts.sideBySide();
    return beside.grid.width >= minGridExtent ? beside : parts.stacked();
  }

  /// Below this height a landscape screen has everything else beside the
  /// choices, leaving them the full height.
  static const sidePanelMaxHeight = 560.0;

  /// The settings button.
  static const cornerExtent = 56.0;
  static const minButtonExtent = 64.0;
  static const minGridExtent = 110.0;

  /// The size of the whole board: as tall as the screen, or taller when a
  /// very small window has no room for everything and the board scrolls.
  final Size size;

  /// Shows what was chosen, or only holds the button that stops speech.
  final Rect message;

  /// The settings button, away from the choices.
  final Rect corner;
  final Rect grid;
  final List<Rect> quickAnswers;
  final List<Rect> buttons;

  Iterable<Rect> get everyPart => [
    message,
    corner,
    grid,
    ...quickAnswers,
    ...buttons,
  ];
}

class _Parts {
  const _Parts({
    required this.area,
    required this.spacing,
    required this.showsMessage,
    required this.quickAnswers,
    required this.buttons,
    required this.endsWithPair,
  });
  final Size area;
  final double spacing;
  final bool showsMessage;
  final int quickAnswers;
  final int buttons;

  /// Whether the last two buttons belong in one row.
  final bool endsWithPair;

  static const _corner = BoardFrame.cornerExtent;
  static const _button = BoardFrame.minButtonExtent;

  /// Between buttons, which belong together more than choices do.
  static const _buttonGap = 8.0;

  /// The message above the choices; quick answers and buttons below them.
  BoardFrame stacked() {
    final Size(:width, :height) = area;
    final messageHeight = showsMessage
        ? (height * 0.14).clamp(80.0, 136.0)
        : _corner;
    final quick = _Cells(
      count: quickAnswers,
      width: width,
      height: (height * 0.13).clamp(84.0, 130.0),
      gap: spacing,
      minWidth: 60,
    );
    final bar = _Cells(
      count: buttons,
      width: width,
      height: (height * 0.08).clamp(_button, 84.0),
      gap: _buttonGap,
      minWidth: _button,
      maxWidth: 168,
    );
    double withSpacing(double height) => height == 0 ? 0 : height + spacing;
    final gridTop = messageHeight + spacing;
    final gridHeight = math.max(
      BoardFrame.minGridExtent,
      height -
          gridTop -
          withSpacing(quick.totalHeight) -
          withSpacing(bar.totalHeight),
    );
    final quickTop = gridTop + gridHeight + spacing;
    final barTop = quickTop + withSpacing(quick.totalHeight);
    return BoardFrame._(
      size: Size(
        width,
        math.max(
          height,
          gridTop +
              gridHeight +
              withSpacing(quick.totalHeight) +
              withSpacing(bar.totalHeight),
        ),
      ),
      message: Rect.fromLTWH(0, 0, width - _corner - spacing, messageHeight),
      corner: Rect.fromLTWH(
        width - _corner,
        (messageHeight - _corner) / 2,
        _corner,
        _corner,
      ),
      grid: Rect.fromLTWH(0, gridTop, width, gridHeight),
      quickAnswers: quick.at(Offset(0, quickTop)),
      buttons: bar.at(Offset(0, barTop)),
    );
  }

  /// The message and buttons before the choices; quick answers after them.
  BoardFrame sideBySide() {
    final Size(:width, :height) = area;
    final quickWidth = (width * 0.12).clamp(84.0, 120.0);
    final quickHeight = math.max(
      56.0,
      (height - spacing * (quickAnswers - 1)) / math.max(1, quickAnswers),
    );
    final panel = _panel();
    final gridLeft = panel.width + spacing;
    final gridRight = quickAnswers == 0 ? width : width - quickWidth - spacing;
    return BoardFrame._(
      size: Size(
        width,
        [
          height,
          panel.height,
          quickAnswers * (quickHeight + spacing) - spacing,
        ].reduce(math.max),
      ),
      message: panel.message,
      corner: panel.corner,
      grid: Rect.fromLTRB(gridLeft, 0, gridRight, height),
      quickAnswers: [
        for (var i = 0; i < quickAnswers; i++)
          Rect.fromLTWH(
            width - quickWidth,
            i * (quickHeight + spacing),
            quickWidth,
            quickHeight,
          ),
      ],
      buttons: panel.buttons,
    );
  }

  /// The side panel. Its buttons, usually the settings button last, take as
  /// few columns as leave room for the message above them.
  ({double width, double height, Rect message, Rect corner, List<Rect> buttons})
  _panel() {
    final minWidth = showsMessage
        ? (area.width * 0.28).clamp(140.0, 280.0)
        : _corner;
    // Room for the picture and a phrase of three lines below it.
    final messageMinHeight = showsMessage ? 140.0 : _corner;
    final count = buttons + 1;
    late _Cells cells;
    late double messageHeight;
    for (var columns = 1; columns <= 4; columns++) {
      final fits = (minWidth + _buttonGap) ~/ (_button + _buttonGap);
      final perRow = math.max(columns, fits);
      cells = _Cells(
        count: count,
        width: math.max(minWidth, perRow * (_button + _buttonGap) - _buttonGap),
        height: buttons == 0 ? _corner : _button,
        gap: _buttonGap,
        minWidth: _button,
      );
      messageHeight = area.height - cells.totalHeight - spacing;
      if (messageHeight >= messageMinHeight) break;
    }
    messageHeight = math.max(messageHeight, messageMinHeight);
    final rects = cells.at(Offset(0, messageHeight + spacing));
    final height = rects.last.bottom;
    final splitsPair =
        endsWithPair && rects[count - 3].top != rects[count - 2].top;
    final corner = rects.removeAt(splitsPair ? count - 3 : count - 1);
    return (
      width: cells.width,
      height: height,
      message: Rect.fromLTWH(0, 0, cells.width, messageHeight),
      corner: Rect.fromCenter(
        center: corner.center,
        width: _corner,
        height: _corner,
      ),
      buttons: rects,
    );
  }
}

/// Equal cells in as few rows as keep them wide enough.
class _Cells {
  _Cells({
    required this.count,
    required this.width,
    required this.height,
    required this.gap,
    required double minWidth,
    double maxWidth = double.infinity,
  }) {
    if (count == 0) return;
    final fits = math.max(1, (width + gap) ~/ (minWidth + gap));
    _rows = (count / fits).ceil();
    _perRow = (count / _rows).ceil();
    _cellWidth = math.min(maxWidth, (width - gap * (_perRow - 1)) / _perRow);
  }
  final int count;
  final double width;
  final double height;
  final double gap;
  int _rows = 0;
  int _perRow = 0;
  double _cellWidth = 0;

  double get totalHeight => _rows == 0 ? 0 : _rows * (height + gap) - gap;

  /// The cells, centered when they do not fill the width.
  List<Rect> at(Offset topLeft) {
    final used = _perRow * (_cellWidth + gap) - gap;
    final left = topLeft.dx + (width - used) / 2;
    return [
      for (var i = 0; i < count; i++)
        Rect.fromLTWH(
          left + (i % _perRow) * (_cellWidth + gap),
          topLeft.dy + (i ~/ _perRow) * (height + gap),
          _cellWidth,
          height,
        ),
    ];
  }
}
