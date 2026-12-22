// The list of choices in one place of a board: the first page, the quick
// answers, or inside a folder.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/caregiver_route.dart';
import 'package:carebridge/presentation/choices/choice_detail_screen.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _status = Key('choices-status');

final _choices = [
  englishChoice('tea'),
  englishChoice(
    'food',
    inside: [englishChoice('rice'), englishChoice('soup', isVisible: false)],
  ),
  englishChoice('play', inside: const []),
];

Future<FakeBoardLibraryStore> _open(
  WidgetTester tester,
  Board board, {
  List<Board> others = const [],
}) async {
  final store = FakeBoardLibraryStore(
    BoardLibrary(boards: [board, ...others], activeId: board.id),
  );
  // Tall enough to show the whole list at once.
  await pumpCareBridge(tester, size: const Size(390, 3600), boardStore: store);
  await openEditor(tester);
  return store;
}

/// Opens the list of a board that is not in use, as the page with all boards
/// does.
Future<void> _openBoard(WidgetTester tester, String boardId) async {
  final app = careBridge(tester);
  final context = tester.element(find.byType(ChoicesEditorScreen));
  Navigator.of(context).push(
    caregiverRoute<void>(
      context,
      (context) => ChoicesEditorScreen(app: app, boardId: boardId),
    ),
  );
  await tester.pumpAndSettle();
}

String _label(WidgetTester tester, String id) =>
    tester.getSemantics(find.byKey(Key('choices-row-$id'))).label;

List<String> _rowsOnPage(WidgetTester tester) => [
  for (final row
      in find
          .byWidgetPredicate(
            (widget) => switch (widget.key) {
              ValueKey(value: final String key) => key.startsWith(
                'choices-row-',
              ),
              _ => false,
            },
          )
          .evaluate())
    (row.widget.key! as ValueKey<String>).value.substring(
      'choices-row-'.length,
    ),
];

