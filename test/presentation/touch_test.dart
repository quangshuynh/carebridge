// What hands really do to a board: they slide a little, rest on the screen,
// hold the device with a thumb over its edge, and touch with more than one
// finger.
import 'dart:async';
import 'dart:ui' show GestureSettings, PointerDeviceKind;

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_preferences_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';
import '../support/settings_harness.dart';

void main() {
  late FakeSpeechService speech;
  late DateTime time;
  setUp(() {
    speech = FakeSpeechService();
    time = DateTime.utc(2026, 9, 20, 12);
  });

  /// As on Android, which gives up on a tap that moves by more than 8 points.
  Future<void> pumpBoard(
    WidgetTester tester, {
    HoldTime hold = HoldTime.none,
    BoardLibrary? boards,
    Size size = const Size(390, 844),
  }) async {
    tester.view.gestureSettings = const GestureSettings(physicalTouchSlop: 8);
    addTearDown(tester.view.resetGestureSettings);
    await pumpCareBridge(
      tester,
      size: size,
      speech: speech,
      now: () => time,
      store: FakePreferencesStore(
        Preferences(touch: TouchPreferences(hold: hold)),
      ),
      boardStore: FakeBoardLibraryStore(
        boards ?? ReadyMadeBoards.originalLibrary(),
      ),
    );
  }

  Future<void> tapAndSlide(
    WidgetTester tester,
    Finder target,
    Offset way,
  ) async {
    final finger = await tester.startGesture(tester.getCenter(target));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 30));
      await finger.moveBy(way / 4);
    }
    await finger.up();
    await tester.pump();
  }

  String? chosen(WidgetTester tester) =>
      boardController(tester).message?.choice.id;

  group('a tap', () {
    for (final (device, size) in const [
      ('a phone', Size(390, 844)),
      ('a phone held sideways', Size(844, 390)),
      ('a tablet', Size(820, 1180)),
    ]) {
      testWidgets('that slides still chooses the card it began and ended on, '
          'on $device', (tester) async {
        await pumpBoard(tester, size: size);
        for (final (id, way) in const [
          ('help', Offset(10, 0)),
          ('food', Offset(0, -12)),
          ('drink', Offset(-30, 20)),
          ('rest', Offset(25, -30)),
        ]) {
          await tapAndSlide(tester, choiceFinder(id), way);
          expect(chosen(tester), id);
        }
        expect(speech.spokenPhrases, hasLength(4));
      });
    }

    testWidgets('that slides onto another card chooses neither', (
      tester,
    ) async {
      await pumpBoard(tester);
      final way =
          tester.getCenter(choiceFinder('drink')) -
          tester.getCenter(choiceFinder('food'));
      await tapAndSlide(tester, choiceFinder('food'), way);
      expect(chosen(tester), isNull);
      // Nor does one that only just crosses the edge of the card.
      final card = tester.getRect(choiceFinder('food'));
      final finger = await tester.startGesture(card.centerRight - _inside);
      await finger.moveBy(_inside * 2);
      await finger.up();
      await tester.pump();
      expect(chosen(tester), isNull);
    });

    testWidgets('may be as slow as it likes', (tester) async {
      await pumpBoard(tester);
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
      );
      await tester.pump(const Duration(seconds: 5));
      expect(chosen(tester), isNull);
      await finger.up();
      expect(chosen(tester), 'help');
      await tester.pump();
    });

    testWidgets('that slides also works on every other button, and to stop '
        'the voice', (tester) async {
      await pumpBoard(
        tester,
        boards: _with(const BoardOptions(choicesPerPage: 4)),
      );
      speech.pendingSpeech = Completer();
      await tapAndSlide(
        tester,
        find.byKey(const Key('board-next')),
        const Offset(12, 6),
      );
      expect(boardController(tester).turnedTo, 1);
      time = time.add(const Duration(seconds: 1));
      await tapAndSlide(tester, choiceFinder('no'), const Offset(-12, 5));
      expect(chosen(tester), 'no');
      expect(boardController(tester).isSpeaking, isTrue);
      await tapAndSlide(
        tester,
        find.byKey(const Key('confirmation-banner')),
        const Offset(20, 4),
      );
      expect(boardController(tester).isSpeaking, isFalse);
      expect(chosen(tester), 'no');
    });

    testWidgets('that slides chooses, and a swipe scrolls, where a window is '
        'too small for the board', (tester) async {
      await pumpBoard(tester, size: const Size(320, 220));
      final position = tester
          .state<ScrollableState>(
            find
                .ancestor(
                  of: find.byKey(const Key('communication-grid')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      expect(position.maxScrollExtent, greaterThan(30));
      await tapAndSlide(tester, choiceFinder('food'), const Offset(5, -24));
      expect(chosen(tester), 'food');
      expect(position.pixels, 0);
      await tapAndSlide(tester, choiceFinder('drink'), const Offset(0, -90));
      expect(chosen(tester), 'food');
      expect(position.pixels, greaterThan(0));
      await tester.pumpAndSettle();
    });

    testWidgets('with another button of a mouse chooses nothing', (
      tester,
    ) async {
      await pumpBoard(tester);
      await tester.tap(
        choiceFinder('help'),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryButton,
      );
      expect(chosen(tester), isNull);
      await tester.tap(choiceFinder('help'), kind: PointerDeviceKind.mouse);
      expect(chosen(tester), 'help');
      await tester.pump();
    });
  });

  group('a hand resting on the screen', () {
    Future<TestGesture> rest(WidgetTester tester, String id) async {
      final card = tester.getRect(choiceFinder(id));
      final hand = await tester.startGesture(
        card.bottomLeft + const Offset(25, -25),
        pointer: 70,
      );
      await tester.pump(const Duration(seconds: 1));
      return hand;
    }

    testWidgets('does not keep a finger from choosing the same card, and '
        'chooses nothing when it is lifted', (tester) async {
      await pumpBoard(tester);
      final hand = await rest(tester, 'help');
      expect(chosen(tester), isNull);
      await tester.tap(choiceFinder('help'), pointer: 71);
      expect(chosen(tester), 'help');
      expect(speech.spokenPhrases, ['I need help.']);
      time = time.add(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 3));
      await hand.up();
      await tester.pumpAndSettle();
      expect(speech.spokenPhrases, ['I need help.']);
    });

    testWidgets('does not replace what a finger chose elsewhere when it is '
        'lifted', (tester) async {
      await pumpBoard(tester);
      final hand = await rest(tester, 'help');
      await tester.tap(choiceFinder('food'), pointer: 71);
      expect(chosen(tester), 'food');
      await tester.pump(const Duration(seconds: 1));
      await hand.up();
      await tester.pumpAndSettle();
      expect(chosen(tester), 'food');
      expect(speech.spokenPhrases, hasLength(1));

      // It is a finger like any other from then on.
      await tester.tap(choiceFinder('help'), pointer: 70);
      expect(chosen(tester), 'help');
      await tester.pump();
    });

    testWidgets('does not stop the voice when it is lifted', (tester) async {
      await pumpBoard(tester);
      speech.pendingSpeech = Completer();
      final banner = find.byKey(const Key('confirmation-banner'));
      await tester.tap(choiceFinder('food'), pointer: 71);
      await tester.pump();
      final hand = await tester.startGesture(
        tester.getCenter(banner),
        pointer: 70,
      );
      await tester.tap(choiceFinder('drink'), pointer: 72);
      await tester.pump();
      await hand.up();
      await tester.pump();
      expect(boardController(tester).isSpeaking, isTrue);
      await tester.tap(banner);
      expect(boardController(tester).isSpeaking, isFalse);
      await tester.pump();
    });

    testWidgets('does not get in the way of a key or switch', (tester) async {
      await pumpBoard(tester);
      final hand = await rest(tester, 'food');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(chosen(tester), 'food');
      time = time.add(const Duration(seconds: 3));
      await hand.up();
      await tester.pumpAndSettle();
      expect(speech.spokenPhrases, hasLength(1));

      speech.pendingSpeech = Completer();
      await tester.tap(choiceFinder('drink'), pointer: 71);
      final other = await rest(tester, 'help');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      expect(boardController(tester).isSpeaking, isFalse);
      await other.up();
      await tester.pumpAndSettle();
      expect(chosen(tester), 'drink');
    });
  });

  group('holding to choose', () {
    double fill(WidgetTester tester, String id) =>
        tester
            .getSize(
              find.descendant(
                of: choiceFinder(id),
                matching: find.byKey(const Key('hold-progress')),
              ),
            )
            .height /
        tester.getSize(choiceFinder(id)).height;

    testWidgets('goes on with the finger that is still there when the edge '
        'of the hand, which came first, leaves', (tester) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final card = tester.getRect(choiceFinder('help'));
      final edge = await tester.startGesture(
        card.bottomLeft + const Offset(25, -25),
        pointer: 70,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      final finger = await tester.startGesture(card.center, pointer: 71);
      await tester.pump(const Duration(milliseconds: 500));
      expect(fill(tester, 'help'), closeTo(0.7, 0.02));
      await edge.up();
      await tester.pump();
      expect(fill(tester, 'help'), closeTo(0.5, 0.02));
      await tester.pump(const Duration(milliseconds: 400));
      expect(fill(tester, 'help'), closeTo(0.9, 0.02));
      expect(chosen(tester), isNull);
      await tester.pump(const Duration(milliseconds: 100));
      expect(chosen(tester), 'help');
      await tester.pump();
      expect(fill(tester, 'help'), 0);
      await finger.up();
      await tester.pumpAndSettle();
    });

    testWidgets('chooses once, however many fingers are held', (tester) async {
      await pumpBoard(tester, hold: HoldTime.short);
      final card = tester.getRect(choiceFinder('help'));
      final hand = [
        for (var i = 0; i < 4; i++)
          await tester.startGesture(
            card.centerLeft + Offset(20 + 20.0 * i, 0),
            pointer: 70 + i,
          ),
      ];
      for (var i = 0; i < 20; i++) {
        time = time.add(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(speech.spokenPhrases, ['I need help.']);
      for (final finger in hand) {
        await finger.up();
      }
      await tester.pumpAndSettle();
      expect(speech.spokenPhrases, ['I need help.']);
    });

    testWidgets('is not interrupted by a choice made with another finger', (
      tester,
    ) async {
      await pumpBoard(tester, hold: HoldTime.long);
      final first = await tester.startGesture(
        tester.getCenter(choiceFinder('help')),
        pointer: 70,
      );
      await tester.pump(const Duration(milliseconds: 400));
      final second = await tester.startGesture(
        tester.getCenter(choiceFinder('food')),
        pointer: 71,
      );
      await tester.pump(const Duration(milliseconds: 600));
      expect(chosen(tester), 'help');
      await tester.pump(const Duration(milliseconds: 400));
      expect(chosen(tester), 'food');
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
    });
  });

  for (final hold in [HoldTime.none, HoldTime.medium]) {
    testWidgets('a hand that trembles gets the same result where the touch '
        'settings are tried, with ${hold.name} hold', (tester) async {
      await pumpBoard(tester, hold: hold);
      await holdSettingsButton(tester);
      await tapIn(tester, settingsList, const Key('settings-touch'));
      const page = Key('touch-list');
      await reveal(tester, page, find.byKey(const Key('touch-tried')));
      final before = positionOf(tester, page).pixels;
      final finger = await tester.startGesture(
        tester.getCenter(choiceFinder('food')),
      );
      for (var i = 0; i < 7; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await finger.moveBy(Offset(0, i.isEven ? 30 : -30));
      }
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.text('Chosen once'), findsOneWidget);
      expect(positionOf(tester, page).pixels, before);
    });
  }
}

/// A little way in from the right edge of a card.
const _inside = Offset(6, 0);

BoardLibrary _with(BoardOptions options) => BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([
      for (final id in ['drink', 'food', 'help', 'rest', 'no', 'yes'])
        englishChoice(id),
    ], options: options),
  ],
);
