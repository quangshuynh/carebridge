// Folders from the caregiver's side: made, filled, arranged, emptied, and
// deleted, with exactly the expected choices saved each time.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_page.dart';
import 'package:carebridge/presentation/choices/choice_detail_screen.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:carebridge/presentation/choices/favorites_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _listStatus = Key('choices-status');
const _choiceStatus = Key('choice-status');
const _folderSwitch = Key('choice-folder-switch');
const _saveFailed =
    'This change could not be saved. Nothing changed. Try again.';

/// Home: tea, play, rest. In play: ball, outside, and music, which is
/// hidden. In outside: park.
final _board = boardOf(
  [
    englishChoice('tea'),
    englishChoice(
      'play',
      inside: [
        englishChoice('ball'),
        englishChoice('outside', inside: [englishChoice('park')]),
        englishChoice('music', isVisible: false),
      ],
    ),
    englishChoice('rest'),
  ],
  favoriteIds: ['park', 'tea'],
);
const _outline = 'tea play(ball outside(park) music) rest';

/// Where the page of a choice says it is.
Future<String> _place(WidgetTester tester) async {
  final place = find.byKey(const Key('choice-place'));
  await reveal(tester, detailList, place);
  return tester.widget<Text>(place).data!;
}

Future<void> _moveTo(WidgetTester tester, String place) async {
  await tapIn(tester, detailList, const Key('choice-move-place'));
  await tapIn(tester, placeList, Key('place-$place'));
  expect(find.byType(ChoiceDetailScreen), findsOneWidget);
}

Future<void> _addReady(WidgetTester tester, List<String> ids) async {
  await tapIn(tester, editorList, const Key('choices-add-ready'));
  for (final id in ids) {
    await tapIn(tester, readyList, Key('ready-$id'));
  }
  await tester.tap(find.byKey(const Key('ready-add')));
  await tester.pumpAndSettle();
  expect(find.byType(ChoicesEditorScreen), findsOneWidget);
}

