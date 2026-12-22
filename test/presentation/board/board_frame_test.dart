// Where the parts of the board go, over every size of screen and window.
import 'package:carebridge/presentation/board/board_frame.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

BoardFrame _frame(
  Size area, {
  bool showsMessage = true,
  int quickAnswers = 0,
  int buttons = 0,
}) => BoardFrame.resolve(
  area: area,
  spacing: area.shortestSide >= 550 ? 20 : 12,
  showsMessage: showsMessage,
  quickAnswers: quickAnswers,
  buttons: buttons,
);

/// Devices, without the space around the board.
const _phone = Size(358, 731);
const _smallPhone = Size(288, 455);
const _phoneLandscape = Size(718, 337);
const _smallPhoneLandscape = Size(536, 288);
const _tablet = Size(720, 932);
const _tabletLandscape = Size(976, 676);

void main() {
  test('nothing ever overlaps or sticks out, whatever the size of the '
      'window and whatever the board offers', () {
    for (var width = 220.0; width <= 1200; width += 49) {
      for (var height = 220.0; height <= 1300; height += 54) {
        for (final showsMessage in [true, false]) {
          for (var quickAnswers = 0; quickAnswers <= 4; quickAnswers++) {
            for (var buttons = 0; buttons <= 7; buttons++) {
              final frame = _frame(
                Size(width, height),
                showsMessage: showsMessage,
                quickAnswers: quickAnswers,
                buttons: buttons,
              );
              final reason =
                  '$width x $height, message $showsMessage, '
                  '$quickAnswers quick answers, $buttons buttons';
              final parts = frame.everyPart.toList();
              final whole = (Offset.zero & frame.size).inflate(0.01);
              expect(frame.size.width, width, reason: reason);
              for (final (i, part) in parts.indexed) {
                expect(
                  whole.contains(part.topLeft) &&
                      whole.contains(part.bottomRight),
                  isTrue,
                  reason: '$reason: $part',
                );
                for (final other in parts.skip(i + 1)) {
                  expect(
                    part.deflate(0.01).overlaps(other),
                    isFalse,
                    reason: '$reason: $part and $other',
                  );
                }
              }
              expect(frame.quickAnswers, hasLength(quickAnswers));
              expect(frame.buttons, hasLength(buttons));
              expect(frame.corner.shortestSide, closeTo(56, 0.01));
              expect(
                frame.grid.shortestSide,
                greaterThanOrEqualTo(110),
                reason: reason,
              );
              for (final part in frame.quickAnswers) {
                expect(
                  part.shortestSide,
                  greaterThanOrEqualTo(48),
                  reason: reason,
                );
              }
              for (final part in frame.buttons) {
                expect(
                  part.shortestSide,
                  greaterThanOrEqualTo(64),
                  reason: reason,
                );
              }
            }
          }
        }
      }
    }
  });

  test('on phones and tablets everything fits without scrolling, even when '
      'the board offers all it can', () {
    for (final area in [
      _phone,
      _smallPhone,
      _phoneLandscape,
      _smallPhoneLandscape,
      _tablet,
      _tabletLandscape,
    ]) {
      for (final buttons in [0, 2, 4, 7]) {
        for (final showsMessage in [true, false]) {
          final frame = _frame(
            area,
            showsMessage: showsMessage,
            quickAnswers: 4,
            buttons: buttons,
          );
          expect(frame.size, area, reason: '$area with $buttons buttons');
          expect(
            frame.message.height,
            greaterThanOrEqualTo(showsMessage ? 80 : 56),
            reason: '$area with $buttons buttons',
          );
        }
      }
    }
  });

  test('the original board is laid out as it always was', () {
    final phone = _frame(_phone);
    expect(phone.message, const Rect.fromLTWH(0, 0, 290, 102.34));
    expect(phone.grid.top, 102.34 + 12);
    expect(phone.grid.bottom, _phone.height);
    expect(phone.grid.width, _phone.width);
    expect(phone.corner.right, _phone.width);

    final landscape = _frame(_phoneLandscape);
    expect(landscape.message.width, 718 * 0.28);
    expect(landscape.message.bottom, 337 - 56 - 12);
    expect(landscape.corner.center.dx, landscape.message.center.dx);
    expect(landscape.corner.bottom, 337);
    expect(
      landscape.grid,
      Rect.fromLTRB(landscape.message.right + 12, 0, 718, 337),
    );
  });

  test('the last two buttons stay side by side when they belong together', () {
    for (final area in [
      _phone,
      _smallPhone,
      _phoneLandscape,
      _smallPhoneLandscape,
      _tablet,
      _tabletLandscape,
    ]) {
      for (var buttons = 2; buttons <= 7; buttons++) {
        for (final showsMessage in [true, false]) {
          final frame = BoardFrame.resolve(
            area: area,
            spacing: 12,
            showsMessage: showsMessage,
            quickAnswers: 4,
            buttons: buttons,
            endsWithPair: true,
          );
          final [previous, next] = frame.buttons.sublist(buttons - 2);
          final reason = '$area with $buttons buttons, message $showsMessage';
          final isOneColumn = frame.message.width < 2 * 64;
          if (isOneColumn) {
            expect(next.top, greaterThan(previous.top), reason: reason);
          } else {
            expect(next.top, previous.top, reason: reason);
            expect(next.left, greaterThan(previous.left), reason: reason);
          }
        }
      }
    }
  });

  test('without the message the choices get its space', () {
    for (final area in [_phone, _phoneLandscape, _tablet]) {
      final shown = _frame(area).grid;
      final hidden = _frame(area, showsMessage: false).grid;
      expect(
        hidden.width * hidden.height,
        greaterThan(shown.width * shown.height * 1.05),
        reason: '$area',
      );
    }
  });

  test('quick answers and buttons stay at the edge nearest the hands', () {
    final portrait = _frame(_phone, quickAnswers: 4, buttons: 2);
    for (final part in portrait.quickAnswers) {
      expect(part.top, greaterThan(portrait.grid.bottom));
      expect(part.bottom, lessThan(portrait.buttons.first.top));
    }
    expect(portrait.buttons.last.bottom, closeTo(_phone.height, 0.01));
    final landscape = _frame(_phoneLandscape, quickAnswers: 4, buttons: 2);
    for (final part in landscape.quickAnswers) {
      expect(part.left, greaterThan(landscape.grid.right));
    }
  });
}
