// Opening CareBridge on a slow device: nobody chooses something they have
// not seen yet, or that has just changed under their finger.
import 'dart:async';

import 'package:carebridge/app.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/board_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sample_boards.dart';

void main() {
  late FakeBoardLibraryStore boards;
  late FakeSpeechService speech;
  late DateTime time;

  Future<void> launch(WidgetTester tester) async {
    boards = FakeBoardLibraryStore(
      libraryOf([englishChoice('swim'), englishChoice('sing')]),
    )..pendingLoad = Completer();
    speech = FakeSpeechService();
    time = DateTime(2026);
    await pumpCareBridge(
      tester,
      boardStore: boards,
      speech: speech,
      now: () => time,
    );
  }

  Future<void> wait(WidgetTester tester, Duration duration) async {
    time = time.add(duration);
    await tester.pump(duration);
  }

  Future<void> boardsArrive(WidgetTester tester) async {
    boards.pendingLoad!.complete();
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the launch screen stays until the saved boards are there, and '
      'a tap on it chooses nothing', (tester) async {
    await launch(tester);
    await wait(tester, const Duration(milliseconds: 500));
    expect(tester.binding.sendFramesToEngine, isFalse);
    await tester.tapAt(const Offset(100, 400));
    await tester.pump();
    await boardsArrive(tester);
    expect(tester.binding.sendFramesToEngine, isTrue);
    expect(speech.requests, isEmpty);
    expect(boardController(tester).message, isNull);

    await tester.tap(choiceFinder('swim'));
    expect(speech.spokenPhrases, ['I want swim.']);
  });

  testWidgets('boards that come later than that give time to look before one '
      'of their choices counts', (tester) async {
    await launch(tester);
    await wait(tester, CareBridgeApp.longestLaunch);
    expect(tester.binding.sendFramesToEngine, isTrue);
    await tester.tap(choiceFinder('help'));
    expect(speech.spokenPhrases, ['I need help.']);

    await boardsArrive(tester);
    await wait(tester, const Duration(milliseconds: 50));
    await tester.tap(choiceFinder('swim'), warnIfMissed: false);
    await tester.pump();
    expect(speech.requests, hasLength(1));
    await wait(tester, const Duration(milliseconds: 400));
    await tester.tap(choiceFinder('swim'));
    expect(speech.spokenPhrases.last, 'I want swim.');
  });
}
