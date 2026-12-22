// Holding to choose and ignoring repeats (issue #14): both are the
// caregiver's choice, and neither stands in the way of a keyboard, a switch,
// or a screen reader.
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_speech_service.dart';
import '../support/fake_tactile_feedback.dart';
import '../support/sample_boards.dart';

void main() {
  late FakeSpeechService speech;
  late FakeTactileFeedback haptics;
  late DateTime time;

  setUp(() {
    speech = FakeSpeechService();
    haptics = FakeTactileFeedback();
    time = DateTime.utc(2026, 9, 20, 12);
  });

  Future<void> pumpBoard(
    WidgetTester tester, {
    HoldTime hold = HoldTime.none,
    RepeatPause repeatPause = RepeatPause.standard,
    bool reducesMotion = false,
    FakeBoardLibraryStore? boards,
    Size size = const Size(390, 844),
  }) => pumpCareBridge(
    tester,
    size: size,
    speech: speech,
    haptics: haptics,
    boardStore: boards,
    now: () => time,
    store: FakePreferencesStore(
      Preferences(
        display: DisplayPreferences(reducesMotion: reducesMotion),
        touch: TouchPreferences(hold: hold, repeatPause: repeatPause),
      ),
    ),
  );

  Finder progress(String id) => find.descendant(
    of: choiceFinder(id),
    matching: find.byKey(const Key('hold-progress')),
  );

  group('holding to choose', () {
    test('is off until a caregiver turns it on', () {
      expect(Preferences.standard.touch.hold, HoldTime.none);
    });

    testWidgets('a short touch chooses nothing and gives no feedback', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long);
      await tester.tap(choiceFinder('help'));
      await tester.pumpAndSettle();
      expect(boardController(tester).message, isNull);
      expect(boardController(tester).sessionEvents, isEmpty);
      expect(speech.spokenPhrases, isEmpty);
      expect(haptics.acknowledgements, 0);
    });

    testWidgets('a held touch chooses once, before the finger is lifted', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
      );
      await tester.pump(const Duration(milliseconds: 999));
      expect(boardController(tester).message, isNull);
      await tester.pump(const Duration(milliseconds: 1));
      expect(boardController(tester).message!.choice.id, 'help');

      await tester.pump(const Duration(seconds: 3));
      await finger.up();
      await tester.pump();
      expect(speech.spokenPhrases, ['I need help.']);
      expect(haptics.acknowledgements, 1);
    });

    testWidgets('every offered time is respected exactly', (tester) async {
      for (final hold in HoldTime.values.skip(1)) {
        await tester.pumpWidget(const SizedBox());
        await pumpBoard(tester, hold: hold);
        final finger = await tester.startGesture(
          tester.getCenter(choiceFinder('food')),
        );
        await tester.pump(hold.duration - const Duration(milliseconds: 1));
        expect(boardController(tester).message, isNull, reason: hold.id);
        await tester.pump(const Duration(milliseconds: 1));
        expect(boardController(tester).message, isNotNull, reason: hold.id);
        await finger.up();
      }
    });

    testWidgets('a finger that trembles or slides on the card still chooses', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')) - const Offset(40, 0),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await finger.moveBy(Offset(10, i.isEven ? 25 : -25));
      }
      await tester.pump(const Duration(milliseconds: 200));
      expect(boardController(tester).message!.choice.id, 'help');
      await finger.up();
    });

    testWidgets('a finger that leaves the card chooses nothing, there or '
        'where it ends', (tester) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
      );
      await tester.pump(const Duration(milliseconds: 500));
      await finger.moveTo(tester.getCenter(choiceFinder('food')));
      await tester.pump(const Duration(seconds: 2));
      await finger.up();
      await tester.pump();
      expect(boardController(tester).message, isNull);
    });

    testWidgets('a hand resting on one card does not block another', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.medium);
      final palm = await tester.startGesture(
        tester.getCenter(choiceFinder('rest')),
        pointer: 7,
      );
      await tester.pump(const Duration(seconds: 1));
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('food')),
        pointer: 8,
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(boardController(tester).message!.choice.id, 'food');
      await finger.up();
      await palm.up();
    });

    testWidgets('a screen reader chooses at once', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpBoard(tester, hold: HoldTime.longest);
      tester.semantics.tap(find.semantics.byLabel('Drive'));
      await tester.pump();
      expect(speech.spokenPhrases, ['I want to go for a drive.']);
      semantics.dispose();
    });

    testWidgets('a keyboard or switch chooses at once, also after a short '
        'touch', (tester) async {
      await pumpBoard(tester, hold: HoldTime.longest);
      await tester.tap(choiceFinder('food'));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(boardController(tester).message, isNotNull);
      await tester.pumpAndSettle();
    });

    testWidgets('the card fills while it is held and empties when let go', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final card = tester.getSize(choiceFinder('help')).height;
      expect(tester.getSize(progress('help')).height, 0);
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.getSize(progress('help')).height, closeTo(card / 2, 2));
      expect(tester.getSize(progress('food')).height, 0);
      await finger.up();
      await tester.pump();
      expect(tester.getSize(progress('help')).height, 0);
    });

    testWidgets('with reduced motion the card is tinted at once instead', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long, reducesMotion: true);
      final card = tester.getSize(choiceFinder('help')).height;
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
      expect(tester.getSize(progress('help')).height, card);
      await finger.up();
      await tester.pump();
      expect(tester.getSize(progress('help')).height, 0);
    });

    testWidgets('a finger that trembles also chooses on a board that '
        'scrolls', (tester) async {
      await pumpBoard(
        tester,
        hold: HoldTime.long,
        size: const Size(320, 360),
        boards: FakeBoardLibraryStore(ReadyMadeBoards.originalLibrary()),
      );
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('food')),
      );
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await finger.moveBy(Offset(0, i.isEven ? 30 : -30));
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(boardController(tester).message!.choice.id, 'food');
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('a board that scrolls can still be scrolled', (tester) async {
      await pumpBoard(
        tester,
        hold: HoldTime.long,
        size: const Size(320, 360),
        boards: FakeBoardLibraryStore(ReadyMadeBoards.originalLibrary()),
      );
      final before = tester.getTopLeft(choiceFinder('food'));
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('food')),
      );
      for (var i = 0; i < 5; i++) {
        await finger.moveBy(const Offset(0, -20));
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pump(const Duration(seconds: 2));
      expect(tester.getTopLeft(choiceFinder('food')).dy, lessThan(before.dy));
      expect(boardController(tester).message, isNull);
      await finger.up();
      await tester.pumpAndSettle();
    });
  });

  group('the same choice again', () {
    testWidgets('counts every time when a caregiver wants it to', (
      tester,
    ) async {
      await pumpBoard(tester, repeatPause: RepeatPause.none);
      for (var i = 0; i < 3; i++) {
        await tester.tap(choiceFinder('help'));
        await tester.pump();
      }
      expect(speech.spokenPhrases, List.filled(3, 'I need help.'));
    });

    testWidgets('waits as long as the caregiver chose, and never keeps '
        'another choice waiting', (tester) async {
      await pumpBoard(tester, repeatPause: RepeatPause.two);
      await tester.tap(choiceFinder('help'));
      time = time.add(const Duration(milliseconds: 1999));
      await tester.tap(choiceFinder('help'));
      expect(speech.spokenPhrases, ['I need help.']);
      expect(haptics.acknowledgements, 1);

      await tester.tap(choiceFinder('rest'));
      expect(speech.spokenPhrases.last, 'I need to rest.');
      await tester.tap(choiceFinder('help'));
      expect(speech.spokenPhrases.last, 'I need help.');
      time = time.add(const Duration(seconds: 2));
      await tester.tap(choiceFinder('help'));
      expect(speech.spokenPhrases, hasLength(4));
      await tester.pump();
    });
  });

  testWidgets('no touch makes the device click', (tester) async {
    final sounds = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemSound.play') sounds.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpBoard(
      tester,
      boards: FakeBoardLibraryStore(libraryOf([englishChoice('food')])),
    );
    await tester.tap(choiceFinder('food'));
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(sounds, isEmpty);
  });
}
