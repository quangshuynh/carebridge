// How the board looks: the settings, and the picture of the board above them.
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/widgets/communication_choice_card.dart';
import 'package:carebridge/presentation/widgets/communication_confirmation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_backup_files.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _list = Key('look-list');
const _preview = Key('look-preview');

const _changed = DisplayPreferences(
  darkBackground: true,
  cardColors: false,
  wordSize: WordSize.largest,
  pictureSize: PictureSize.small,
  cardContent: CardContent.words,
  showsMessage: false,
  reducesMotion: true,
);

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;
  late FakeSpeechService speech;
  setUp(() {
    store = FakePreferencesStore();
    speech = FakeSpeechService();
  });

  Future<void> openLook(
    WidgetTester tester, {
    BoardLibrary? library,
    MenuLanguage menuLanguage = MenuLanguage.english,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    store.saved ??= Preferences(menuLanguage: menuLanguage);
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      store: store,
      speech: speech,
      boardStore: FakeBoardLibraryStore(library ?? originalIn(both)),
    );
    await openFromSettings(tester, const Key('settings-look'));
  }

  /// The cards in the picture, from the left.
  List<CommunicationChoiceCard> cards(WidgetTester tester) => tester
      .widgetList<CommunicationChoiceCard>(
        find.descendant(
          of: find.byKey(_preview),
          matching: find.byType(CommunicationChoiceCard),
        ),
      )
      .toList();

  String? chosenIn(WidgetTester tester) =>
      cards(tester).where((card) => card.isSelected).firstOrNull?.choice.id;

  Finder messageInPreview() => find.descendant(
    of: find.byKey(_preview),
    matching: find.byType(CommunicationConfirmation),
  );

  testWidgets('every setting is saved at once, is named on the first page, '
      'and is still set after a restart', (tester) async {
    await openLook(tester);
    const options = [
      'word-size-largest',
      'picture-size-small',
      'card-content-words',
    ];
    const switches = [
      ('card-colors', 'Off'),
      ('dark-background', 'On'),
      ('shows-message', 'Off'),
      ('reduces-motion', 'On'),
    ];
    Future<void> expectChanged() async {
      for (final key in options) {
        await reveal(tester, _list, find.byKey(Key(key)));
        expect(isChosen(tester, key), isTrue, reason: key);
      }
      for (final (name, state) in switches) {
        await reveal(tester, _list, find.byKey(Key('$name-switch')));
        expect(stateOf(tester, name), state, reason: name);
      }
    }

    for (final key in options) {
      await tapIn(tester, _list, Key(key));
    }
    for (final (name, _) in switches) {
      await tapIn(tester, _list, Key('$name-switch'));
    }
    await expectChanged();
    expect(store.saved!.display, _changed);

    await tester.pumpWidget(const SizedBox());
    await openLook(tester);
    await expectChanged();
    await goBack(tester);
    expect(
      textIn(
        'settings-look',
        'Size of words: Largest\n'
            'Size of pictures: Small\n'
            'What each choice shows: Words only\n'
            'Colors of choices: Off\n'
            'Dark background: On\n'
            'Show what was chosen: Off\n'
            'Less motion: On',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the first page says so when nothing was changed', (
    tester,
  ) async {
    await openLook(tester);
    await goBack(tester);
    expect(textIn('settings-look', 'Standard'), findsOneWidget);
    expect(store.saveCount, 0);
  });

  testWidgets('a setting that cannot be saved is used until CareBridge is '
      'closed', (tester) async {
    store.saveError = StateError('disk full');
    await openLook(tester);
    await tapIn(tester, _list, const Key('dark-background-switch'));
    expect(stateOf(tester, 'dark-background'), 'On');
    await goBack(tester);
    expect(textIn('settings-look', 'Dark background: On'), findsOneWidget);
    expect(
      careBridge(tester).preferences.preferences.display.darkBackground,
      isTrue,
    );
    expect(store.saved!.display, const DisplayPreferences());
  });

  group('the picture of the board', () {
    testWidgets('has its first choices and what the first of them shows', (
      tester,
    ) async {
      await openLook(
        tester,
        library: originalIn(
          both,
          (board) => board.withVisibility('food', visible: false),
        ),
      );
      expect(cards(tester).map((card) => card.choice.id), [
        'drink',
        'drive',
        'help',
      ]);
      expect(cards(tester).first.languages, both.shown);
      expect(chosenIn(tester), 'drink');
      expect(messageInPreview(), findsOneWidget);
      expect(find.text('I would like a drink.'), findsOneWidget);
      expect(find.text('Muốn uống gì đó.'), findsOneWidget);
    });

    testWidgets('never marks a folder that says nothing', (tester) async {
      final board = boardOf([
        englishChoice('outside', inside: [englishChoice('park')]),
        englishChoice('music'),
      ]).withFolderSpeech('outside', saysPhrase: false);
      await openLook(
        tester,
        library: BoardLibrary(boards: [board], activeId: board.id),
      );
      expect(cards(tester), hasLength(2));
      expect(chosenIn(tester), 'music');
    });

    testWidgets('follows the settings and stays as tall, so nothing below it '
        'moves', (tester) async {
      await openLook(tester);
      Rect place(String key) => tester.getRect(find.byKey(Key(key)));
      final picture = tester.getRect(find.byKey(_preview));
      final option = place('word-size-standard');

      await tapIn(tester, _list, const Key('shows-message-switch'));
      positionOf(tester, _list).jumpTo(0);
      await tester.pump();
      expect(messageInPreview(), findsNothing);
      expect(chosenIn(tester), 'food', reason: 'still marked on its card');
      expect(tester.getRect(find.byKey(_preview)), picture);
      expect(place('word-size-standard'), option);
    });

    testWidgets('is only a picture: it cannot be pressed, and neither a '
        'screen reader nor a keyboard stops at it', (tester) async {
      await openLook(tester);
      expect(find.byKey(_preview).hitTestable(), findsNothing);
      await tester.tapAt(tester.getCenter(find.byKey(_preview)));
      await tester.pump();
      expect(speech.requests, isEmpty);
      expect(boardController(tester).message, isNull);
      expect(find.bySemanticsLabel(RegExp('Food|Drink')), findsNothing);

      // The arrow back, then the first setting.
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasFocus(tester, const Key('word-size-standard')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(store.saved!.display.wordSize, WordSize.large);
    });
  });

  group('layout', () {
    testEveryLayout(_list, open: openLook);

    testWidgets('nothing in the picture is cut off on a small phone with '
        'large text, whichever language is first', (tester) async {
      for (final languages in const [both, vietnameseFirst]) {
        await openLook(
          tester,
          library: originalIn(languages),
          size: const Size(320, 568),
          textScale: 2,
        );
        expect(find.text('I would like something to eat.'), findsOneWidget);
        expect(find.text('Muốn ăn.'), findsOneWidget);
        expectWholeWords(tester);
        await tester.pumpWidget(const SizedBox());
      }
    });

    group('of the first page with everything changed', () {
      testEveryLayout(
        settingsList,
        open:
            (
              tester, {
              required menuLanguage,
              required size,
              required textScale,
            }) async {
              await pumpCareBridge(
                tester,
                size: size,
                textScale: textScale,
                store: FakePreferencesStore(
                  Preferences(display: _changed, menuLanguage: menuLanguage),
                ),
                boardStore: FakeBoardLibraryStore(originalIn(both)),
                backupFiles: FakeBackupFiles(),
              );
              await holdSettingsButton(tester);
            },
      );
    });
  });
}
