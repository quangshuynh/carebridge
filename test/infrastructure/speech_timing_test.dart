// What is heard when things happen close together, or an engine is slow or
// missing: from a choice on the board down to the calls the plugin makes.
import 'dart:async';

import 'package:carebridge/application/board_controller.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/infrastructure/device_speech_service.dart';
import 'package:carebridge/infrastructure/flutter_tts_voice.dart';
import 'package:carebridge/infrastructure/recording_player.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/native_speech_engine.dart';
import '../support/sample_boards.dart';

class _Player implements RecordingPlayer {
  final played = <MediaRef>[];

  @override
  Future<bool> play(MediaRef recording, {required double volume}) async {
    played.add(recording);
    return true;
  }

  @override
  Future<void> stop() async {}
}

void main() {
  final yes = englishChoice('yes', phrase: 'Yes.');
  final no = englishChoice('no', phrase: 'No.');

  /// Said by a familiar voice.
  final help = BoardChoice(
    id: 'help',
    words: {
      BoardLanguage.english: ChoiceWords(
        label: 'Help',
        phrase: 'I need help.',
        recording: sampleRecording,
      ),
    },
    picture: const NoPicture(),
    colorId: 'white',
  );

  /// Said by the device in English, then by a familiar voice.
  final eat = BoardChoice(
    id: 'eat',
    words: {
      BoardLanguage.english: const ChoiceWords(
        label: 'Eat',
        phrase: 'I want to eat.',
      ),
      BoardLanguage.vietnamese: ChoiceWords(
        label: 'Ăn',
        phrase: 'Con muốn ăn.',
        recording: sampleRecording,
      ),
    },
    picture: const NoPicture(),
    colorId: 'white',
  );

  /// Said by the device in both languages.
  final drink = BoardChoice(
    id: 'drink',
    words: const {
      BoardLanguage.english: ChoiceWords(
        label: 'Drink',
        phrase: 'I would like a drink.',
      ),
      BoardLanguage.vietnamese: ChoiceWords(
        label: 'Uống',
        phrase: 'Con muốn uống.',
      ),
    },
    picture: const NoPicture(),
    colorId: 'white',
  );

  late NativeSpeechEngine engine;
  late _Player player;
  late BoardController board;

  void start(WidgetTester tester) {
    engine = NativeSpeechEngine(tester.binding.defaultBinaryMessenger);
    player = _Player();
    board = BoardController(
      speechService: DeviceSpeechService(
        voice: FlutterTtsVoice(),
        recordings: player,
      ),
      now: tester.binding.clock.now,
      board: boardOf(
        [yes, no, help, eat, drink],
        languages: const BoardLanguages(
          shown: [BoardLanguage.english, BoardLanguage.vietnamese],
          spoken: [BoardLanguage.english, BoardLanguage.vietnamese],
        ),
      ),
    );
    addTearDown(board.dispose);
  }

  /// Lets [time] pass a little at a time, as calls and answers take turns.
  Future<void> wait(WidgetTester tester, Duration time) async {
    const step = Duration(milliseconds: 10);
    for (var passed = Duration.zero; passed < time; passed += step) {
      await tester.pump(step);
    }
  }

  testWidgets('a phrase is heard, and "speaking" ends with it', (tester) async {
    start(tester);
    unawaited(board.activate(yes));
    await wait(tester, const Duration(milliseconds: 100));
    expect(board.isSpeaking, isTrue);
    await wait(tester, const Duration(seconds: 3));
    expect(engine.heard, ['Yes.']);
    expect(board.isSpeaking, isFalse);
  });

  for (final method in [
    'stop',
    'setLanguage',
    'setSpeechRate',
    'setVolume',
    'speak',
  ]) {
    testWidgets('Stop is final, also during the call "$method"', (
      tester,
    ) async {
      start(tester);
      var isPressed = false;
      engine.onCall = (name) {
        if (name != method || isPressed) return;
        isPressed = true;
        Timer(
          const Duration(milliseconds: 1),
          () => unawaited(board.stopSpeech()),
        );
      };
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 3));
      expect(isPressed, isTrue);
      expect(engine.heard, isEmpty);
      expect(board.isSpeaking, isFalse);
    });
  }

  for (final startsLate in [false, true]) {
    testWidgets('a corrected answer is heard although the first was '
        '${startsLate ? 'just beginning' : 'asked for'}', (tester) async {
      start(tester);
      engine.startsWhileStopping = startsLate;
      unawaited(board.activate(yes));
      await wait(tester, const Duration(milliseconds: 150));
      expect(engine.asked, ['Yes.']);
      unawaited(board.activate(no));
      await wait(tester, const Duration(seconds: 3));
      expect(board.message!.choice.id, 'no');
      expect(engine.heard, ['No.']);
      expect(board.isSpeaking, isFalse);
    });
  }

  for (final startsLate in [false, true]) {
    testWidgets('a late report about what was replaced'
        '${startsLate ? ', which was just beginning,' : ''} does not cut '
        'short what is said now', (tester) async {
      start(tester);
      engine
        ..startsWhileStopping = startsLate
        ..reportTime = const Duration(milliseconds: 60);
      unawaited(board.activate(yes));
      await wait(tester, const Duration(milliseconds: 150));
      expect(engine.asked, ['Yes.']);
      unawaited(board.activate(drink));
      await wait(tester, const Duration(seconds: 1));
      expect(board.isSpeaking, isTrue);
      await wait(tester, const Duration(seconds: 3));
      expect(engine.heard, ['I would like a drink.', 'Con muốn uống.']);
      expect(board.isSpeaking, isFalse);
    });
  }

  group('while the engine starts', () {
    testWidgets('a recorded voice is heard without waiting', (tester) async {
      start(tester);
      engine.isReady = false;
      unawaited(board.activate(help));
      await wait(tester, const Duration(milliseconds: 500));
      expect(player.played, [sampleRecording]);
      expect(board.isSpeaking, isFalse);
    });

    testWidgets('a phrase waits, and is heard once', (tester) async {
      start(tester);
      engine.isReady = false;
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 4));
      expect(board.isSpeaking, isTrue);
      engine.start();
      await wait(tester, const Duration(seconds: 3));
      expect(engine.heard, ['Yes.']);
      expect(board.isSpeaking, isFalse);
    });

    testWidgets('only the newest phrase waits', (tester) async {
      start(tester);
      engine.isReady = false;
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 1));
      unawaited(board.activate(no));
      await wait(tester, const Duration(seconds: 1));
      engine.start();
      await wait(tester, const Duration(seconds: 3));
      expect(engine.asked, ['No.']);
      expect(engine.heard, ['No.']);
    });

    testWidgets('and takes too long, the phrase is given up rather than '
        'said long after it was chosen', (tester) async {
      start(tester);
      engine.isReady = false;
      unawaited(board.activate(drink));
      await wait(tester, const Duration(seconds: 25));
      expect(board.isSpeaking, isFalse);
      engine.start();
      await wait(tester, const Duration(seconds: 3));
      expect(engine.asked, isEmpty);
    });

    testWidgets('that reads another language by itself, the phrase is still '
        'read by a voice of its own', (tester) async {
      start(tester);
      engine
        ..isReady = false
        ..defaultLanguage = 'vi-VN';
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 1));
      engine.start();
      await wait(tester, const Duration(seconds: 3));
      expect(engine.heard, ['Yes.']);
      expect(engine.heardIn, ['en-US']);
    });
  });

  group('when the system closed the engine', () {
    /// Said by the device in Vietnamese only.
    BoardChoice vietnameseChoice(String id, String phrase) => BoardChoice(
      id: id,
      words: {BoardLanguage.vietnamese: ChoiceWords(label: id, phrase: phrase)},
      picture: const NoPicture(),
      colorId: 'white',
    );
    final rest = vietnameseChoice('rest', 'Con muốn nằm nghỉ.');
    final play = vietnameseChoice('play', 'Con muốn chơi.');

    for (final (moment, prepare)
        in <(String, Future<void> Function(WidgetTester))>[
          ('before anything was said', (tester) async {}),
          (
            'after a phrase was said',
            (tester) async {
              unawaited(board.activate(rest));
              await wait(tester, const Duration(seconds: 3));
            },
          ),
          (
            'after a phrase was stopped',
            (tester) async {
              unawaited(board.activate(rest));
              await wait(tester, const Duration(milliseconds: 500));
              unawaited(board.stopSpeech());
              await wait(tester, const Duration(seconds: 1));
            },
          ),
          (
            'in the middle of a phrase',
            (tester) async {
              unawaited(board.activate(rest));
              await wait(tester, const Duration(milliseconds: 800));
            },
          ),
        ]) {
      testWidgets('$moment, Vietnamese is still heard, read by its own '
          'voice', (tester) async {
        start(tester);
        await prepare(tester);
        engine
          ..close()
          ..heard.clear()
          ..heardIn.clear();
        unawaited(board.activate(rest));
        await wait(tester, const Duration(seconds: 4));
        expect(engine.heard, ['Con muốn nằm nghỉ.']);
        expect(engine.heardIn, ['vi-VN']);
        expect(board.isSpeaking, isFalse);
      });
    }

    testWidgets('and something else is chosen while it starts again, only '
        'that is heard', (tester) async {
      start(tester);
      engine.close();
      unawaited(board.activate(rest));
      await wait(tester, const Duration(milliseconds: 100));
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 4));
      expect(engine.heard, ['Yes.']);
      expect(engine.heardIn, ['en-US']);
    });

    testWidgets('and the same is chosen again because nothing was heard yet, '
        'it is still read by its own voice', (tester) async {
      start(tester);
      unawaited(board.activate(rest));
      await wait(tester, const Duration(seconds: 3));
      engine
        ..connectingTime = const Duration(milliseconds: 1500)
        ..close()
        ..heard.clear()
        ..heardIn.clear();
      unawaited(board.activate(rest));
      await wait(tester, const Duration(seconds: 1));
      expect(engine.asked, hasLength(1), reason: 'it still starts');
      unawaited(board.activate(rest));
      await wait(tester, const Duration(seconds: 4));
      expect(engine.heard, ['Con muốn nằm nghỉ.']);
      expect(engine.heardIn, ['vi-VN']);
    });

    testWidgets('and something else is chosen at any moment of that, it is '
        'read by its own voice', (tester) async {
      for (var gap = 1; gap <= 50; gap++) {
        start(tester);
        // What is said first finds out that there is a voice.
        unawaited(board.activate(rest));
        await wait(tester, const Duration(seconds: 2));
        engine
          ..close()
          ..heard.clear()
          ..heardIn.clear();
        unawaited(board.activate(rest));
        await tester.pump(Duration(milliseconds: gap));
        unawaited(board.activate(play));
        await wait(tester, const Duration(seconds: 3));
        expect(engine.heard, ['Con muốn chơi.'], reason: '$gap ms later');
        expect(engine.heardIn, ['vi-VN'], reason: '$gap ms later');
      }
    });

    testWidgets('its voices can still be chosen in settings', (tester) async {
      start(tester);
      engine.close();
      var voices = const <DeviceVoice>[];
      unawaited(
        FlutterTtsVoice()
            .voicesFor(BoardLanguage.vietnamese)
            .then((found) => voices = found),
      );
      await wait(tester, const Duration(seconds: 4));
      expect(voices, isNotEmpty);
    });
  });

  testWidgets('a phrase that was stopped does not make the next one wait for '
      'a search for voices', (tester) async {
    start(tester);
    unawaited(board.activate(drink));
    await wait(tester, const Duration(milliseconds: 1500));
    expect(engine.calls, contains('getVoices'));
    unawaited(board.stopSpeech());
    await wait(tester, const Duration(milliseconds: 500));
    engine.calls.clear();
    unawaited(board.activate(drink));
    await wait(tester, const Duration(seconds: 4));
    expect(engine.heard.last, 'Con muốn uống.');
    expect(engine.calls, isNot(contains('getVoices')));
  });

  group('without an engine', () {
    testWidgets('"speaking" ends at once, and no phrase is asked for, which '
        'the plugin does not get over', (tester) async {
      start(tester);
      engine.exists = false;
      for (final choice in [yes, no]) {
        unawaited(board.activate(choice));
        await wait(tester, const Duration(seconds: 1));
        expect(board.message!.choice, choice);
        expect(board.isSpeaking, isFalse);
      }
      expect(engine.calls, isNot(contains('speak')));
    });

    testWidgets('a recorded second language is still heard', (tester) async {
      start(tester);
      engine.exists = false;
      unawaited(board.activate(eat));
      await wait(tester, const Duration(seconds: 1));
      expect(player.played, [sampleRecording]);
    });

    testWidgets('for a while, what was chosen then is not said later', (
      tester,
    ) async {
      start(tester);
      engine.onCall = (method) {
        // It is gone just as it is asked.
        if (method == 'speak') {
          engine
            ..close()
            ..exists = false;
        }
      };
      unawaited(board.activate(yes));
      await wait(tester, const Duration(seconds: 12));
      expect(board.isSpeaking, isFalse);
      engine.exists = true;
      unawaited(FlutterTtsVoice().voicesFor(BoardLanguage.vietnamese));
      await wait(tester, const Duration(seconds: 4));
      expect(engine.asked, ['Yes.']);
      expect(engine.heard, isEmpty);
    });
  });
}