Future<void> _delete(WidgetTester tester) async {
  await tapIn(tester, detailList, const Key('choice-delete'));
  await tester.tap(find.byKey(const Key('choice-delete-confirm')));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  Future<void> open(WidgetTester tester, Board board) async {
    store = FakeBoardLibraryStore(libraryOf(const []).withBoard(board));
    await pumpCareBridge(tester, boardStore: store);
    await openEditor(tester);
  }

  String saved() => outline(store.saved!.active.choices);

  testWidgets('a caregiver makes a folder, fills it with made, ready-made, '
      'and moved choices, arranges them, and takes one out', (tester) async {
    await open(
      tester,
      boardOf([
        englishChoice('tea'),
        englishChoice('play'),
        englishChoice('park'),
      ]),
    );
    await openChoice(tester, 'play');
    await tapIn(tester, detailList, _folderSwitch);
    expect(saved(), 'tea play() park');

    await tapIn(tester, detailList, const Key('choice-inside'));
    await tapIn(tester, editorList, const Key('choices-add'));
    await fillForm(
      tester,
      label: 'Ball',
      phrase: 'I want to play ball.',
      icon: 'star',
      color: 'teal',
    );
    await tapIn(tester, formList, const Key('choice-save'));
    expect(saved(), 'tea play(custom-1) park');

    // Added in the order of the page, not the one they were marked in.
    await _addReady(tester, ['drawing', 'book']);
    expect(statusText(tester, _listStatus), '2 choices were added at the end.');
    expect(saved(), 'tea play(custom-1 book drawing) park');

    await goBack(tester);
    await goBack(tester);
    await openChoice(tester, 'park');
    await _moveTo(tester, 'folder-play');
    expect(statusText(tester, _choiceStatus), 'Moved. In “play”.');
    expect(await _place(tester), 'In “play”, position 4 of 4. On the board.');
    expect(saved(), 'tea play(custom-1 book drawing park)');

    await tapIn(tester, detailList, const Key('choice-move-earlier'));
    await tapIn(tester, detailList, const Key('choice-move-earlier'));
    expect(
      statusText(tester, _choiceStatus),
      'Saved. Position 2 of 4. On the board.',
    );
    expect(saved(), 'tea play(custom-1 park book drawing)');

    await goBack(tester);
    await openFolder(tester, 'play');
    await openChoice(tester, 'book');
    await _moveTo(tester, 'home');
    expect(statusText(tester, _choiceStatus), 'Moved. On the first page.');
    expect(saved(), 'tea play(custom-1 park drawing) book');
    await goBack(tester);
    expect(find.byKey(const Key('choices-row-park')), findsOneWidget);
    expect(find.byKey(const Key('choices-row-book')), findsNothing);
  });

  testWidgets('deleting a folder first says what goes with it, and undoing it '
      'brings everything back where it was', (tester) async {
    await open(tester, _board);
    await openChoice(tester, 'play');
    await tapIn(tester, detailList, const Key('choice-delete'));
    expect(find.text('Delete “play”?'), findsOneWidget);
    expect(
      find.text(
        'The 4 choices inside are deleted too. To keep it for later, hide it '
        'from the board instead. You can undo this.',
      ),
      findsOneWidget,
    );
    final keep = find.byKey(const Key('choice-delete-cancel'));
    final delete = find.byKey(const Key('choice-delete-confirm'));
    expect(
      tester.getRect(keep).bottom,
      lessThan(tester.getRect(delete).top),
      reason: 'the safe answer comes first',
    );
    await tester.tap(keep);
    await tester.pumpAndSettle();
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
    expect(store.saveCount, 0);

    await _delete(tester);
    expect(find.byType(ChoicesEditorScreen), findsOneWidget);
    expect(statusText(tester, _listStatus), '“play” was deleted.');
    expect(saved(), 'tea rest');
    expect(store.saved!.active.favoriteIds, ['tea']);

    await undo(tester);
    expect(saved(), _outline);
    expect(store.saved!.active, _board);
    await redo(tester);
    expect(saved(), 'tea rest');
  });

  testWidgets('a folder inside another is deleted from the list it is '
      'in', (tester) async {
    await open(tester, _board);
    await openFolder(tester, 'play');
    await openChoice(tester, 'outside');
    await tapIn(tester, detailList, const Key('choice-delete'));
    expect(
      find.textContaining('The 1 choice inside is deleted too.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('choice-delete-confirm')));
    await tester.pumpAndSettle();
    expect(saved(), 'tea play(ball music) rest');
    // Back in the folder it was in, not on the first page.
    expect(find.byKey(const Key('choices-row-ball')), findsOneWidget);
    expect(statusText(tester, _listStatus), '“outside” was deleted.');
  });

  testWidgets('a choice that is no folder is deleted without a word about '
      'choices inside', (tester) async {
    await open(tester, _board);
    await openChoice(tester, 'rest');
    await tapIn(tester, detailList, const Key('choice-delete'));
    expect(
      find.text(
        'To keep it for later, hide it from the board instead. You can undo '
        'this.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the page of a deleted choice looks the same until it has '
      'closed', (tester) async {
    await open(tester, _board);
    await openChoice(tester, 'rest');
    await tapIn(tester, detailList, const Key('choice-delete'));
    await tester.tap(find.byKey(const Key('choice-delete-confirm')));
    await checkUntilClosed(tester, ChoiceDetailScreen, () {
      expect(find.byKey(const Key('choice-missing')), findsNothing);
      expect(canPress(tester, const Key('choice-delete')), isTrue);
    });
    expect(saved(), 'tea play(ball outside(park) music)');
  });

  testWidgets('hidden choices keep their place in a folder', (tester) async {
    await open(tester, _board);
    await openFolder(tester, 'play');
    await openChoice(tester, 'outside');
    await tapIn(tester, detailList, const Key('choice-visibility'));
    expect(
      await _place(tester),
      'In “play”, position 2 of 3. Hidden from the board.',
    );
    expect(saved(), _outline);

    // Moving one past another counts the hidden ones too.
    await goBack(tester);
    await openChoice(tester, 'music');
    await tapIn(tester, detailList, const Key('choice-visibility'));
    await tapIn(tester, detailList, const Key('choice-move-earlier'));
    expect(saved(), 'tea play(ball music outside(park)) rest');
    final play = store.saved!.active.byId('play')!.folder!;
    expect(
      [for (final choice in play.choices) choice.isVisible],
      [true, true, false],
    );

    await goBack(tester);
    await openChoice(tester, 'outside');
    await tapIn(tester, detailList, const Key('choice-visibility'));
    expect(await _place(tester), 'In “play”, position 3 of 3. On the board.');
  });

  testWidgets('a folder stays one until it is empty, and says '
      'why', (tester) async {
    const why = 'To turn this off, first move or delete the choices inside.';
    await open(tester, _board);
    await openFolder(tester, 'play');
    await openChoice(tester, 'outside');
    await reveal(tester, detailList, find.byKey(_folderSwitch));
    expect(canPress(tester, _folderSwitch), isFalse);
    expect(find.textContaining(why), findsOneWidget);

    await tapIn(tester, detailList, const Key('choice-inside'));
    await openChoice(tester, 'park');
    await _moveTo(tester, 'folder-play');
    await goBack(tester);
    await goBack(tester);
    await tapIn(tester, detailList, _folderSwitch);
    expect(find.textContaining(why), findsNothing);
    expect(saved(), 'tea play(ball outside music park) rest');
    expect(canPress(tester, _folderSwitch), isTrue);
  });

  testWidgets('a quick answer cannot become a folder, nor can a choice that '
      'is three folders deep', (tester) async {
    await open(
      tester,
      boardOf(
        [
          englishChoice(
            'one',
            inside: [
              englishChoice(
                'two',
                inside: [
                  englishChoice('three', inside: [englishChoice('four')]),
                ],
              ),
            ],
          ),
        ],
        quickAnswers: [englishChoice('yes')],
      ),
    );
    Future<void> expectOff(String why) async {
      await reveal(tester, detailList, find.byKey(_folderSwitch));
      expect(canPress(tester, _folderSwitch), isFalse);
      expect(find.textContaining(why), findsOneWidget);
    }

    await tapIn(tester, editorList, const Key('choices-quick-answers'));
    await openChoice(tester, 'yes');
    await expectOff('A quick answer cannot open more choices.');
    await goBack(tester);
    await goBack(tester);

    await scrollBackTo(
      tester,
      editorList,
      find.byKey(const Key('choices-row-one')),
    );
    await openFolder(tester, 'one');
    await openFolder(tester, 'two');
    await openFolder(tester, 'three');
    await openChoice(tester, 'four');
    await expectOff('There can be at most 3 folders inside each other.');
  });

  testWidgets('a folder can open without saying its phrase', (tester) async {
    const speaks = Key('choice-folder-speaks-switch');
    await open(tester, _board);
    await openChoice(tester, 'play');
    await reveal(tester, detailList, find.text('Says: I want play.'));
    await reveal(tester, detailList, find.byKey(speaks));
    final before = tester.getRect(find.byKey(speaks));
    await tester.tap(find.byKey(speaks));
    await tester.pumpAndSettle();
    expect(store.saved!.active.byId('play')!.isSpoken, isFalse);
    expect(tester.getRect(find.byKey(speaks)), before);

    await tester.tap(find.byKey(speaks));
    await tester.pumpAndSettle();
    expect(store.saved!.active, _board);
  });

  testWidgets('making a folder never moves the switch that does it, and '
      'offers the choices inside right after it', (tester) async {
    await open(tester, _board);
    await openChoice(tester, 'tea');
    await reveal(tester, detailList, find.byKey(_folderSwitch));
    final before = tester.getRect(find.byKey(_folderSwitch));
    await tester.tapAt(before.topLeft + const Offset(40, 20));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(_folderSwitch)).topLeft, before.topLeft);
    expect(store.saved!.active.byId('tea')!.opensFolder, isTrue);
    // A folder cannot be a favorite, so it no longer is one.
    expect(store.saved!.active.favoriteIds, ['park']);
    expect(canPress(tester, const Key('choice-favorite-switch')), isFalse);

    await tapIn(tester, detailList, const Key('choice-inside'));
    expect(find.byKey(const Key('choices-empty')), findsOneWidget);
    await goBack(tester);

    // Turned off again, it is a favorite only if the change is undone.
    await tapIn(tester, detailList, _folderSwitch);
    expect(store.saved!.active.byId('tea')!.opensFolder, isFalse);
    expect(store.saved!.active.favoriteIds, ['park']);
    await undo(tester);
    await undo(tester);
    expect(store.saved!.active, _board);
  });

  testWidgets('the only choice shown on the first page cannot be '
      'deleted, and says why', (tester) async {
    await open(
      tester,
      boardOf([englishChoice('tea'), englishChoice('rest', isVisible: false)]),
    );
    await openChoice(tester, 'tea');
    final reason = find.byKey(const Key('choice-delete-reason'));
    await reveal(tester, detailList, reason);
    expect(
      tester.widget<Text>(reason).data,
      'This is the only choice shown on the first page, so it has to stay '
      'there.',
    );
    expect(canPress(tester, const Key('choice-delete')), isFalse);
    await goBack(tester);

    await openChoice(tester, 'rest');
    await reveal(tester, detailList, find.byKey(const Key('choice-delete')));
    expect(canPress(tester, const Key('choice-delete')), isTrue);
    expect(reason, findsNothing);
  });

  group('when saving fails', () {
    testWidgets('a deleted folder stays, its page too, and the reason is '
        'said', (tester) async {
      await open(tester, _board);
      await openChoice(tester, 'play');
      store.saveError = StateError('disk full');
      await _delete(tester);
      expect(find.byType(ChoiceDetailScreen), findsOneWidget);
      expect(statusText(tester, _choiceStatus), _saveFailed);
      expect(saved(), _outline);

      store.saveError = null;
      await _delete(tester);
      expect(saved(), 'tea rest');
    });

    testWidgets('a switch stays as it was', (tester) async {
      await open(tester, _board);
      await openChoice(tester, 'tea');
      store.saveError = StateError('disk full');
      for (final name in ['choice-favorite', 'choice-folder']) {
        await reveal(tester, detailList, find.byKey(Key('$name-switch')));
        final before = tester.widget<Text>(find.byKey(Key('$name-state'))).data;
        await tapIn(tester, detailList, Key('$name-switch'));
        expect(statusText(tester, _choiceStatus), _saveFailed, reason: name);
        expect(
          tester.widget<Text>(find.byKey(Key('$name-state'))).data,
          before,
          reason: name,
        );
      }
      expect(saved(), _outline);
    });
  });

  testWidgets('a switch pressed again while its change is being saved '
      'changes nothing more', (tester) async {
    await open(tester, _board);
    await openChoice(tester, 'tea');
    await reveal(tester, detailList, find.byKey(_folderSwitch));
    store.pendingSave = Completer();
    await tester.tap(find.byKey(_folderSwitch));
    await tester.pump();
    await tester.tap(find.byKey(_folderSwitch));
    await tester.pump();
    store.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(store.saveCount, 1);
    expect(store.saved!.active.byId('tea')!.opensFolder, isTrue);
  });

  testWidgets('changing other choices leaves the message and the open page of '
      'the board as they were, and says nothing', (tester) async {
    var now = DateTime(2026);
    final speech = FakeSpeechService();
    store = FakeBoardLibraryStore(libraryOf(const []).withBoard(_board));
    await pumpCareBridge(
      tester,
      boardStore: store,
      speech: speech,
      now: () => now,
    );
    final controller = boardController(tester);
    await controller.activate(controller.board.byId('play')!);
    now = now.add(const Duration(seconds: 2));
    await controller.activate(controller.board.byId('ball')!);
    await openEditor(tester);
    final said = speech.requests.length;

    void expectUntouched() {
      expect(controller.message!.choice.id, 'ball');
      expect(controller.page, const BoardPage.folder('play'));
      expect(controller.sessionEvents, hasLength(2));
      expect(speech.requests, hasLength(said));
    }

    await openChoice(tester, 'rest');
    await _moveTo(tester, 'folder-play');
    expectUntouched();
    await goBack(tester);
    await openFolder(tester, 'play');
    await _addReady(tester, ['drawing']);
    expectUntouched();
    await openChoice(tester, 'outside');
    await _delete(tester);
    expectUntouched();
    await undo(tester);
    expectUntouched();
    await goBack(tester);
    await goBack(tester);
    await tapIn(tester, editorList, const Key('choices-favorites'));
    expect(find.byType(FavoritesScreen), findsOneWidget);
    await tapIn(tester, favoritesList, const Key('favorites-later-park'));
    expectUntouched();

    expect(saved(), 'tea play(ball outside(park) music rest drawing)');
    // What is on the open page is new, without the hidden choice.
    expect(
      [for (final choice in controller.slots) choice!.id],
      ['ball', 'outside', 'rest', 'drawing'],
    );
  });
}
