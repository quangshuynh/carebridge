// Moving a choice to another place on its board: which places are offered,
// why others are not, and what is saved.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/presentation/choices/choice_detail_screen.dart';
import 'package:carebridge/presentation/choices/move_choice_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _move = Key('choice-move-place');
const _choiceStatus = Key('choice-status');

/// Home: tea, play, rest. In play: ball and outside. In outside: park.
final _board = boardOf(
  [
    englishChoice('tea'),
    englishChoice(
      'play',
      inside: [
        englishChoice('ball'),
        englishChoice('outside', inside: [englishChoice('park')]),
      ],
    ),
    englishChoice('rest'),
  ],
  quickAnswers: [englishChoice('yes')],
);

List<BoardChoice> _many(int count, String name) => [
  for (var i = 1; i <= count; i++) englishChoice('$name-$i'),
];

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  /// Opens the page that moves the choice at the end of [path], through the
  /// folders before it.
  Future<void> open(
    WidgetTester tester,
    Board board, {
    required List<String> path,
  }) async {
    store = FakeBoardLibraryStore(libraryOf(const []).withBoard(board));
    // Tall enough to show every place at once.
    await pumpCareBridge(
      tester,
      size: const Size(390, 3600),
      boardStore: store,
    );
    await openEditor(tester);
    for (final folder in path.take(path.length - 1)) {
      await openFolder(tester, folder);
    }
    await openChoice(tester, path.last);
    await tapIn(tester, detailList, _move);
    expect(find.byType(MoveChoiceScreen), findsOneWidget);
  }

  String saved() => outline(store.saved!.active.choices);

  String label(WidgetTester tester, String place) =>
      tester.getSemantics(find.byKey(Key('place-$place'))).label;

  testWidgets('every place is listed with where it is, and the one the choice '
      'is in is marked in words', (tester) async {
    await open(tester, _board, path: ['play', 'ball']);
    expect(
      [
        for (final place in [
          'home',
          'quick-answers',
          'folder-play',
          'folder-outside',
        ])
          label(tester, place),
      ],
      [
        'First page.',
        'Quick answers.',
        'play. On the first page. It is here now.',
        'outside. In “play”.',
      ],
    );
    expect(find.text('It is here now'), findsOneWidget);
    expect(canPress(tester, const Key('place-folder-play')), isFalse);
    expect(
      tester.getSemantics(find.byKey(const Key('place-home'))),
      isSemantics(
        label: 'First page.',
        isButton: true,
        hasEnabledState: true,
        isEnabled: true,
        hasTapAction: true,
        onTapHint: 'move it here',
      ),
    );
  });

  testWidgets('a choice goes to the end of the place picked, and undoing it '
      'puts it back exactly', (tester) async {
    await open(tester, _board, path: ['tea']);
    await tapIn(tester, placeList, const Key('place-folder-outside'));
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
    expect(saved(), 'play(ball outside(park tea)) rest');
    expect(statusText(tester, _choiceStatus), 'Moved. In “outside”.');

    await undo(tester);
    expect(store.saved!.active, _board);
    expect(statusText(tester, _choiceStatus), startsWith('Undone.'));
  });

  testWidgets('after moving, the page looks the same until it has '
      'closed', (tester) async {
    await open(tester, _board, path: ['tea']);
    await tester.tap(find.byKey(const Key('place-folder-play')));
    await checkUntilClosed(tester, MoveChoiceScreen, () {
      expect(label(tester, 'home'), 'First page. It is here now.');
      expect(label(tester, 'folder-play'), 'play. On the first page.');
      expect(find.byKey(const Key('place-status')), findsNothing);
    });
    expect(saved(), 'play(ball outside(park) tea) rest');
  });

  testWidgets('a folder moves with everything inside it', (tester) async {
    await open(tester, _board, path: ['play', 'outside']);
    await tapIn(tester, placeList, const Key('place-home'));
    expect(saved(), 'tea play(ball) rest outside(park)');
    expect(statusText(tester, _choiceStatus), 'Moved. On the first page.');
  });

  testWidgets('a choice becomes a quick answer', (tester) async {
    await open(tester, _board, path: ['rest']);
    await tapIn(tester, placeList, const Key('place-quick-answers'));
    expect(saved(), 'tea play(ball outside(park))');
    expect(outline(store.saved!.active.quickAnswers), 'yes rest');
    expect(statusText(tester, _choiceStatus), 'Moved. In the quick answers.');
  });

  testWidgets('a hidden folder says that nothing in it is on the board, and '
      'can still be picked', (tester) async {
    await open(
      tester,
      _board.withVisibility('play', visible: false),
      path: ['tea'],
    );
    const hidden = 'Not on the board because “play” is hidden';
    expect(label(tester, 'folder-play'), 'play. On the first page. $hidden.');
    expect(label(tester, 'folder-outside'), 'outside. In “play”. $hidden.');
    await tapIn(tester, placeList, const Key('place-folder-play'));
    expect(
      tester.widget<Text>(find.byKey(const Key('choice-place'))).data,
      'In “play”, position 3 of 3. $hidden.',
    );
  });

  const full = 'Full: it holds at most 24 choices.';
  const inside = 'A folder cannot go inside itself.';
  const tooDeep = 'There can be at most 3 folders inside each other.';
  const onlyShown =
      'This is the only choice shown on the first page, so it has to stay '
      'there.';
  for (final (reason, board, path, places) in [
    (
      'four quick answers are the most there can be',
      _board.copyWith(quickAnswers: _many(4, 'answer')),
      ['tea'],
      {'quick-answers': 'Full: it holds at most 4 choices.'},
    ),
    (
      'a page that is full takes no more, hidden choices included',
      boardOf([
        englishChoice('tea'),
        englishChoice('food', inside: _many(24, 'dish')),
      ]).withVisibility('dish-7', visible: false),
      ['tea'],
      {'folder-food': full},
    ),
    (
      'a folder cannot go inside itself, however deep',
      _board,
      ['play'],
      {'folder-play': inside, 'folder-outside': inside},
    ),
    (
      'a folder cannot be a quick answer',
      _board,
      ['play'],
      {'quick-answers': 'A quick answer cannot open more choices.'},
    ),
    (
      'folders can only be three deep, counting those inside the one moved',
      boardOf([
        englishChoice(
          'one',
          inside: [
            englishChoice('two', inside: [englishChoice('three', inside: [])]),
          ],
        ),
        englishChoice('play', inside: [englishChoice('outside', inside: [])]),
      ]),
      ['play'],
      {'folder-two': tooDeep, 'folder-three': tooDeep},
    ),
    (
      'the only choice shown on the first page has to stay there',
      boardOf([
        englishChoice('tea'),
        englishChoice('play', isVisible: false, inside: const []),
      ]),
      ['tea'],
      {'quick-answers': onlyShown, 'folder-play': onlyShown},
    ),
  ]) {
    testWidgets('$reason, and the page says so', (tester) async {
      await open(tester, board, path: path);
      for (final MapEntry(key: place, value: why) in places.entries) {
        final row = find.byKey(Key('place-$place'));
        expect(
          find.descendant(of: row, matching: find.text(why)),
          findsOneWidget,
          reason: place,
        );
        expect(label(tester, place), endsWith(why));
        expect(
          tester.getSemantics(row),
          isSemantics(hasEnabledState: true, isEnabled: false),
          reason: place,
        );
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(MoveChoiceScreen), findsOneWidget);
      }
      expect(store.saveCount, 0);
    });
  }

  testWidgets('a folder can move beside others when it fits', (tester) async {
    await open(
      tester,
      boardOf([
        englishChoice('one', inside: [englishChoice('two', inside: [])]),
        englishChoice('play', inside: [englishChoice('ball')]),
      ]),
      path: ['play'],
    );
    await tapIn(tester, placeList, const Key('place-folder-two'));
    expect(saved(), 'one(two(play(ball)))');
  });

  testWidgets('when saving fails nothing moves, and the page stays to try '
      'again', (tester) async {
    await open(tester, _board, path: ['tea']);
    store.saveError = StateError('disk full');
    await tapIn(tester, placeList, const Key('place-folder-play'));
    expect(find.byType(MoveChoiceScreen), findsOneWidget);
    expect(
      statusText(tester, const Key('place-status')),
      'This change could not be saved. Nothing changed. Try again.',
    );
    expect(store.saved!.active, _board);

    store.saveError = null;
    await tapIn(tester, placeList, const Key('place-folder-play'));
    expect(saved(), 'play(ball outside(park) tea) rest');
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
  });

  testWidgets('pressing twice moves the choice once and leaves one page', (
    tester,
  ) async {
    await open(tester, _board, path: ['tea']);
    store.pendingSave = Completer();
    await tester.tap(find.byKey(const Key('place-folder-play')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('place-folder-outside')));
    await tester.pump();
    store.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(store.saveCount, 1);
    expect(saved(), 'play(ball outside(park) tea) rest');
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
  });

  testWidgets('a keyboard reaches the places that can be picked and skips '
      'the others', (tester) async {
    await open(tester, _board, path: ['play', 'ball']);
    await tabTo(tester, const Key('place-quick-answers'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    // Not the folder it is in now.
    expect(hasFocus(tester, const Key('place-folder-outside')), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(saved(), 'tea play(outside(park ball)) rest');
  });

  testWidgets('a choice that has gone meanwhile leaves a page that says '
      'so', (tester) async {
    await open(tester, _board, path: ['tea']);
    final library = careBridge(tester).library;
    await library.edit(_board.id, (board) => board.withRemoved('tea'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('place-missing')), findsOneWidget);
    await undo(tester);
    expect(find.byKey(const Key('place-folder-play')), findsOneWidget);
  });
}
