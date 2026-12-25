// Folders, further pages, favorites, recent choices, and the board's buttons,
// as the communicator uses them.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

var _time = DateTime(2026);

final _food = englishChoice(
  'food',
  label: 'Food',
  phrase: 'I would like something to eat.',
  inside: [
    englishChoice('rice', label: 'Rice'),
    englishChoice(
      'fruit',
      label: 'Fruit',
      inside: [englishChoice('mango', label: 'Mango')],
    ),
  ],
);

Board _board({
  List<BoardChoice>? choices,
  BoardOptions options = const BoardOptions(),
  BoardLanguages languages = BoardLanguages.english,
  List<String> favoriteIds = const [],
}) => boardOf(
  choices ??
      [
        _food,
        englishChoice('drink', label: 'Drink'),
        englishChoice('rest', label: 'Rest'),
      ],
  quickAnswers: [
    englishChoice('yes', label: 'Yes', phrase: 'Yes.'),
    englishChoice('no', label: 'No', phrase: 'No.'),
  ],
  options: options,
  languages: languages,
  favoriteIds: favoriteIds,
);

Future<void> _pump(
  WidgetTester tester,
  Board board, {
  Size size = const Size(390, 844),
  FakeSpeechService? speech,
  HoldTime hold = HoldTime.none,
  RepeatPause repeatPause = RepeatPause.standard,
  bool showsMessage = true,
}) {
  _time = DateTime(2026);
  return pumpCareBridge(
    tester,
    size: size,
    speech: speech,
    store: FakePreferencesStore(
      Preferences(
        display: DisplayPreferences(showsMessage: showsMessage),
        touch: TouchPreferences(hold: hold, repeatPause: repeatPause),
      ),
    ),
    boardStore: FakeBoardLibraryStore(
      BoardLibrary(boards: [board], activeId: board.id),
    ),
    now: () => _time,
  );
}

/// Taps some time after whatever came before.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  _time = _time.add(const Duration(seconds: 2));
  await tester.tap(finder);
  await tester.pump();
}

Finder _button(String name) => find.byKey(Key('board-$name'));

String _place(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(of: _button('place'), matching: find.byType(RichText)),
    )
    .map((text) => text.text.toPlainText())
    .last;

String _phrase(WidgetTester tester) => tester
    .widgetList<RichText>(
      find.descendant(
        of: find.byKey(const Key('confirmation-phrase')),
        matching: find.byType(RichText),
      ),
    )
    .map((text) => text.text.toPlainText())
    .join(' / ');

/// Everything that is on every page.
Map<String, Rect> _steadyParts(WidgetTester tester) => {
  for (final key in [
    'confirmation-banner',
    'settings-button',
    'communication-grid',
    'choice-yes',
    'choice-no',
    'board-back',
    'board-place',
  ])
    key: tester.getRect(find.byKey(Key(key))),
};