void main() {
  setUpAll(loadSdkFonts);

  testWidgets('a folder says that it is one and how many choices are '
      'inside, in words and to a screen reader', (tester) async {
    await _open(tester, boardOf(_choices));
    expect(find.text('Folder with 2 choices'), findsOneWidget);
    expect(find.text('Empty folder'), findsOneWidget);
    expect(
      _label(tester, 'food'),
      'food. Says: I want food. Folder with 2 choices. On the board. '
      'Position 2 of 3.',
    );
    expect(
      _label(tester, 'tea'),
      'tea. Says: I want tea. On the board. Position 1 of 3.',
    );
  });

  testWidgets('a folder that says nothing is not said to say its '
      'phrase', (tester) async {
    await _open(
      tester,
      boardOf(_choices).withFolderSpeech('food', saysPhrase: false),
    );
    expect(
      _label(tester, 'food'),
      'food. Folder with 2 choices. On the board. Position 2 of 3.',
    );
    expect(find.text('I want food.'), findsNothing);
    expect(find.text('I want tea.'), findsOneWidget);
  });

  testWidgets('the list inside a folder says which one it is, and going back '
      'leads one step up', (tester) async {
    await _open(tester, boardOf(_choices));
    await openFolder(tester, 'food');
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('food')),
      findsOneWidget,
    );
    expect(
      find.text('These choices open from “food” on the board.'),
      findsOneWidget,
    );
    expect(_rowsOnPage(tester), ['rice', 'soup']);
    expect(
      _label(tester, 'soup'),
      'soup. Says: I want soup. Hidden from the board. Position 2 of 2.',
    );
    for (final key in [
      'choices-quick-answers',
      'choices-favorites',
      'choices-restore-original',
    ]) {
      expect(find.byKey(Key(key)), findsNothing, reason: key);
    }

    await goBack(tester);
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
    await goBack(tester);
    expect(_rowsOnPage(tester), ['tea', 'food', 'play']);
    await openFolder(tester, 'food');
    await backToBoard(tester, editorList, const Key('choices-back-to-board'));
  });

  testWidgets('nothing in a hidden folder is said to be on the board', (
    tester,
  ) async {
    await _open(
      tester,
      boardOf(_choices).withVisibility('food', visible: false),
    );
    await openFolder(tester, 'food');
    expect(
      find.text('Not on the board because “food” is hidden.'),
      findsOneWidget,
    );
    expect(
      _label(tester, 'rice'),
      'rice. Says: I want rice. Not on the board because “food” is hidden. '
      'Position 1 of 2.',
    );
    expect(_label(tester, 'soup'), contains('Hidden from the board.'));

    await openChoice(tester, 'rice');
    expect(
      tester.widget<Text>(find.byKey(const Key('choice-place'))).data,
      'In “food”, position 1 of 2. '
      'Not on the board because “food” is hidden.',
    );
  });

  testWidgets('an empty folder says so and can be filled', (tester) async {
    await _open(tester, boardOf(_choices));
    await openFolder(tester, 'play');
    expect(find.text('There are no choices here yet.'), findsOneWidget);
    expect(canPress(tester, const Key('choices-add')), isTrue);
    expect(canPress(tester, const Key('choices-add-ready')), isTrue);
    expect(find.byKey(const Key('choices-full')), findsNothing);
  });

  testWidgets('a board is named only when there are several, and one that is '
      'not in use says so without changing the board', (tester) async {
    final store = await _open(
      tester,
      boardOf(_choices, name: 'Home'),
      others: [boardOf(const [], id: 'board-2', name: 'School')],
    );
    expect(find.text('Board: Home'), findsOneWidget);
    await _openBoard(tester, 'board-2');
    expect(
      find.text('Board: School\nThis board is not in use now.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('choices-empty')), findsOneWidget);

    await tapIn(tester, editorList, const Key('choices-restore-original'));
    await tester.tap(find.byKey(const Key('restore-original-confirm')));
    await tester.pumpAndSettle();
    expect(statusText(tester, _status), 'Saved. This board is not in use now.');
    expect(
      store.saved!.byId('board-2')!.choices,
      ReadyMadeBoards.originalChoices(),
    );
    expect(outline(store.saved!.active.choices), 'tea food(rice soup) play()');
    expect(boardController(tester).board, store.saved!.active);
  });

  testWidgets('one board is not named', (tester) async {
    await _open(tester, boardOf(_choices, name: 'Home'));
    expect(find.byKey(const Key('choices-board')), findsNothing);
  });

  group('nothing can be added', () {
    List<BoardChoice> many(int count, String name) => [
      for (var i = 0; i < count; i++) englishChoice('$name-$i'),
    ];

    Future<String> reason(WidgetTester tester) async {
      await reveal(tester, editorList, find.byKey(const Key('choices-full')));
      expect(canPress(tester, const Key('choices-add')), isFalse);
      expect(canPress(tester, const Key('choices-add-ready')), isFalse);
      return tester.widget<Text>(find.byKey(const Key('choices-full'))).data!;
    }

    testWidgets('to a folder that is full, hidden choices included', (
      tester,
    ) async {
      await _open(
        tester,
        boardOf([englishChoice('food', inside: many(24, 'dish'))])
            .withVisibility('dish-3', visible: false),
      );
      expect(find.byKey(const Key('choices-full')), findsNothing);
      await openFolder(tester, 'food');
      expect(
        await reason(tester),
        'This page holds at most 24 choices, hidden ones included. Move or '
        'delete one to make room.',
      );
    });

    testWidgets('to four quick answers', (tester) async {
      await _open(tester, boardOf(_choices, quickAnswers: many(4, 'answer')));
      await tapIn(tester, editorList, const Key('choices-quick-answers'));
      expect(
        await reason(tester),
        'There are 4 quick answers, the most there can be. Move or delete '
        'one to make room.',
      );
    });

    testWidgets('to a board that is full, wherever there is room', (
      tester,
    ) async {
      await _open(
        tester,
        boardOf([
          for (var i = 0; i < 8; i++)
            englishChoice('folder-$i', inside: many(24, 'inside-$i')),
        ]),
      );
      expect(
        await reason(tester),
        'This board holds at most 200 choices in all. Delete one to make '
        'room.',
      );
    });
  });

  testWidgets('the first page says what is in the quick answers, and that '
      'the favorites page is off', (tester) async {
    await _open(
      tester,
      boardOf(
        _choices,
        quickAnswers: [englishChoice('yes'), englishChoice('no')],
        favoriteIds: ['rice', 'tea'],
      ),
    );
    final quick = find.byKey(const Key('choices-quick-answers'));
    await reveal(tester, editorList, quick);
    expect(
      find.descendant(of: quick, matching: find.text('yes, no')),
      findsOneWidget,
    );
    final favorites = find.byKey(const Key('choices-favorites'));
    await reveal(tester, editorList, favorites);
    expect(
      find.descendant(of: favorites, matching: find.text('2 choices')),
      findsOneWidget,
    );
    expect(find.textContaining('The favorites page is off.'), findsOneWidget);

    await tapIn(tester, editorList, const Key('choices-quick-answers'));
    expect(_rowsOnPage(tester), ['yes', 'no']);
    await goBack(tester);
    expect(_rowsOnPage(tester), ['tea', 'food', 'play']);
  });

  testWidgets('a board without quick answers or favorites says so, and one '
      'that shows its favorites page does not say it is off', (tester) async {
    await _open(
      tester,
      boardOf(_choices, options: const BoardOptions(showsFavorites: true)),
    );
    for (final key in ['choices-quick-answers', 'choices-favorites']) {
      final link = find.byKey(Key(key));
      await reveal(tester, editorList, link);
      expect(
        find.descendant(of: link, matching: find.text('None yet')),
        findsOneWidget,
        reason: key,
      );
    }
    expect(find.textContaining('The favorites page is off.'), findsNothing);
  });

  testWidgets('restoring the original choices says that it can be undone, and '
      'undoing it brings everything back', (tester) async {
    final board = boardOf(
      _choices,
      quickAnswers: [englishChoice('yes')],
      favoriteIds: ['rice'],
    );
    final store = await _open(tester, board);
    await tapIn(tester, editorList, const Key('choices-restore-original'));
    expect(find.textContaining('You can undo this.'), findsOneWidget);
    // Everything but Food, which the original board has too.
    expect(find.textContaining('The 5 added choices'), findsOneWidget);
    await tester.tap(find.byKey(const Key('restore-original-confirm')));
    await tester.pumpAndSettle();
    final restored = store.saved!.active;
    expect(restored.choices, ReadyMadeBoards.originalChoices());
    expect(restored.quickAnswers, isEmpty);
    expect(restored.favoriteIds, isEmpty);
    expect(statusText(tester, _status), startsWith('Saved.'));

    await undo(tester);
    expect(store.saved!.active, board);
    expect(statusText(tester, _status), startsWith('Undone.'));
  });

  testWidgets('a page whose folder is gone says so and can bring it '
      'back', (tester) async {
    final store = await _open(tester, boardOf([englishChoice('tea')]));
    await openChoice(tester, 'tea');
    await tapIn(tester, detailList, const Key('choice-folder-switch'));
    await tapIn(tester, detailList, const Key('choice-inside'));
    await tapIn(tester, editorList, const Key('choices-add-ready'));
    await tapIn(tester, readyList, const Key('ready-milk'));
    await tester.tap(find.byKey(const Key('ready-add')));
    await tester.pumpAndSettle();
    expect(outline(store.saved!.active.choices), 'tea(milk)');

    await undo(tester);
    expect(find.byKey(const Key('choices-empty')), findsOneWidget);
    await undo(tester);
    expect(outline(store.saved!.active.choices), 'tea');
    expect(find.text('This folder is no longer on the board.'), findsOneWidget);
    expect(find.byKey(const Key('choices-add')), findsNothing);

    await redo(tester);
    await redo(tester);
    expect(_rowsOnPage(tester), ['milk']);
    expect(outline(store.saved!.active.choices), 'tea(milk)');
  });
}
