// Boards in English and Vietnamese: both languages on the cards and in the
// message, and words the caregiver can edit in each.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sdk_fonts.dart';

const _both = BoardLanguages(
  shown: [BoardLanguage.vietnamese, BoardLanguage.english],
  spoken: [BoardLanguage.vietnamese],
);

BoardLibrary _libraryIn(
  BoardLanguages languages, [
  Board Function(Board board)? edit,
]) {
  final library = ReadyMadeBoards.originalLibrary();
  final board = library.active.withLanguages(languages);
  return library.withBoard(edit == null ? board : edit(board));
}

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;
  late FakeSpeechService speech;

  Future<void> start(WidgetTester tester, BoardLibrary library) async {
    store = FakeBoardLibraryStore(library);
    speech = FakeSpeechService();
    await pumpCareBridge(tester, boardStore: store, speech: speech);
  }

  Map<BoardLanguage, ChoiceWords> savedWords(String id) =>
      store.saved!.active.byId(id)!.words;

  testWidgets('cards show both languages; the message shows both and only '
      'the chosen language is said', (tester) async {
    await start(tester, _libraryIn(_both));
    final food = ReadyMadeBoards.originalChoices().first;
    for (final words in food.words.values) {
      expect(find.text(words.label), findsOneWidget);
    }
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    for (final words in food.words.values) {
      expect(find.text(words.phrase), findsOneWidget);
    }
    expect(speech.spokenPhrases, [
      food.words[BoardLanguage.vietnamese]!.phrase,
    ]);
  });

  testWidgets('a screen reader hears each label in its own language', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await start(tester, _libraryIn(_both));
    final node = tester.getSemantics(choiceFinder('food'));
    final label = node.getSemanticsData().attributedLabel;
    final food = ReadyMadeBoards.originalChoices().first.words;
    expect(
      label.string,
      '${food[BoardLanguage.vietnamese]!.label}, '
      '${food[BoardLanguage.english]!.label}',
    );
    expect(label.attributes.map((attribute) => attribute.range.start), [
      0,
      label.string.indexOf(', ') + 2,
    ]);
    semantics.dispose();
  });

  testWidgets('words that are the same in both languages are shown and read '
      'once', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(
      tester,
      _libraryIn(
        _both,
        (board) => board.withEvery(
          (choice) => choice.id != 'food'
              ? choice
              : choice.copyWith(
                  words: const {
                    BoardLanguage.english: ChoiceWords(
                      label: 'Pizza',
                      phrase: 'I want pizza.',
                    ),
                    BoardLanguage.vietnamese: ChoiceWords(
                      label: 'Pizza',
                      phrase: 'Con muốn ăn pizza.',
                    ),
                  },
                ),
        ),
      ),
    );
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.bySemanticsLabel('Pizza'), findsOneWidget);
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(find.text('Con muốn ăn pizza.'), findsOneWidget);
    expect(find.text('I want pizza.'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('each language has its own fields, and the preview shows '
      'both', (tester) async {
    await start(tester, _libraryIn(_both));
    await openEditor(tester);
    await tapIn(tester, editorList, const Key('choices-add'));
    expect(find.text('Tiếng Việt'), findsOneWidget);
    await fillForm(tester, label: 'Bơi', phrase: 'Đi bơi.', language: '-vi');
    await fillForm(
      tester,
      label: 'Swim',
      phrase: 'I want to swim.',
      icon: 'swim',
    );
    await scrollBackTo(
      tester,
      formList,
      find.byKey(const Key('choice-form-preview')),
    );
    final preview = find.byKey(const Key('choice-form-preview'));
    for (final label in ['Bơi', 'Swim']) {
      expect(
        find.descendant(of: preview, matching: find.text(label)),
        findsOneWidget,
      );
    }
    await tapIn(tester, formList, const Key('choice-save'));
    expect(savedWords('custom-1'), const {
      BoardLanguage.vietnamese: ChoiceWords(label: 'Bơi', phrase: 'Đi bơi.'),
      BoardLanguage.english: ChoiceWords(
        label: 'Swim',
        phrase: 'I want to swim.',
      ),
    });
  });

  testWidgets('one language can be left out, but not half filled in', (
    tester,
  ) async {
    await start(tester, _libraryIn(_both));
    await openEditor(tester);
    await tapIn(tester, editorList, const Key('choices-add'));
    await fillForm(tester, label: 'Swim', icon: 'swim');
    await tapIn(tester, formList, const Key('choice-save'));
    expect(find.byKey(const Key('choice-save-error')), findsOneWidget);
    expect(store.saveCount, 0);

    await fillForm(tester, phrase: 'I want to swim.');
    await tapIn(tester, formList, const Key('choice-save'));
    expect(savedWords('custom-1').keys, [BoardLanguage.english]);
    // It is shown and said in the language it has.
    await backToBoard(tester, editorList, const Key('choices-back-to-board'));
    await tester.tap(choiceFinder('custom-1'));
    await tester.pump();
    expect(find.text('I want to swim.'), findsOneWidget);
    expect(speech.spokenPhrases, ['I want to swim.']);
  });

  testWidgets('rewording a choice drops an unseen suggestion that no longer '
      'means the same, and never words the caregiver wrote', (tester) async {
    const mine = ChoiceWords(label: 'Mẹ', phrase: 'Con thương mẹ.');
    await start(
      tester,
      _libraryIn(
        BoardLanguages.english,
        (board) => board.withEdited(
          'help',
          ChoiceDraft(
            words: {
              ...board.byId('help')!.words,
              BoardLanguage.vietnamese: mine,
            },
            picture: board.byId('help')!.picture,
            colorId: board.byId('help')!.colorId,
          ),
        ),
      ),
    );
    await openEditor(tester);
    for (final id in ['food', 'help']) {
      await openChoice(tester, id);
      await tapIn(tester, detailList, const Key('choice-edit'));
      await fillForm(tester, label: 'Mom', phrase: 'I love my mom.');
      await tapIn(tester, formList, const Key('choice-save'));
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
    expect(savedWords('food').keys, [BoardLanguage.english]);
    expect(savedWords('help')[BoardLanguage.vietnamese], mine);
  });

  testWidgets('changing only the picture keeps the words in every '
      'language', (tester) async {
    await start(tester, _libraryIn(BoardLanguages.english));
    final before = store.savedText;
    await openEditor(tester);
    await openChoice(tester, 'food');
    await tapIn(tester, detailList, const Key('choice-edit'));
    await fillForm(tester, icon: 'cookie');
    await tapIn(tester, formList, const Key('choice-save'));
    expect(store.savedText, isNot(before));
    expect(savedWords('food'), ReadyMadeBoards.originalChoices().first.words);
  });
}
