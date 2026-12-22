// The ring that shows where a keyboard or switch is: always whole, and never
// over the words or pictures of anything on the board.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/sdk_fonts.dart';

final _ring = find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) => const {
      'focus-ring',
      'choice-focus-ring',
      'stop-focus-ring',
    }.contains(value),
    _ => false,
  },
);

/// The part of the screen in which [box] is painted.
Rect _paintedArea(RenderObject box, Rect screen) {
  var area = screen;
  var child = box;
  while (child.parent != null) {
    final parent = child.parent!;
    final clip = parent.describeApproximatePaintClip(child);
    if (clip != null) {
      area = area.intersect(
        MatrixUtils.transformRect(parent.getTransformTo(null), clip),
      );
    }
    child = parent;
  }
  return area.inflate(0.01);
}

/// Everything on the board that can be pressed, and the message.
Map<String, Rect> _controls(WidgetTester tester, Board board) => {
  for (final key in [
    for (final choice in board.everyChoice) 'choice-${choice.id}',
    for (final button in ['back', 'favorites', 'recent', 'clear', 'next'])
      'board-$button',
    'board-previous',
    'settings-button',
    'confirmation-banner',
  ])
    if (find.byKey(Key(key)).evaluate().isNotEmpty)
      key: tester.getRect(find.byKey(Key(key))),
};

void main() {
  setUpAll(loadSdkFonts);

  final everyday = ReadyMadeBoards.build(
    ReadyMadeBoard.everyday,
    name: 'Home',
    languages: const BoardLanguages(
      shown: [BoardLanguage.vietnamese, BoardLanguage.english],
      spoken: [BoardLanguage.vietnamese],
    ),
    self: VietnameseSelf.con,
  );
  final boards = {
    'the original board': ReadyMadeBoards.originalLibrary().active,
    'a board with every button': everyday.withOptions(
      const BoardOptions(
        choicesPerPage: 6,
        showsFavorites: true,
        showsRecent: true,
        showsClear: true,
      ),
    ),
  };
  for (final MapEntry(key: name, value: board) in boards.entries) {
    testWidgets('the ring is whole and covers nothing on $name', (
      tester,
    ) async {
      for (final size in const [
        // Too low for this board, which scrolls there.
        Size(320, 360),
        Size(320, 568),
        Size(390, 844),
        Size(844, 390),
        Size(768, 1024),
      ]) {
        await pumpCareBridge(
          tester,
          size: size,
          boardStore: FakeBoardLibraryStore(
            BoardLibrary(boards: [board], activeId: board.id),
          ),
        );
        final screen = Offset.zero & size;
        final reached = <String>{};
        for (var presses = 0; presses < 40; presses++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          // After the last control a keyboard leaves the app.
          if (_ring.evaluate().isEmpty) break;
          final ring = tester.getRect(_ring);
          final where = '$size: the ring at $ring';
          expect(
            _paintedArea(tester.renderObject(_ring), screen).intersect(ring),
            ring,
            reason: '$where is whole',
          );
          final controls = _controls(tester, board);
          final inside = [
            for (final MapEntry(:key, value: rect) in controls.entries)
              if (ring.intersect(rect) == rect) key,
          ];
          expect(inside, hasLength(1), reason: '$where is around one thing');
          if (!reached.add(inside.single)) break;
          for (final MapEntry(:key, value: rect) in controls.entries) {
            if (key == inside.single) continue;
            expect(ring.overlaps(rect), isFalse, reason: '$where covers $key');
          }
        }
        expect(
          reached,
          containsAll([
            for (final choice in [
              ...board.quickAnswers,
              ...board.choices.take(2),
            ])
              'choice-${choice.id}',
            'settings-button',
          ]),
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
