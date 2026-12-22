// Whether a phrase is being said is always visible, and it can be stopped,
// without anything on the board moving.
import 'dart:async';

import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

final _stop = find.byKey(const Key('stop-speaking'));
final _message = find.byKey(const Key('confirmation-banner'));

Map<String, Rect> _positions(WidgetTester tester) => {
  for (final key in [
    'confirmation-visual',
    'confirmation-phrase',
    'settings-button',
    'choice-food',
    'choice-finished',
  ])
    key: tester.getRect(find.byKey(Key(key))),
};

void main() {
  setUpAll(loadSdkFonts);

  testWidgets('a sign shows while a phrase is said, and nothing moves when '
      'it comes or goes', (tester) async {
    for (final size in const [
      Size(390, 844),
      Size(844, 390),
      Size(568, 320),
      Size(1024, 768),
    ]) {
      final speech = FakeSpeechService()..pendingSpeech = Completer();
      await pumpCareBridge(tester, size: size, speech: speech);
      expect(_stop, findsNothing);
      await tester.tap(choiceFinder('drink'));
      await tester.pumpAndSettle();
      expect(_stop, findsOneWidget, reason: '$size');
      expect(
        tester.getRect(_message).contains(tester.getCenter(_stop)),
        isTrue,
        reason: '$size',
      );
      final speaking = _positions(tester);

      speech.pendingSpeech!.complete();
      await tester.pumpAndSettle();
      expect(_stop, findsNothing);
      expect(_positions(tester), speaking, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a touch anywhere on the message stops it and keeps the '
      'message', (tester) async {
    final speech = FakeSpeechService()..pendingSpeech = Completer();
    await pumpCareBridge(tester, speech: speech);
    await tester.tap(_message);
    await tester.pump();
    expect(speech.stopCount, 0, reason: 'nothing is being said yet');

    await tester.tap(choiceFinder('drink'));
    await tester.pump();
    await tester.tapAt(tester.getBottomRight(_message) - const Offset(12, 12));
    await tester.pump();
    expect(speech.stopCount, 1);
    expect(_stop, findsNothing);
    expect(find.text('I would like a drink.'), findsOneWidget);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
  });

  testWidgets('a screen reader offers to stop it, in the language of the '
      'message', (tester) async {
    final semantics = tester.ensureSemantics();
    final speech = FakeSpeechService()..pendingSpeech = Completer();
    await pumpCareBridge(
      tester,
      speech: speech,
      boardStore: FakeBoardLibraryStore(
        libraryOf([
          englishChoice('food'),
          const BoardChoice(
            id: 'drink',
            words: {
              BoardLanguage.vietnamese: ChoiceWords(
                label: 'Uống',
                phrase: 'Con muốn uống nước.',
              ),
            },
            picture: IconPicture('drink'),
            colorId: 'blue',
          ),
        ]),
      ),
    );
    final button = find.semantics.byLabel('Stop speaking');
    expect(button, findsNothing);
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(button, findsOne);
    tester.semantics.tap(button);
    await tester.pump();
    expect(speech.stopCount, 1);
    expect(button, findsNothing);

    await tester.tap(choiceFinder('drink'));
    await tester.pump();
    expect(find.semantics.byLabel('Ngừng nói'), findsOne);
    semantics.dispose();
  });

  testWidgets('Escape stops it', (tester) async {
    final speech = FakeSpeechService()..pendingSpeech = Completer();
    await pumpCareBridge(tester, speech: speech);
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(speech.stopCount, 1);
    expect(_stop, findsNothing);
  });

  testWidgets('a keyboard or switch comes to it last, and stays there when '
      'nothing is said any more', (tester) async {
    for (final showsMessage in [true, false]) {
      final speech = FakeSpeechService()..pendingSpeech = Completer();
      await pumpCareBridge(
        tester,
        speech: speech,
        store: FakePreferencesStore(
          Preferences(display: DisplayPreferences(showsMessage: showsMessage)),
        ),
      );
      final ring = find.byKey(const Key('stop-focus-ring'));
      Future<void> press(LogicalKeyboardKey key) async {
        await tester.sendKeyEvent(key);
        await tester.pump();
        await tester.pump();
      }

      // Six choices and the settings button.
      for (var i = 0; i < 8; i++) {
        await press(LogicalKeyboardKey.tab);
        expect(ring, findsNothing, reason: 'there is nothing to stop');
      }
      await press(LogicalKeyboardKey.enter);
      expect(_stop, findsOneWidget);
      for (var i = 0; i < 6; i++) {
        await press(LogicalKeyboardKey.tab);
        expect(ring, findsNothing);
      }
      await press(LogicalKeyboardKey.tab);
      expect(ring, findsOneWidget);

      await press(LogicalKeyboardKey.enter);
      expect(speech.stopCount, 1);
      expect(_stop, findsNothing);
      expect(ring, findsOneWidget);
      await press(LogicalKeyboardKey.enter);
      expect(speech.stopCount, 1);
      await press(LogicalKeyboardKey.tab);
      expect(ring, findsNothing);
      await tester.pumpWidget(const SizedBox());
    }
  });

  group('without the message area', () {
    Future<void> pump(WidgetTester tester, FakeSpeechService speech) =>
        pumpCareBridge(
          tester,
          speech: speech,
          store: FakePreferencesStore(
            const Preferences(display: DisplayPreferences(showsMessage: false)),
          ),
        );

    testWidgets('speech can still be stopped', (tester) async {
      final speech = FakeSpeechService()..pendingSpeech = Completer();
      await pump(tester, speech);
      expect(_message, findsNothing);
      final before = tester.getRect(choiceFinder('drink'));
      await tester.tap(choiceFinder('drink'));
      await tester.pump();
      expect(tester.getSize(_stop).shortestSide, greaterThanOrEqualTo(56));
      expect(tester.getRect(choiceFinder('drink')), before);
      await tester.tap(_stop);
      await tester.pump();
      expect(speech.stopCount, 1);
      expect(_stop, findsNothing);
    });

    testWidgets('a screen reader still says what was chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester, FakeSpeechService());
      await tester.tap(choiceFinder('drink'));
      await tester.pumpAndSettle();
      expect(
        find.semantics.byPredicate(
          (node) =>
              node.label == 'Selected. I would like a drink.' &&
              node.flagsCollection.isLiveRegion,
        ),
        findsOne,
      );
      semantics.dispose();
    });
  });
}
