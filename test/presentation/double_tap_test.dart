import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_settings_code_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart' hide answer;
import 'form/form_harness.dart';

/// Two taps at one place, as quick as a double tap.
Future<void> _doubleTapAt(WidgetTester tester, Offset place) async {
  await tester.tapAt(place);
  for (var frame = 0; frame < 12; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.tapAt(place);
  await tester.pumpAndSettle();
}

/// Three places on the control with [key]: near its upper edge, in the
/// middle, and near its lower edge.
List<Offset> _placesOn(WidgetTester tester, String key) {
  final control = tester.getRect(find.byKey(Key(key)));
  return [
    control.topCenter + const Offset(0, 14),
    control.center,
    control.bottomCenter - const Offset(0, 14),
  ];
}

/// Where the second tap of a double tap lands, the first may just have
/// brought up a question or another page. It must not answer the one or
/// change anything on the other.
void main() {
  setUpAll(loadSdkFonts);

  const phone = Size(320, 568);
  const sideways = Size(844, 390);

  late FakeBoardLibraryStore boards;
  late FakePreferencesStore preferences;
  setUp(() {
    boards = FakeBoardLibraryStore(fullLibrary());
    preferences = FakePreferencesStore();
  });

  Future<void> openStartOver(WidgetTester tester, Size size) async {
    await pumpCareBridge(
      tester,
      size: size,
      boardStore: boards,
      store: preferences,
    );
    await openFromSettings(tester, const Key('settings-start-over'));
    final position = positionOf(tester, const Key('start-over-list'));
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
  }

  for (final size in const [phone, sideways]) {
    for (final language in [MenuLanguage.english, MenuLanguage.vietnamese]) {
      testWidgets('"Erase everything" pressed twice only asks: ${size.width} '
          'by ${size.height}, ${language.name}', (tester) async {
        preferences.saved = Preferences(menuLanguage: language);
        await openStartOver(tester, size);
        for (final place in _placesOn(tester, 'erase-everything')) {
          await _doubleTapAt(tester, place);
          expect(boards.saved, fullLibrary());
          expect(find.byKey(const Key('erase-confirmation')), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('erase-confirmation')), findsNothing);
        }
      });
    }
  }

  testWidgets('the question can be answered a moment later', (tester) async {
    await openStartOver(tester, phone);
    await tester.tap(find.byKey(const Key('erase-everything')));
    await tester.pumpAndSettle();
    await answer(tester, 'erase-confirm');
    expect(boards.saved, isNull);
  });

  testWidgets('a screen reader can answer it at once', (tester) async {
    await openStartOver(tester, phone);
    await tester.tap(find.byKey(const Key('erase-everything')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    tester.semantics.performAction(
      find.semantics.byLabel('Keep everything'),
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('erase-confirmation')), findsNothing);
    expect(boards.saved, fullLibrary());
  });

  for (final size in const [phone, sideways, Size(1024, 768)]) {
    testWidgets('"Cancel" pressed twice keeps what was typed: ${size.width} '
        'by ${size.height}', (tester) async {
      final device = FormDevice();
      await device.start(tester, size: size);
      await openForm(tester);
      await typeWords(tester);
      FocusManager.instance.primaryFocus?.unfocus();
      await show(tester, find.byKey(const Key('choice-cancel')));
      for (final place in _placesOn(tester, 'choice-cancel')) {
        await _doubleTapAt(tester, place);
        expect(find.byKey(const Key('discard-confirmation')), findsOneWidget);
        await answer(tester, 'discard-cancel');
      }
      expect(isFormOpen(), isTrue);
      final phrase = find.byKey(const Key('choice-phrase-field'));
      await show(tester, phrase);
      expect(
        find.descendant(of: phrase, matching: find.text('I want to swim.')),
        findsOneWidget,
      );
    });

    testWidgets('an answer pressed twice changes nothing on the page below: '
        '${size.width} by ${size.height}', (tester) async {
      await pumpCareBridge(tester, size: size, boardStore: boards);
      await openEditor(tester);
      await openChoice(tester, 'drink');
      for (var place = 0; place < 3; place++) {
        await tapIn(tester, detailList, const Key('choice-delete'));
        await tester.ensureVisible(
          find.byKey(const Key('choice-delete-cancel')),
        );
        await tester.pumpAndSettle();
        await _doubleTapAt(
          tester,
          _placesOn(tester, 'choice-delete-cancel')[place],
        );
        expect(boards.saved, fullLibrary());
        expect(find.byKey(detailList), findsOneWidget);
      }
    });
  }

  for (final (link, page) in const [
    ('settings-touch', 'touch-list'),
    ('settings-sound', 'sound-list'),
  ]) {
    testWidgets('$link pressed twice changes nothing on the page it opens', (
      tester,
    ) async {
      await pumpCareBridge(
        tester,
        size: const Size(360, 800),
        boardStore: boards,
        store: preferences,
      );
      await holdSettingsButton(tester);
      final before = preferences.saved;
      final screen = tester.getRect(find.byKey(settingsList));
      // The link can be anywhere on the screen when it is pressed.
      for (var share = 0.1; share < 0.95; share += 0.1) {
        await reveal(tester, settingsList, find.byKey(Key(link)));
        final position = positionOf(tester, settingsList);
        final height = screen.top + screen.height * share;
        position.jumpTo(
          (position.pixels +
                  tester.getCenter(find.byKey(Key(link))).dy -
                  height)
              .clamp(0, position.maxScrollExtent),
        );
        await tester.pumpAndSettle();
        await _doubleTapAt(tester, tester.getCenter(find.byKey(Key(link))));
        expect(find.byKey(Key(page)), findsOneWidget);
        expect(preferences.saved, before, reason: 'pressed at $height');
        await goBack(tester);
      }
    });
  }

  testWidgets('"Back to board" pressed twice says nothing on the board', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await pumpCareBridge(tester, boardStore: boards, speech: speech);
    await holdSettingsButton(tester);
    final done = find.byKey(const Key('settings-done'));
    await reveal(tester, settingsList, done);
    await _doubleTapAt(tester, tester.getCenter(done));
    expect(find.byKey(settingsList), findsNothing);
    expect(boardController(tester).sessionEvents, isEmpty);
    expect(speech.spokenPhrases, isEmpty);
  });

  testWidgets('the last digit of the code pressed twice changes nothing in '
      'settings', (tester) async {
    await pumpCareBridge(
      tester,
      boardStore: boards,
      store: preferences,
      codeStore: FakeSettingsCodeStore('1234'),
    );
    await holdSettingsButton(tester);
    for (final digit in ['1', '2', '3']) {
      await tester.tap(find.byKey(Key('code-key-$digit')));
      await tester.pumpAndSettle();
    }
    await _doubleTapAt(
      tester,
      tester.getCenter(find.byKey(const Key('code-key-4'))),
    );
    expect(find.byKey(settingsList), findsOneWidget);
    expect(preferences.saveCount, 0);
  });
}