void main() {
  setUpAll(loadSdkFonts);

  group('a folder', () {
    testWidgets('says its phrase and shows its choices; Back leads out again', (
      tester,
    ) async {
      final speech = FakeSpeechService();
      await _pump(tester, _board(), speech: speech);
      expect(_place(tester), 'Main page');

      await _tap(tester, choiceFinder('food'));
      expect(_phrase(tester), 'I would like something to eat.');
      expect(_place(tester), 'Food');
      expect(choiceFinder('rice'), findsOneWidget);
      expect(choiceFinder('drink'), findsNothing);

      await _tap(tester, choiceFinder('rice'));
      expect(_phrase(tester), 'I want Rice.');
      await _tap(tester, choiceFinder('fruit'));
      expect(_place(tester), 'Fruit');
      expect(choiceFinder('mango'), findsOneWidget);

      await _tap(tester, _button('back'));
      expect(_place(tester), 'Food');
      await _tap(tester, _button('back'));
      expect(_place(tester), 'Main page');
      expect(choiceFinder('drink'), findsOneWidget);
      expect(
        _phrase(tester),
        'I want Fruit.',
        reason: 'going back takes nothing back',
      );
      expect(speech.spokenPhrases, [
        'I would like something to eat.',
        'I want Rice.',
        'I want Fruit.',
      ]);
    });

    testWidgets('tells a screen reader what it says and that it opens more', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final toys = BoardChoice(
        id: 'toys',
        words: const {
          BoardLanguage.english: ChoiceWords(
            label: 'Toys',
            phrase: 'I want to play.',
          ),
          BoardLanguage.vietnamese: ChoiceWords(
            label: 'Đồ chơi',
            phrase: 'Con muốn chơi.',
          ),
        },
        picture: const NoPicture(),
        colorId: 'white',
        folder: ChoiceFolder(
          choices: [englishChoice('ball', label: 'Ball')],
          saysPhrase: false,
        ),
      );
      await _pump(
        tester,
        _board(
          choices: [_food, toys],
          languages: const BoardLanguages(
            shown: [BoardLanguage.vietnamese, BoardLanguage.english],
            spoken: [BoardLanguage.english],
          ),
        ),
      );

      String hint(String label) =>
          tester.getSemantics(find.bySemanticsLabel(label)).hint;
      expect(
        hint('Food'),
        'Says: I would like something to eat. Opens more choices.',
      );
      expect(hint('Đồ chơi, Toys'), 'Mở thêm lựa chọn.');
      handle.dispose();
    });

    testWidgets('moves nothing but the choices', (tester) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        await _pump(tester, _board(), size: size);
        final before = _steadyParts(tester);
        await _tap(tester, choiceFinder('food'));
        expect(_steadyParts(tester), before, reason: '$size');
        await _tap(tester, choiceFinder('rice'));
        expect(_steadyParts(tester), before, reason: '$size');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('the second tap of a double tap chooses nothing inside it', (
      tester,
    ) async {
      final speech = FakeSpeechService();
      await _pump(tester, _board(), speech: speech);
      final spot = tester.getCenter(choiceFinder('food'));
      _time = _time.add(const Duration(seconds: 2));
      await tester.tapAt(spot);
      await tester.pump();
      expect(
        tester.getRect(choiceFinder('rice')).contains(spot),
        isTrue,
        reason: 'a choice is now where the folder was',
      );
      _time = _time.add(const Duration(milliseconds: 200));
      await tester.tapAt(spot);
      await tester.pump();
      expect(_phrase(tester), 'I would like something to eat.');
      expect(speech.requests, hasLength(1));

      _time = _time.add(const Duration(milliseconds: 201));
      await tester.tapAt(spot);
      await tester.pump();
      expect(_phrase(tester), 'I want Rice.');
    });

    testWidgets('nor does one that comes down early and is lifted late', (
      tester,
    ) async {
      for (final hold in [HoldTime.none, HoldTime.short]) {
        final speech = FakeSpeechService();
        await _pump(tester, _board(), speech: speech, hold: hold);
        Future<void> wait(int milliseconds) async {
          _time = _time.add(Duration(milliseconds: milliseconds));
          await tester.pump(Duration(milliseconds: milliseconds));
        }

        final spot = tester.getCenter(choiceFinder('food'));
        Future<void> touch() async {
          final finger = await tester.startGesture(spot);
          await wait(320);
          await finger.up();
          await tester.pump();
        }

        await wait(2000);
        await touch();
        expect(_place(tester), 'Food');
        await wait(hold == HoldTime.none ? 200 : 100);
        await touch();
        expect(speech.requests, hasLength(1), reason: hold.name);

        await wait(400);
        await touch();
        expect(_phrase(tester), 'I want Rice.');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('is left by one page at a time, even by a second touch that '
        'is lifted late', (tester) async {
      await _pump(tester, _board());
      await _tap(tester, choiceFinder('food'));
      await _tap(tester, choiceFinder('fruit'));
      expect(_place(tester), 'Fruit');
      await _tap(tester, _button('back'));
      Future<void> wait(int milliseconds) async {
        _time = _time.add(Duration(milliseconds: milliseconds));
        await tester.pump(Duration(milliseconds: milliseconds));
      }

      await wait(200);
      final finger = await tester.startGesture(
        tester.getCenter(_button('back')),
      );
      await wait(320);
      await finger.up();
      await tester.pump();
      expect(_place(tester), 'Food');

      await wait(100);
      await tester.tap(_button('back'));
      await tester.pump();
      expect(_place(tester), 'Main page');
    });

    testWidgets('opens again right after Back, however long a repeat waits', (
      tester,
    ) async {
      await _pump(tester, _board(), repeatPause: RepeatPause.five);
      await _tap(tester, choiceFinder('food'));
      for (final button in [_button('back'), choiceFinder('food')]) {
        _time = _time.add(const Duration(milliseconds: 500));
        await tester.tap(button);
        await tester.pump();
      }
      expect(_place(tester), 'Food');
      expect(choiceFinder('rice'), findsOneWidget);
    });

    testWidgets('leads back to the part of the page it was opened from, and '
        'begins with its own first part', (tester) async {
      await _pump(
        tester,
        _board(
          choices: [
            for (var i = 1; i <= 23; i++) englishChoice('choice$i'),
            englishChoice(
              'last',
              inside: [for (var i = 1; i <= 24; i++) englishChoice('in$i')],
            ),
          ],
        ),
      );
      expect(_place(tester), '1 / 2');
      await _tap(tester, _button('next'));
      for (var visit = 0; visit < 2; visit++) {
        await _tap(tester, choiceFinder('last'));
        expect(choiceFinder('in1'), findsOneWidget);
        await _tap(tester, _button('next'));
        expect(choiceFinder('in24'), findsOneWidget);
        await _tap(tester, _button('back'));
        expect(_place(tester), '2 / 2');
        expect(choiceFinder('last'), findsOneWidget);
      }
    });

    testWidgets('leaves the quick answers in reach at once', (tester) async {
      await _pump(tester, _board());
      await _tap(tester, choiceFinder('food'));
      await tester.tap(choiceFinder('no'));
      await tester.pump();
      expect(_phrase(tester), 'No.');
      expect(_place(tester), 'Food', reason: 'answering keeps the page open');
      expect(
        tester.getSemantics(choiceFinder('no')),
        isSemantics(isSelected: true),
        reason: 'marked as chosen like any other choice',
      );
    });

    testWidgets('says when there is nothing in it', (tester) async {
      await _pump(
        tester,
        _board(
          choices: [
            englishChoice(
              'food',
              inside: [englishChoice('rice', isVisible: false)],
            ),
          ],
        ),
      );
      await _tap(tester, choiceFinder('food'));
      expect(find.text('Nothing here yet'), findsOneWidget);
      await _tap(tester, _button('back'));
      expect(choiceFinder('food'), findsOneWidget);
    });

    testWidgets('the way back on the device leads out of it before it leaves '
        'the app', (tester) async {
      final platform = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          platform.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      Future<void> systemBack() async {
        _time = _time.add(const Duration(seconds: 2));
        await tester.binding.handlePopRoute();
        await tester.pump();
      }

      await _pump(tester, _board());
      await _tap(tester, choiceFinder('food'));
      await systemBack();
      expect(_place(tester), 'Main page');
      expect(platform, isNot(contains('SystemNavigator.pop')));
      await systemBack();
      expect(platform, contains('SystemNavigator.pop'));
    });
  });

  group('more choices than fit on a page', () {
    final board = _board(
      choices: [
        for (var i = 1; i <= 7; i++) englishChoice('c$i', label: 'Choice $i'),
      ],
      options: const BoardOptions(choicesPerPage: 3),
    );

    testWidgets('are reached by turning pages, where every place stays put', (
      tester,
    ) async {
      await _pump(tester, board);
      expect(_place(tester), '1 / 3');
      final first = tester.getRect(choiceFinder('c1'));
      expect(choiceFinder('c4'), findsNothing);

      await _tap(tester, _button('previous'));
      expect(_place(tester), '1 / 3', reason: 'there is nothing before it');

      await _tap(tester, _button('next'));
      expect(_place(tester), '2 / 3');
      expect(tester.getRect(choiceFinder('c4')), first);
      await _tap(tester, _button('next'));
      expect(tester.getRect(choiceFinder('c7')), first);
      await _tap(tester, _button('next'));
      expect(_place(tester), '3 / 3');

      await _tap(tester, _button('previous'));
      expect(_place(tester), '2 / 3');
    });

    testWidgets('a page that is taken away shows the last one left', (
      tester,
    ) async {
      await _pump(tester, board);
      await _tap(tester, _button('next'));
      await _tap(tester, _button('next'));
      final library = careBridge(tester).library;
      library.beginVisit();
      await library.edit(board.id, (board) => board.withRemoved('c7'));
      await tester.pump();
      expect(_place(tester), '2 / 2');
      expect(choiceFinder('c4'), findsOneWidget);
      await _tap(tester, _button('previous'));
      expect(choiceFinder('c1'), findsOneWidget);
    });
  });

  group('the other buttons', () {
    testWidgets('open the favorites, in their own order', (tester) async {
      await _pump(
        tester,
        _board(
          options: const BoardOptions(showsFavorites: true),
          favoriteIds: ['mango', 'drink'],
        ),
      );
      await _tap(tester, _button('favorites'));
      expect(_place(tester), 'Favorites');
      expect(
        tester.getTopLeft(choiceFinder('mango')).dy,
        lessThanOrEqualTo(tester.getTopLeft(choiceFinder('drink')).dy),
      );
      await _tap(tester, choiceFinder('mango'));
      expect(_phrase(tester), 'I want Mango.');
      await _tap(tester, _button('back'));
      expect(_place(tester), 'Main page');
    });

    testWidgets('say when nothing is there yet', (tester) async {
      await _pump(
        tester,
        _board(
          options: const BoardOptions(showsFavorites: true, showsRecent: true),
        ),
      );
      await _tap(tester, _button('favorites'));
      expect(find.text('No favorites yet'), findsOneWidget);
      await _tap(tester, _button('recent'));
      expect(find.text('Nothing chosen yet'), findsOneWidget);
    });

    testWidgets('open what was chosen lately, which stays in place while its '
        'page is open', (tester) async {
      await _pump(
        tester,
        _board(options: const BoardOptions(showsRecent: true)),
      );
      await _tap(tester, choiceFinder('drink'));
      await _tap(tester, choiceFinder('rest'));
      await _tap(tester, _button('recent'));
      expect(_place(tester), 'Recent');
      final before = tester.getRect(choiceFinder('drink'));
      await _tap(tester, choiceFinder('drink'));
      expect(tester.getRect(choiceFinder('drink')), before);
    });

    testWidgets('open the latest choices that fit on one page when a board '
        'shows all at once', (tester) async {
      await _pump(
        tester,
        _board(
          choices: [
            for (final folder in ['a', 'b'])
              englishChoice(
                folder,
                inside: [
                  for (var i = 1; i <= 6; i++) englishChoice('$folder$i'),
                ],
              ),
          ],
          options: const BoardOptions(showsRecent: true),
        ),
        size: const Size(320, 568),
      );
      for (final folder in ['a', 'b']) {
        await _tap(tester, choiceFinder(folder));
        for (var i = 1; i <= 6; i++) {
          await _tap(tester, choiceFinder('$folder$i'));
        }
        await _tap(tester, _button('back'));
      }
      await _tap(tester, _button('recent'));
      expect(_place(tester), 'Recent');
      expect(_button('next'), findsNothing);
      final isShown = [
        for (final choice in boardController(tester).slots)
          choiceFinder(choice!.id).evaluate().isNotEmpty,
      ];
      expect(isShown, hasLength(12));
      expect(
        isShown.sublist(isShown.indexOf(false)),
        everyElement(isFalse),
        reason: 'only the oldest are left out',
      );
      expect(isShown.indexOf(false), greaterThanOrEqualTo(6));
    });

    testWidgets('take the message back', (tester) async {
      final speech = FakeSpeechService();
      await _pump(
        tester,
        _board(options: const BoardOptions(showsClear: true)),
        speech: speech,
      );
      await _tap(tester, choiceFinder('drink'));
      expect(find.byKey(const Key('selected-check')), findsOneWidget);
      await _tap(tester, _button('clear'));
      expect(_phrase(tester), 'Choose what you want to say');
      expect(find.byKey(const Key('selected-check')), findsNothing);
      expect(speech.stopCount, 1);

      await _tap(tester, choiceFinder('food'));
      await tester.tap(_button('clear'));
      await tester.pump();
      expect(
        _phrase(tester),
        'Choose what you want to say',
        reason: 'it does not wait for the page that just opened',
      );
    });

    testWidgets('tell a screen reader that the message was taken back', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final asks = find.semantics.byPredicate(
        (node) =>
            node.label == 'Choose what you want to say' &&
            node.flagsCollection.isLiveRegion,
      );
      for (final showsMessage in [true, false]) {
        await _pump(
          tester,
          _board(options: const BoardOptions(showsClear: true)),
          showsMessage: showsMessage,
        );
        expect(asks, findsNothing, reason: 'nobody is told at the start');
        await _tap(tester, choiceFinder('drink'));
        await _tap(tester, _button('clear'));
        expect(asks, findsOne);
        await tester.pumpWidget(const SizedBox());
      }
      semantics.dispose();
    });

    testWidgets('that have nothing to do stay where they are, turned off', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pump(
        tester,
        _board(options: const BoardOptions(showsClear: true)),
      );
      for (final (name, label) in [('back', 'Back'), ('clear', 'Clear')]) {
        expect(
          tester.getSemantics(_button(name)),
          matchesSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: false,
          ),
        );
      }
      await _tap(tester, choiceFinder('food'));
      expect(
        tester.getSemantics(_button('back')),
        matchesSemantics(
          label: 'Back',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('are in the language of the board', (tester) async {
      await _pump(
        tester,
        _board(
          options: const BoardOptions(showsClear: true),
          languages: const BoardLanguages(
            shown: [BoardLanguage.vietnamese, BoardLanguage.english],
            spoken: [BoardLanguage.vietnamese],
          ),
        ),
      );
      expect(find.text('Trở lại'), findsOneWidget);
      expect(find.text('Trang chính'), findsOneWidget);
      expect(find.text('Bỏ chọn'), findsOneWidget);
    });
  });

  testWidgets('the sign shows the whole name of a folder, in the language '
      'it was written in', (tester) async {
    final semantics = tester.ensureSemantics();
    for (final size in const [Size(390, 844), Size(844, 390)]) {
      await _pump(
        tester,
        _board(
          choices: [
            englishChoice('toys', label: 'Things to do', inside: const []),
            englishChoice(
              'family',
              label: 'Grandmother and Grandpa',
              inside: const [],
            ),
          ],
          options: const BoardOptions(
            showsFavorites: true,
            showsRecent: true,
            showsClear: true,
          ),
          languages: const BoardLanguages(
            shown: [BoardLanguage.vietnamese, BoardLanguage.english],
            spoken: [BoardLanguage.vietnamese],
          ),
        ),
        size: size,
      );
      void check(String name, BoardLanguage language) {
        final words = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: _button('place'),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is RichText && widget.text.toPlainText() == name,
            ),
          ),
        );
        expect(words.didExceedMaxLines, isFalse, reason: '$size: $name');
        expect(words.text.style!.locale, language.locale);
        final label = tester.getSemantics(_button('place')).attributedLabel;
        expect(label.string, name);
        expect(
          (label.attributes.single as LocaleStringAttribute).locale,
          language.locale,
        );
      }

      check('Trang chính', BoardLanguage.vietnamese);
      await _tap(tester, choiceFinder('toys'));
      check('Things to do', BoardLanguage.english);
      expectWholeWords(tester);
      await _tap(tester, _button('back'));
      await _tap(tester, choiceFinder('family'));
      check('Grandmother and Grandpa', BoardLanguage.english);
      expectWholeWords(tester);
      await tester.pumpWidget(const SizedBox());
    }
    semantics.dispose();
  });

  testWidgets('a screen reader hears which page opened and which part of it', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      _board(
        choices: [
          englishChoice(
            'food',
            label: 'Food',
            inside: [for (var i = 1; i <= 5; i++) englishChoice('c$i')],
          ),
        ],
        options: const BoardOptions(choicesPerPage: 4),
      ),
    );
    await _tap(tester, choiceFinder('food'));
    expect(
      tester.getSemantics(_button('place')),
      matchesSemantics(label: 'Food. Page 1 of 2', isLiveRegion: true),
    );
    await _tap(tester, _button('next'));
    expect(
      tester.getSemantics(_button('place')),
      matchesSemantics(label: 'Food. Page 2 of 2', isLiveRegion: true),
    );
    semantics.dispose();
  });

  group('a keyboard or switch', () {
    Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
      _time = _time.add(const Duration(seconds: 2));
      await tester.sendKeyEvent(key);
      await tester.pump();
      await tester.pump();
    }

    /// The key of the part of the board that has the focus.
    String focused() {
      String? found;
      primaryFocus!.context!.visitAncestorElements((element) {
        final key = element.widget.key;
        if (key is ValueKey<String> &&
            RegExp('^(choice|board|settings)-').hasMatch(key.value)) {
          found = key.value;
        }
        return found == null;
      });
      return found ?? 'nothing';
    }

    testWidgets('comes to the choices, then the quick answers, the buttons, '
        'and settings', (tester) async {
      for (final size in const [Size(390, 844), Size(844, 390)]) {
        await _pump(
          tester,
          _board(options: const BoardOptions(showsFavorites: true)),
          size: size,
        );
        final order = <String>[];
        for (var i = 0; i < 7; i++) {
          await press(tester, LogicalKeyboardKey.tab);
          order.add(focused());
        }
        expect(order.take(6), [
          'choice-food',
          'choice-drink',
          'choice-rest',
          'choice-yes',
          'choice-no',
          'board-favorites',
        ], reason: '$size: a button that is turned off is passed over');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('carries on inside the folder it opened, and Escape leads '
        'out', (tester) async {
      await _pump(tester, _board());
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.enter);
      expect(_place(tester), 'Food');
      expect(focused(), 'choice-rice');
      await press(tester, LogicalKeyboardKey.escape);
      expect(_place(tester), 'Main page');
      expect(focused(), 'choice-food');
    });

    testWidgets('held down does no more than pressed once', (tester) async {
      final speech = FakeSpeechService();
      await _pump(tester, _board(), speech: speech);

      /// As Android reports it: again after 0.4 seconds, then every 50 ms.
      Future<void> hold(LogicalKeyboardKey key) async {
        _time = _time.add(const Duration(seconds: 2));
        await tester.sendKeyDownEvent(key);
        await tester.pump();
        await tester.pump();
        _time = _time.add(const Duration(milliseconds: 400));
        for (var i = 0; i < 40; i++) {
          await tester.sendKeyRepeatEvent(key);
          await tester.pump();
          await tester.pump();
          _time = _time.add(const Duration(milliseconds: 50));
        }
        await tester.sendKeyUpEvent(key);
        await tester.pump();
      }

      await press(tester, LogicalKeyboardKey.tab);
      await hold(LogicalKeyboardKey.enter);
      expect(_place(tester), 'Food');
      expect(speech.spokenPhrases, ['I would like something to eat.']);
      await hold(LogicalKeyboardKey.space);
      expect(speech.spokenPhrases.skip(1), ['I want Rice.']);
      await hold(LogicalKeyboardKey.tab);
      expect(focused(), 'choice-fruit');
      await hold(LogicalKeyboardKey.enter);
      expect(_place(tester), 'Fruit');
      await hold(LogicalKeyboardKey.escape);
      expect(_place(tester), 'Food');
    });

    testWidgets('stays on Back after the last page back', (tester) async {
      await _pump(tester, _board());
      await _tap(tester, choiceFinder('food'));
      for (var i = 0; i < 5; i++) {
        await press(tester, LogicalKeyboardKey.tab);
      }
      expect(focused(), 'board-back');
      await press(tester, LogicalKeyboardKey.enter);
      expect(_place(tester), 'Main page');
      expect(focused(), 'board-back');
      await press(tester, LogicalKeyboardKey.enter);
      expect(_place(tester), 'Main page');
    });
  });
}
