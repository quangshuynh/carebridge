// Adding ready-made choices: marked by topic, then added all at once.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/vocabulary/ready_made_choices.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:carebridge/presentation/choices/ready_made_choices_screen.dart';
import 'package:carebridge/presentation/widgets/choice_picture.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _add = Key('ready-add');
const _listStatus = Key('choices-status');

final _board = boardOf([
  englishChoice('tea', label: 'Tea'),
  englishChoice('food', label: 'Food', inside: [englishChoice('rice')]),
]);

List<BoardChoice> _many(int count, String name) => [
  for (var i = 1; i <= count; i++) englishChoice('$name-$i'),
];

String _wordsOn(WidgetTester tester, Key key) => tester
    .widget<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)).first,
    )
    .data!;

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  /// Opens the ready-made choices for a place reached by pressing [path].
  Future<void> open(
    WidgetTester tester,
    Board board, {
    Key? path,
    String? folder,
  }) async {
    store = FakeBoardLibraryStore(libraryOf(const []).withBoard(board));
    await pumpCareBridge(tester, boardStore: store);
    await openEditor(tester);
    if (path != null) await tapIn(tester, editorList, path);
    if (folder != null) await openFolder(tester, folder);
    await tapIn(tester, editorList, const Key('choices-add-ready'));
    expect(find.byType(ReadyMadeChoicesScreen), findsOneWidget);
  }

  Future<void> mark(WidgetTester tester, List<String> ids) async {
    for (final id in ids) {
      await tapIn(tester, readyList, Key('ready-$id'));
    }
  }

  Future<void> add(WidgetTester tester) async {
    await tester.tap(find.byKey(_add));
    await tester.pumpAndSettle();
  }

  String saved() => outline(store.saved!.active.choices);

  testWidgets('every ready-made choice is offered under its topic, with its '
      'picture and the words of the board', (tester) async {
    await open(
      tester,
      _board.copyWith(
        languages: const BoardLanguages(
          shown: [BoardLanguage.vietnamese, BoardLanguage.english],
          spoken: [BoardLanguage.vietnamese],
        ),
        vietnameseSelf: VietnameseSelf.con,
      ),
    );
    for (final MapEntry(key: topic, value: choices)
        in ReadyMadeChoices.byTopic.entries) {
      final section = find.byKey(Key('ready-topic-${topic.name}'));
      for (final choice in choices) {
        final row = find.descendant(
          of: section,
          matching: find.byKey(Key('ready-${choice.id}')),
        );
        expect(row, findsOneWidget, reason: choice.id);
        expect(
          tester
              .widget<ChoiceSwatch>(
                find.descendant(of: row, matching: find.byType(ChoiceSwatch)),
              )
              .choice
              .picture,
          choice.picture,
        );
      }
    }
    final milk = find.byKey(const Key('ready-milk'));
    final words = ReadyMadeChoices.byId('milk').toChoice(VietnameseSelf.con);
    final vietnamese = words.words[BoardLanguage.vietnamese]!;
    expect(vietnamese.phrase, startsWith('Con '));
    for (final text in ['${vietnamese.label} · Milk', vietnamese.phrase]) {
      expect(
        find.descendant(of: milk, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
  });

  testWidgets('pressing a choice only marks it: nothing moves, and nothing is '
      'saved', (tester) async {
    await open(tester, _board);
    await reveal(tester, readyList, find.byKey(const Key('ready-milk')));
    List<Rect> places() => [
      for (final key in ['ready-water', 'ready-milk', 'ready-juice'])
        tester.getRect(find.byKey(Key(key))),
      tester.getRect(find.byKey(readyList)),
      tester.getRect(find.byKey(_add)),
    ];
    Finder marked(IconData box, String state) => find.descendant(
      of: find.byKey(const Key('ready-milk')),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Icon && widget.icon == box ||
            widget is Text && widget.data == state,
      ),
    );
    final notMarked = marked(
      Icons.check_box_outline_blank_rounded,
      'Not marked',
    );
    final isMarked = marked(Icons.check_box_rounded, 'Marked');
    final before = places();
    expect(notMarked, findsNWidgets(2));

    await tester.tap(find.byKey(const Key('ready-milk')));
    await tester.pumpAndSettle();
    expect(isMarked, findsNWidgets(2));
    expect(places(), before);
    await tester.tap(find.byKey(const Key('ready-milk')));
    await tester.pumpAndSettle();
    expect(notMarked, findsNWidgets(2));
    expect(places(), before);
    expect(store.saveCount, 0);
  });

  testWidgets('a screen reader hears whether a choice is marked, and what '
      'pressing it does', (tester) async {
    await open(tester, _board);
    final milk = find.byKey(const Key('ready-milk'));
    await reveal(tester, readyList, milk);
    expect(
      tester.getSemantics(milk),
      isSemantics(
        label: 'Milk. Says: I want milk.',
        value: 'Not marked',
        onTapHint: 'mark it',
        isButton: true,
        hasCheckedState: true,
        isChecked: false,
        hasTapAction: true,
      ),
    );
    await tester.tap(milk);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(milk),
      isSemantics(
        label: 'Milk. Says: I want milk.',
        value: 'Marked',
        onTapHint: 'take the mark off',
        hasCheckedState: true,
        isChecked: true,
      ),
    );
  });

  testWidgets('one change adds every marked choice at the end, in the order '
      'of the page, and undoing it takes them all back', (tester) async {
    await open(
      tester,
      _board.copyWith(vietnameseSelf: VietnameseSelf.chau),
      folder: 'food',
    );
    expect(
      find.text(
        'Adding to: Food. Mark every choice you want, then add them all at '
        'once.',
      ),
      findsOneWidget,
    );
    expect(canPress(tester, _add), isFalse);
    expect(_wordsOn(tester, _add), 'Add choices');
    await mark(tester, ['milk']);
    expect(_wordsOn(tester, _add), 'Add 1 choice');
    await mark(tester, ['soup', 'yes']);
    expect(_wordsOn(tester, _add), 'Add 3 choices');
    await add(tester);

    expect(find.byType(ChoicesEditorScreen), findsOneWidget);
    expect(statusText(tester, _listStatus), '3 choices were added at the end.');
    expect(saved(), 'tea food(rice yes soup milk)');
    expect(store.saveCount, 1);
    expect(
      store.saved!.active.byId('milk'),
      ReadyMadeChoices.byId('milk').toChoice(VietnameseSelf.chau),
    );

    await undo(tester);
    expect(saved(), 'tea food(rice)');
    expect(statusText(tester, _listStatus), startsWith('Undone.'));
  });

  testWidgets('a choice already on the board says so, and can be added again '
      'as one of its own', (tester) async {
    await open(tester, _board);
    const already = 'Already on this board';
    for (final (id, isHere) in [('tea', true), ('milk', false)]) {
      expect(
        find.descendant(
          of: find.byKey(Key('ready-$id')),
          matching: find.text(already),
        ),
        isHere ? findsOneWidget : findsNothing,
        reason: id,
      );
    }
    await reveal(tester, readyList, find.byKey(const Key('ready-tea')));
    expect(
      tester.getSemantics(find.byKey(const Key('ready-tea'))).label,
      endsWith('$already.'),
    );
    await mark(tester, ['tea']);
    await add(tester);
    expect(saved(), 'tea food(rice) custom-1');
    expect(statusText(tester, _listStatus), '1 choice was added at the end.');
  });

  testWidgets('the bar says how much room there is, and more than that cannot '
      'be added', (tester) async {
    await open(
      tester,
      boardOf([englishChoice('tea')], quickAnswers: _many(2, 'answer')),
      path: const Key('choices-quick-answers'),
    );
    const room = Key('ready-room');
    String said() => tester.getSemantics(find.byKey(room)).label;
    expect(said(), 'There is room for 2.');
    await mark(tester, ['yes', 'no']);
    expect(said(), 'There is room for 2.');
    expect(canPress(tester, _add), isTrue);
    final bar = tester.getRect(find.byKey(room));

    await mark(tester, ['stop']);
    expect(said(), '1 too many. Only 2 fit.');
    expect(canPress(tester, _add), isFalse);
    expect(_wordsOn(tester, _add), 'Add 3 choices');
    expect(
      tester.getSemantics(find.byKey(room)),
      isSemantics(isLiveRegion: true),
    );
    expect(tester.getRect(find.byKey(room)), bar);

    await mark(tester, ['no']);
    expect(canPress(tester, _add), isTrue);
    await add(tester);
    expect(
      outline(store.saved!.active.quickAnswers),
      'answer-1 answer-2 yes stop',
    );
  });

  testWidgets('the room is that of the whole board when that is '
      'less', (tester) async {
    await open(
      tester,
      boardOf([
        for (var i = 1; i <= 7; i++)
          englishChoice('folder-$i', inside: _many(24, 'inside-$i')),
        englishChoice('last', inside: _many(21, 'other')),
      ]),
    );
    // 8 folders with 189 choices inside, of at most 200 in all.
    expect(
      tester.getSemantics(find.byKey(const Key('ready-room'))).label,
      'There is room for 3.',
    );
  });

  testWidgets('leaving with marked choices asks first', (tester) async {
    await open(tester, _board);
    await goBack(tester);
    expect(find.byType(ChoicesEditorScreen), findsOneWidget);

    await tapIn(tester, editorList, const Key('choices-add-ready'));
    await mark(tester, ['milk', 'soup']);
    await goBack(tester);
    expect(find.text('Leave without adding?'), findsOneWidget);
    expect(
      find.text('2 choices are marked but not added yet.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('ready-leave-cancel')));
    await tester.pumpAndSettle();
    expect(_wordsOn(tester, _add), 'Add 2 choices');

    // The back button of the device asks too.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ready-leave-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(ChoicesEditorScreen), findsOneWidget);
    expect(store.saveCount, 0);
  });

  testWidgets('when saving fails the marks stay, and marking again takes the '
      'explanation away', (tester) async {
    await open(tester, _board);
    await mark(tester, ['milk']);
    store.saveError = StateError('disk full');
    await add(tester);
    expect(find.byType(ReadyMadeChoicesScreen), findsOneWidget);
    expect(
      statusText(tester, const Key('ready-status')),
      'This change could not be saved. Nothing changed. Try again.',
    );
    expect(_wordsOn(tester, _add), 'Add 1 choice');

    store.saveError = null;
    await mark(tester, ['soup']);
    expect(find.byKey(const Key('ready-status')), findsNothing);
    await add(tester);
    expect(saved(), 'tea food(rice) soup milk');
  });

  testWidgets('while adding, nothing on the page changes and going back asks '
      'nothing, until it has closed', (tester) async {
    await open(
      tester,
      boardOf(_many(1, 'first'), quickAnswers: _many(2, 'answer')),
      path: const Key('choices-quick-answers'),
    );
    await mark(tester, ['yes', 'no']);
    store.pendingSave = Completer();
    await tester.tap(find.byKey(_add));
    await tester.pump();
    await tester.tap(find.byKey(_add));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Leave without adding?'), findsNothing);

    store.pendingSave!.complete();
    // Nothing more fits now, but that is no longer about this page.
    await checkUntilClosed(tester, ReadyMadeChoicesScreen, () {
      expect(find.text('There is room for 2.'), findsOneWidget);
      expect(find.text('Already on this board'), findsNothing);
    });
    expect(
      outline(store.saved!.active.quickAnswers),
      'answer-1 answer-2 yes no',
    );
  });

  testWidgets('pressing the button twice adds once', (tester) async {
    await open(tester, _board);
    await mark(tester, ['milk']);
    store.pendingSave = Completer();
    await tester.tap(find.byKey(_add));
    await tester.pump();
    await tester.tap(find.byKey(_add));
    await tester.pump();
    store.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(store.saveCount, 1);
    expect(saved(), 'tea food(rice) milk');
    expect(find.byType(ChoicesEditorScreen), findsOneWidget);
  });

  testWidgets('a topic is shown from its top, and a keyboard and a screen '
      'reader go on from there', (tester) async {
    await open(tester, _board);
    final spoken = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async => spoken.add(message),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    int? readFrom() {
      for (final message in spoken.reversed) {
        if (message case {'type': 'focus', 'nodeId': final int id}) return id;
      }
      return null;
    }

    final top = tester.getRect(find.byKey(readyList)).top;
    await tabTo(tester, const Key('ready-go-drinks'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byKey(const Key('ready-topic-drinks'))).top,
      moreOrLessEquals(top),
    );
    expect(
      readFrom(),
      tester.getSemantics(find.byKey(const Key('ready-drink'))).id,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(hasFocus(tester, const Key('ready-drink')), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_wordsOn(tester, _add), 'Add 1 choice');

    await tapIn(tester, readyList, const Key('ready-back-drinks'));
    final first = find.byKey(const Key('ready-go-answers'));
    expect(
      tester.getRect(find.byKey(readyList)).contains(tester.getCenter(first)),
      isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(hasFocus(tester, const Key('ready-go-answers')), isTrue);
  });

  testWidgets('every topic can be jumped to', (tester) async {
    await open(tester, _board);
    for (final MapEntry(key: topic, value: choices)
        in ReadyMadeChoices.byTopic.entries) {
      await tapIn(tester, readyList, Key('ready-go-${topic.name}'));
      final page = tester.getRect(find.byKey(readyList));
      expect(
        page.contains(
          tester.getCenter(find.byKey(Key('ready-${choices.first.id}'))),
        ),
        isTrue,
        reason: topic.name,
      );
    }
  });

  testWidgets('a place that has gone meanwhile leaves a page that says '
      'so', (tester) async {
    await open(tester, _board, folder: 'food');
    final library = careBridge(tester).library;
    await library.edit(_board.id, (board) => board.withRemoved('food'));
    await tester.pumpAndSettle();
    expect(find.text('This folder is no longer on the board.'), findsOneWidget);
    expect(find.byKey(_add), findsNothing);
    await undo(tester);
    expect(find.byKey(_add), findsOneWidget);
  });
}
