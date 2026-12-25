// The language settings are read in, and the languages of a board: what it
// shows and says, words it still lacks, and the word for "I".
import 'dart:async';
import 'dart:ui' show LocaleStringAttribute;

import 'package:carebridge/app.dart';
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/settings/languages_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _list = Key('languages-list');
const _toggle = Key('menu-language-toggle');
const _addWords = Key('languages-add-words');
const _undo = Key('edit-undo');
const _redo = Key('edit-redo');
const _english = BoardLanguage.english;
const _vietnamese = BoardLanguage.vietnamese;

/// The original choices with only their English words, but for a Vietnamese
/// phrase a caregiver wrote, and one more choice a caregiver made.
Board _lackingWords(Board board) => board.copyWith(
  choices: [
    for (final choice in board.choices)
      choice.copyWith(
        words: {
          _english: choice.words[_english]!,
          if (choice.id == 'rest') _vietnamese: _written,
        },
      ),
    englishChoice('custom-1', label: 'Swimming', phrase: 'Pool time.'),
  ],
);
const _written = ChoiceWords(label: 'Nghỉ', phrase: 'Con mệt rồi.');

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;
  late FakeBoardLibraryStore boards;
  late FakeSpeechService speech;
  setUp(() {
    store = FakePreferencesStore();
    speech = FakeSpeechService();
  });

  Future<void> start(
    WidgetTester tester, {
    BoardLibrary? library,
    MenuLanguage menuLanguage = MenuLanguage.english,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) {
    store.saved ??= Preferences(menuLanguage: menuLanguage);
    boards = FakeBoardLibraryStore(library ?? originalIn(both));
    return pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      store: store,
      speech: speech,
      boardStore: boards,
    );
  }

  Future<void> open(WidgetTester tester) =>
      openFromSettings(tester, const Key('settings-languages'));

  Board saved() => boards.saved!.active;

  group('the language of settings', () {
    testWidgets('switches at once, both ways, from the first page, and the '
        'board keeps its own', (tester) async {
      await start(tester);
      await holdSettingsButton(tester);
      expect(textIn('menu-language-toggle', 'Tiếng Việt'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(_toggle)).height,
        greaterThanOrEqualTo(56),
      );

      await tester.tap(find.byKey(_toggle));
      await tester.pumpAndSettle();
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(textIn('menu-language-toggle', 'English'), findsOneWidget);
      expect(store.saved!.menuLanguage, MenuLanguage.vietnamese);

      await tester.tap(find.byKey(_toggle));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(store.saved!.menuLanguage, MenuLanguage.english);

      await tester.tap(find.byKey(_toggle));
      await tester.pumpAndSettle();
      await returnToBoard(tester);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Đồ ăn'), findsOneWidget);
      expect(careBridge(tester).library.active.languages, both);
      expect(boards.saveCount, 0);
    });

    testWidgets('is still the chosen one after a restart', (tester) async {
      await start(tester);
      await holdSettingsButton(tester);
      await tester.tap(find.byKey(_toggle));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await start(tester);
      await holdSettingsButton(tester);
      expect(find.text('Cài đặt'), findsOneWidget);
    });

    testWidgets('is offered to a screen reader and a keyboard in the language '
        'it switches to', (tester) async {
      await start(tester);
      await holdSettingsButton(tester);
      final label = tester
          .getSemantics(find.byKey(_toggle))
          .getSemanticsData()
          .attributedLabel;
      expect(label.string, 'Hiện cài đặt bằng tiếng Việt');
      expect(
        label.attributes.single,
        isA<LocaleStringAttribute>().having(
          (attribute) => attribute.locale,
          'locale',
          const Locale('vi'),
        ),
      );

      // The arrow back comes first.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasFocus(tester, const Key('menu-language-toggle')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Cài đặt'), findsOneWidget);
    });

    testWidgets('can also follow the device', (tester) async {
      tester.platformDispatcher.localesTestValue = [const Locale('vi', 'VN')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await start(tester);
      await open(tester);
      expect(isChosen(tester, 'menu-language-en'), isTrue);
      await tapIn(tester, _list, const Key('menu-language-device'));
      expect(find.text('Ngôn ngữ và giọng đọc'), findsOneWidget);
      expect(isChosen(tester, 'menu-language-device'), isTrue);
      expect(store.saved!.menuLanguage, MenuLanguage.device);
      await goBack(tester);
      expect(textIn('menu-language-toggle', 'English'), findsOneWidget);
    });

    testWidgets('is used until CareBridge is closed when it cannot be '
        'saved', (tester) async {
      store.saveError = StateError('disk full');
      await start(tester);
      await holdSettingsButton(tester);
      await tester.tap(find.byKey(_toggle));
      await tester.pumpAndSettle();
      expect(find.text('Cài đặt'), findsOneWidget);
      expect(store.saved!.menuLanguage, MenuLanguage.english);
    });
  });

  group('the languages of the board', () {
    const orders = {
      'en': [_english],
      'vi': [_vietnamese],
      'en-vi': [_english, _vietnamese],
      'vi-en': [_vietnamese, _english],
    };

    testWidgets('can be one or both in either order, shown and said '
        'separately', (tester) async {
      await start(tester, library: originalIn(BoardLanguages.english));
      await open(tester);
      for (final id in ['shown-en', 'said-en']) {
        await reveal(tester, _list, find.byKey(Key(id)));
        expect(isChosen(tester, id), isTrue);
      }
      for (final id in ['vi', 'en-vi', 'vi-en', 'en']) {
        await tapIn(tester, _list, Key('shown-$id'));
        expect(isChosen(tester, 'shown-$id'), isTrue);
        expect(
          saved().languages,
          BoardLanguages(shown: orders[id]!, spoken: const [_english]),
        );
      }
      for (final id in ['vi', 'en-vi', 'vi-en']) {
        await tapIn(tester, _list, Key('said-$id'));
        expect(isChosen(tester, 'said-$id'), isTrue);
        expect(
          saved().languages,
          BoardLanguages(shown: const [_english], spoken: orders[id]!),
        );
      }
      expect(store.saveCount, 0);
    });

    testWidgets('are used on the board at once and named on the first '
        'page', (tester) async {
      await start(tester, library: originalIn(BoardLanguages.english));
      await open(tester);
      await tapIn(tester, _list, const Key('shown-vi-en'));
      await tapIn(tester, _list, const Key('said-vi'));
      await goBack(tester);
      expect(
        textIn('settings-languages', 'Tiếng Việt, English'),
        findsOneWidget,
      );
      await reveal(
        tester,
        settingsList,
        find.byKey(const Key('settings-done')),
      );
      await returnToBoard(tester);
      expect(find.text('Đồ ăn'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      await tester.tap(choiceFinder('food'));
      await tester.pump();
      expect(speech.spokenPhrases, ['Muốn ăn.']);
    });

    testWidgets('can be changed back and made again from the bottom of the '
        'page', (tester) async {
      await start(tester);
      await open(tester);
      await tapIn(tester, _list, const Key('shown-vi'));
      expect(find.text('Saved. The board shows this change.'), findsOneWidget);
      await tester.tap(find.byKey(_undo));
      await tester.pumpAndSettle();
      expect(isChosen(tester, 'shown-en-vi'), isTrue);
      expect(saved().languages, both);
      await tester.tap(find.byKey(_redo));
      await tester.pumpAndSettle();
      expect(isChosen(tester, 'shown-vi'), isTrue);
      expect(saved().languages.shown, [_vietnamese]);
    });

    testWidgets('stay as they were when a change cannot be saved', (
      tester,
    ) async {
      await start(tester);
      boards.saveError = StateError('disk full');
      await open(tester);
      await tapIn(tester, _list, const Key('shown-vi'));
      expect(isChosen(tester, 'shown-en-vi'), isTrue);
      expect(
        find.text(
          'This change could not be saved. Nothing changed. Try again.',
        ),
        findsOneWidget,
      );
      expect(careBridge(tester).library.active.languages, both);

      boards.saveError = null;
      await tapIn(tester, _list, const Key('shown-vi'));
      expect(saved().languages.shown, [_vietnamese]);
    });

    testWidgets('cannot be changed before the saved boards are read', (
      tester,
    ) async {
      await start(tester);
      await tester.pumpWidget(const SizedBox());
      boards = FakeBoardLibraryStore(originalIn(both))
        ..pendingLoad = Completer();
      await pumpCareBridge(tester, store: store, boardStore: boards);
      await tester.pump(CareBridgeApp.longestLaunch);
      await open(tester);
      final option = find.byKey(const Key('shown-vi'));
      expect(tester.getSemantics(option), isSemantics(isEnabled: false));
      await tapIn(tester, _list, const Key('shown-vi'));
      expect(boards.saveCount, 0);

      boards.pendingLoad!.complete();
      await tester.pumpAndSettle();
      expect(isChosen(tester, 'shown-en-vi'), isTrue);
      expect(tester.getSemantics(option), isSemantics(isEnabled: true));
    });

    testWidgets('belong to a board that is named when there is another '
        'one', (tester) async {
      final home = originalIn(both).active.withName('Home');
      final school = home.copyWith(id: 'board-2', name: 'School');
      await start(
        tester,
        library: BoardLibrary(boards: [home, school], activeId: school.id),
      );
      await open(tester);
      expect(find.text('Shown on “School”'), findsOneWidget);
      await tapIn(tester, _list, const Key('shown-vi'));
      expect(boards.saved!.byId('board-2')!.languages.shown, [_vietnamese]);
      expect(boards.saved!.byId('board-1'), home);
      await reveal(tester, _list, find.byKey(const Key('said-en')));
      expect(find.text('Said aloud on “School”'), findsOneWidget);
    });

    testWidgets('do not name the only board', (tester) async {
      await start(tester);
      await open(tester);
      expect(find.text('Shown on the board'), findsOneWidget);
      expect(find.textContaining('My choices'), findsNothing);
    });

    testWidgets('are gone with the board', (tester) async {
      await start(tester);
      await holdSettingsButton(tester);
      final app = careBridge(tester);
      unawaited(
        Navigator.of(tester.element(find.byKey(settingsList))).push(
          MaterialPageRoute<void>(
            builder: (context) => LanguagesScreen(app: app, boardId: 'gone'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('This board is no longer here.'), findsOneWidget);
      expect(find.byKey(const Key('shown-en')), findsNothing);
      await tester.tap(find.byKey(const Key('languages-back-to-board')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('communication-grid')), findsOneWidget);
    });

    testWidgets('can be set with a keyboard', (tester) async {
      await start(tester);
      await open(tester);
      // The arrow back, three settings languages, then what is shown.
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
      }
      expect(hasFocus(tester, const Key('shown-vi')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(saved().languages.shown, [_vietnamese]);
    });
  });

  group('choices without words', () {
    final missing = find.byKey(const Key('languages-missing'));
    const notTranslated =
        '1 choice has words you wrote, which CareBridge does not translate. '
        'Add the missing ones under “Edit choices”.';

    /// CareBridge knows all the words this board lacks.
    BoardLibrary allKnown() => originalIn(
      both,
      (board) => _lackingWords(board).withRemoved('custom-1'),
    );

    testWidgets('are not mentioned while there are none', (tester) async {
      await start(tester);
      await open(tester);
      await reveal(
        tester,
        _list,
        find.byKey(const Key('vietnamese-self-none')),
      );
      expect(missing, findsNothing);

      // A board in one language has no use for words in another.
      await tester.pumpWidget(const SizedBox());
      await start(
        tester,
        library: originalIn(BoardLanguages.english, _lackingWords),
      );
      await open(tester);
      await reveal(tester, _list, find.byKey(const Key('languages-voice-en')));
      expect(missing, findsNothing);
    });

    testWidgets('get the ones CareBridge knows in one change, which leaves '
        'every other word alone and can be undone', (tester) async {
      await start(tester, library: originalIn(both, _lackingWords));
      final before = saved();
      await open(tester);
      await reveal(tester, _list, find.byKey(_addWords));
      expect(
        find.text(
          'A choice without words in one of these languages is shown and said '
          'in the language it has.',
        ),
        findsOneWidget,
      );
      expect(find.text('Add words for 5 choices'), findsOneWidget);
      expect(find.text(notTranslated), findsOneWidget);
      expect(boards.saveCount, 0, reason: 'nothing is added by itself');

      await tapIn(tester, _list, _addWords);
      expect(boards.saveCount, 1);
      for (final original in ReadyMadeBoards.originalChoices()) {
        expect(saved().byId(original.id)!.words, {
          ...original.words,
          if (original.id == 'rest') _vietnamese: _written,
        });
      }
      expect(saved().byId('custom-1'), before.byId('custom-1'));
      expect(find.text(notTranslated), findsOneWidget);

      await tester.tap(find.byKey(_undo));
      await tester.pumpAndSettle();
      expect(saved(), before);
      await tapIn(tester, _list, _addWords);
      expect(saved().byId('food')!.words, contains(_vietnamese));
    });

    testWidgets('leave the button where it was, switched off, until the page '
        'is opened again', (tester) async {
      await start(tester, library: allKnown());
      await open(tester);
      await reveal(tester, _list, find.byKey(_addWords));
      expect(find.text(notTranslated), findsNothing);
      final place = tester.getRect(find.byKey(_addWords));

      // Pressed twice by accident, the second time before anything is drawn.
      await tester.tap(find.byKey(_addWords));
      await tester.tap(find.byKey(_addWords));
      await tester.pumpAndSettle();
      expect(boards.saveCount, 1);
      expect(tester.getRect(find.byKey(_addWords)), place);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Add words for 5 choices')),
        isSemantics(isEnabled: false, hasTapAction: false),
      );
      await tester.tap(find.byKey(_addWords));
      await tester.pumpAndSettle();
      expect(boards.saveCount, 1);

      await goBack(tester);
      await tapIn(tester, settingsList, const Key('settings-languages'));
      await reveal(
        tester,
        _list,
        find.byKey(const Key('vietnamese-self-none')),
      );
      expect(missing, findsNothing);
    });

    for (final (menuLanguage, label) in const [
      (MenuLanguage.english, 'Add words for 5 choices'),
      (MenuLanguage.vietnamese, 'Thêm chữ cho 5 lựa chọn'),
    ]) {
      testWidgets('leave the button where it was on a small phone with large '
          'text, in ${menuLanguage.language!.name}', (tester) async {
        await start(
          tester,
          library: allKnown(),
          menuLanguage: menuLanguage,
          size: const Size(320, 568),
          textScale: 2,
        );
        await open(tester);
        await reveal(tester, _list, find.byKey(_addWords));
        expect(textIn('languages-add-words', label), findsOneWidget);
        final place = tester.getRect(find.byKey(_addWords));
        await tester.tap(find.byKey(_addWords));
        await tester.pumpAndSettle();
        expect(boards.saveCount, 1);
        expect(tester.getRect(find.byKey(_addWords)), place);
        expect(textIn('languages-add-words', label), findsOneWidget);
      });
    }

    testWidgets('can be tried again when they could not be saved', (
      tester,
    ) async {
      await start(tester, library: originalIn(both, _lackingWords));
      boards.saveError = StateError('disk full');
      await open(tester);
      await tapIn(tester, _list, _addWords);
      expect(find.textContaining('could not be saved'), findsOneWidget);
      expect(saved().byId('food')!.words, isNot(contains(_vietnamese)));
      boards.saveError = null;
      await tapIn(tester, _list, _addWords);
      expect(saved().byId('food')!.words, contains(_vietnamese));
    });

    testWidgets('are only counted when CareBridge knows none of them', (
      tester,
    ) async {
      final board = boardOf([
        englishChoice('custom-1', label: 'Grandma’s house'),
      ], languages: both);
      await start(
        tester,
        library: BoardLibrary(boards: [board], activeId: board.id),
      );
      await open(tester);
      await reveal(tester, _list, find.text(notTranslated));
      expect(find.byKey(_addWords), findsNothing);
    });
  });

  group('the word for "I"', () {
    testWidgets('is asked only for a board that uses Vietnamese', (
      tester,
    ) async {
      await start(tester, library: originalIn(BoardLanguages.english));
      await open(tester);
      final heading = find.text('The word for “I” in Vietnamese');
      await reveal(tester, _list, find.byKey(const Key('languages-voice-en')));
      expect(heading, findsNothing);
      await tapIn(tester, _list, const Key('said-en-vi'));
      await reveal(tester, _list, heading);
    });

    testWidgets('shows how a phrase sounds with each, and none is picked for '
        'the caregiver', (tester) async {
      await start(tester);
      await open(tester);
      for (final (id, label, phrase) in const [
        ('none', 'Leave it out', 'Muốn nằm nghỉ.'),
        ('con', 'Con', 'Con muốn nằm nghỉ.'),
        ('toi', 'Tôi', 'Tôi muốn nằm nghỉ.'),
      ]) {
        final key = 'vietnamese-self-$id';
        await reveal(tester, _list, find.byKey(Key(key)));
        expect(textIn(key, label), findsOneWidget);
        expect(textIn(key, phrase), findsOneWidget);
        expect(isChosen(tester, key), id == 'none', reason: id);
      }
    });

    testWidgets('changes suggested phrases and no others, in one change that '
        'can be undone', (tester) async {
      final recorded = const ChoiceWords(
        label: 'Đồ uống',
        phrase: 'Muốn uống gì đó.',
      ).withRecording(sampleRecording);
      await start(
        tester,
        library: originalIn(
          both,
          (board) => board
              .withVisibility('drive', visible: false)
              .withEvery(
                (choice) => switch (choice.id) {
                  'rest' => choice.copyWith(
                    words: {...choice.words, _vietnamese: _written},
                  ),
                  'drink' => choice.copyWith(
                    words: {...choice.words, _vietnamese: recorded},
                  ),
                  _ => choice,
                },
              ),
        ),
      );
      final before = saved();
      String phrase(String id) => saved().byId(id)!.words[_vietnamese]!.phrase;

      await open(tester);
      await tapIn(tester, _list, const Key('vietnamese-self-em'));
      expect(boards.saveCount, 1);
      expect(saved().vietnameseSelf, VietnameseSelf.em);
      expect(phrase('food'), 'Em muốn ăn.');
      expect(phrase('drive'), 'Chở em đi chơi.', reason: 'hidden');
      expect(saved().byId('rest'), before.byId('rest'));
      expect(saved().byId('drink'), before.byId('drink'));
      expect(isChosen(tester, 'vietnamese-self-em'), isTrue);

      await tester.tap(find.byKey(_undo));
      await tester.pumpAndSettle();
      expect(saved(), before);
      expect(isChosen(tester, 'vietnamese-self-none'), isTrue);
    });

    testWidgets('is also used for words added afterwards', (tester) async {
      await start(tester, library: originalIn(both, _lackingWords));
      await open(tester);
      await tapIn(tester, _list, const Key('vietnamese-self-con'));
      await tapIn(tester, _list, _addWords);
      expect(saved().byId('food')!.words[_vietnamese]!.phrase, 'Con muốn ăn.');
    });
  });

  group('layout with words missing, another board, and a message', () {
    testEveryLayout(
      _list,
      open:
          (
            tester, {
            required menuLanguage,
            required size,
            required textScale,
          }) async {
            final home = originalIn(both, _lackingWords).active;
            await start(
              tester,
              library: BoardLibrary(
                boards: [
                  home.withName('School and the long drive home'),
                  home.copyWith(id: 'board-2', name: 'Home'),
                ],
                activeId: home.id,
              ),
              menuLanguage: menuLanguage,
              size: size,
              textScale: textScale,
            );
            await open(tester);
            await tapIn(tester, _list, const Key('said-vi-en'));
            expect(find.byKey(_undo).hitTestable(), findsOneWidget);
          },
    );
  });
}
