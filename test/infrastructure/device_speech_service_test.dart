import 'dart:async';

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/infrastructure/device_speech_service.dart';
import 'package:carebridge/infrastructure/flutter_tts_voice.dart';
import 'package:carebridge/infrastructure/recording_player.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../support/sample_boards.dart';

const english = BoardLanguage.english;
const vietnamese = BoardLanguage.vietnamese;
const linh = {'name': 'Linh', 'locale': 'vi-VN'};

/// Behaves like the plugin: calls succeed at once, and what the engine then
/// does is reported later as events that do not say what they belong to.
class _FakeTts implements FlutterTts {
  final calls = <String>[];
  Object? voices = [linh];
  Object? speakResult = 1;

  /// 0 when the engine does not know a language.
  Object? languageResult = 1;
  Completer<void>? pendingLanguage;
  final failing = <String>{};

  /// Whether what is said starts and ends by itself.
  bool isAutomatic = true;

  late VoidCallback onStart;
  late VoidCallback onComplete;
  late VoidCallback onCancel;
  late ErrorHandler onError;

  List<String> get said => [
    for (final call in calls)
      if (call.startsWith('speak ')) call.substring(6),
  ];

  Future<dynamic> _call(String name, [Object? argument]) async {
    calls.add(argument == null ? name : '$name $argument');
    if (failing.contains(name)) throw StateError(name);
    return 1;
  }

  @override
  void setStartHandler(VoidCallback callback) => onStart = callback;
  @override
  void setCompletionHandler(VoidCallback callback) => onComplete = callback;
  @override
  void setCancelHandler(VoidCallback callback) => onCancel = callback;
  @override
  void setErrorHandler(ErrorHandler handler) => onError = handler;

  @override
  Future<dynamic> setLanguage(String language) async {
    await _call('setLanguage', language);
    await pendingLanguage?.future;
    return languageResult;
  }

  @override
  Future<dynamic> setVoice(Map<String, String> voice) =>
      _call('setVoice', voice['name']);
  @override
  Future<dynamic> setSpeechRate(double rate) => _call('setSpeechRate', rate);
  @override
  Future<dynamic> setVolume(double volume) => _call('setVolume', volume);
  @override
  Future<dynamic> setIosAudioCategory(
    IosTextToSpeechAudioCategory category,
    List<IosTextToSpeechAudioCategoryOptions> options, [
    IosTextToSpeechAudioMode mode = IosTextToSpeechAudioMode.defaultMode,
  ]) => _call('setIosAudioCategory', category.name);
  @override
  Future<dynamic> stop() => _call('stop');
  @override
  Future<dynamic> setSharedInstance(bool sharedSession) =>
      _call('setSharedInstance', sharedSession);

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    await _call('speak', text);
    if (isAutomatic && speakResult == 1) {
      scheduleMicrotask(() {
        onStart();
        scheduleMicrotask(onComplete);
      });
    }
    return speakResult;
  }

  @override
  Future<dynamic> get getVoices async {
    if (failing.contains('getVoices')) throw StateError('getVoices');
    return voices;
  }

  @override
  Future<dynamic> isLanguageAvailable(String language) async =>
      !failing.contains('isLanguageAvailable');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePlayer implements RecordingPlayer {
  final played = <MediaRef>[];
  bool canPlay = true;

  /// Whether a recording ends by itself.
  bool isAutomatic = true;
  Completer<bool>? _playing;

  @override
  Future<bool> play(MediaRef recording, {required double volume}) async {
    played.add(recording);
    if (isAutomatic) return canPlay;
    return (_playing = Completer<bool>()).future;
  }

  @override
  Future<void> stop() async {
    _playing?.complete(true);
    _playing = null;
  }
}

void main() {
  late _FakeTts tts;
  late _FakePlayer player;
  late DeviceSpeechService service;

  setUp(() {
    tts = _FakeTts();
    player = _FakePlayer();
    service = DeviceSpeechService(
      voice: FlutterTtsVoice(tts: tts),
      recordings: player,
    );
  });

  Future<SpeechResult> say(
    String text, {
    BoardLanguage language = english,
    MediaRef? recording,
    SoundPreferences sound = const SoundPreferences(),
  }) => service.speak([
    SpokenPhrase(text, language, recording: recording),
  ], sound: sound);

  test('stops, applies the preferences, then speaks', () async {
    final result = await say(
      'I need help.',
      sound: const SoundPreferences(
        volume: SpeechVolume.quiet,
        pace: SpeechPace.slower,
      ),
    );
    expect(result.outcome, SpeechOutcome.finished);
    expect(tts.calls, [
      'stop',
      'setVolume 0.35',
      'setLanguage en-US',
      'setSpeechRate 0.32',
      'setIosAudioCategory playback',
      'speak I need help.',
    ]);
  });

  test('says each language with its own voice, in order', () async {
    final sound = const SoundPreferences().withVoice(
      vietnamese,
      const DeviceVoice(name: 'Linh', localeTag: 'vi-VN'),
    );
    final result = await service.speak(const [
      SpokenPhrase('Con muốn ăn.', vietnamese),
      SpokenPhrase('I want to eat.', english),
    ], sound: sound);
    expect(result.outcome, SpeechOutcome.finished);
    expect(tts.said, ['Con muốn ăn.', 'I want to eat.']);
    expect(
      tts.calls.where((call) => call.startsWith(RegExp('set(Lang|Voice)'))),
      ['setLanguage vi-VN', 'setVoice Linh', 'setLanguage en-US'],
    );
  });

  test('completes only when the engine says it ended', () async {
    tts.isAutomatic = false;
    var isDone = false;
    final speech = say('I need help.').whenComplete(() => isDone = true);
    await pumpEventQueue();
    expect(tts.said, ['I need help.']);
    tts.onStart();
    await pumpEventQueue();
    expect(isDone, isFalse);
    tts.onComplete();
    expect((await speech).outcome, SpeechOutcome.finished);
  });

  group('a newer message', () {
    test('replaces one that has not started', () async {
      tts.pendingLanguage = Completer<void>();
      final first = say('I would like a drink.');
      await pumpEventQueue();
      final second = say('I need help.');
      tts.pendingLanguage!.complete();
      expect((await first).outcome, SpeechOutcome.interrupted);
      expect((await second).outcome, SpeechOutcome.finished);
      expect(tts.said, ['I need help.']);
    });

    test('is not ended by the late end of the one before', () async {
      tts.isAutomatic = false;
      final first = say('I would like a drink.');
      await pumpEventQueue();
      tts.onStart();
      var isDone = false;
      final second = say('I need help.').whenComplete(() => isDone = true);
      expect((await first).outcome, SpeechOutcome.interrupted);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(tts.said.last, 'I need help.');
      tts.onCancel();
      await pumpEventQueue();
      expect(isDone, isFalse, reason: 'that end was the first message’s');
      tts
        ..onStart()
        ..onComplete();
      expect((await second).outcome, SpeechOutcome.finished);
    });

    test('is still said when the engine fails to stop', () async {
      tts.failing.add('stop');
      await say('I need help.');
      await say('I am finished.');
      expect(tts.said, ['I need help.', 'I am finished.']);
    });
  });

  group('stop', () {
    test('discards speech that has not started yet', () async {
      tts.pendingLanguage = Completer<void>();
      final speech = say('I want to go for a drive.');
      await pumpEventQueue();
      final stop = service.stop();
      tts.pendingLanguage!.complete();
      await stop;
      expect((await speech).outcome, SpeechOutcome.interrupted);
      expect(tts.said, isEmpty);
    });

    test('ends the second language too', () async {
      tts.isAutomatic = false;
      final speech = service.speak(const [
        SpokenPhrase('Con muốn ăn.', vietnamese),
        SpokenPhrase('I want to eat.', english),
      ], sound: const SoundPreferences());
      await pumpEventQueue();
      tts.onStart();
      await service.stop();
      expect((await speech).outcome, SpeechOutcome.interrupted);
      expect(tts.said, ['Con muốn ăn.']);
    });
  });

  group('an engine with problems', () {
    test('still speaks when no setting can be applied', () async {
      tts.failing.addAll(['setLanguage', 'setSpeechRate', 'setVolume']);
      expect((await say('I need to rest.')).outcome, SpeechOutcome.finished);
      expect(tts.said, ['I need to rest.']);
    });

    test('that refuses or fails is reported at once', () async {
      tts.speakResult = 0;
      expect((await say('I need help.')).outcome, SpeechOutcome.failed);
      tts.failing.add('speak');
      expect((await say('I need help.')).outcome, SpeechOutcome.failed);
      tts
        ..failing.clear()
        ..speakResult = 1
        ..isAutomatic = false;
      final speech = say('I need help.');
      await pumpEventQueue();
      tts.onError('synthesis');
      expect((await speech).outcome, SpeechOutcome.failed);
    }, timeout: const Timeout(Duration(seconds: 5)));

    testWidgets('that reports nothing never waits forever', (tester) async {
      tts.isAutomatic = false;
      SpeechResult? result;
      unawaited(say('I need help.').then((value) => result = value));
      await tester.pump(const Duration(seconds: 9));
      expect(result, isNull);
      await tester.pump(const Duration(seconds: 2));
      expect(result?.outcome, SpeechOutcome.failed);

      result = null;
      unawaited(say('I need help.').then((value) => result = value));
      await tester.pump();
      tts.onStart();
      await tester.pump(const Duration(seconds: 8));
      expect(result, isNull, reason: 'a slow voice is not cut short');
      await tester.pump(const Duration(seconds: 2));
      expect(result?.outcome, SpeechOutcome.finished);
    });
  });

  group('without a Vietnamese voice', () {
    for (final (what, voices) in <(String, Object?)>[
      (
        'installed',
        [
          {'name': 'Samantha', 'locale': 'en-US'},
        ],
      ),
      (
        'that works offline',
        [
          {...linh, 'network_required': '1'},
        ],
      ),
      (
        'downloaded yet',
        [
          {...linh, 'features': 'networkTimeoutMs\tnotInstalled'},
        ],
      ),
    ]) {
      test('$what, Vietnamese is left out and English is said', () async {
        tts.voices = voices;
        final result = await service.speak(const [
          SpokenPhrase('Con muốn ăn.', vietnamese),
          SpokenPhrase('I want to eat.', english),
        ], sound: const SoundPreferences());
        expect(result.outcome, SpeechOutcome.finished);
        expect(result.withoutVoice, {vietnamese});
        expect(tts.said, ['I want to eat.']);
        // A voice installed meanwhile is found without a restart.
        tts.voices = [linh];
        await say('Con muốn ăn.', language: vietnamese);
        expect(tts.said.last, 'Con muốn ăn.');
      });
    }

    test('Vietnamese is not read by the voice of another language', () async {
      tts
        ..languageResult = 0
        ..failing.add('setVoice');
      final result = await service.speak(const [
        SpokenPhrase('Con muốn ăn.', vietnamese),
        SpokenPhrase('I want to eat.', english),
      ], sound: const SoundPreferences());
      expect(result.outcome, SpeechOutcome.failed);
      expect(tts.said, ['I want to eat.']);
      // English follows at once, not when Vietnamese has had time to begin.
    }, timeout: const Timeout(Duration(seconds: 5)));

    test('one installed while CareBridge runs is used by its name, where the '
        'device does not know its language before a restart', () async {
      tts.languageResult = 0;
      final result = await say('Con muốn ăn.', language: vietnamese);
      expect(result.outcome, SpeechOutcome.finished);
      expect(
        tts.calls,
        containsAllInOrder(['setVoice Linh', 'speak Con muốn ăn.']),
      );
    });

    test('an engine that lists no voices is asked instead', () async {
      tts.failing.add('getVoices');
      expect(
        (await say('Con muốn ăn.', language: vietnamese)).withoutVoice,
        isEmpty,
      );
      tts.failing.add('isLanguageAvailable');
      final other = DeviceSpeechService(
        voice: FlutterTtsVoice(tts: tts),
        recordings: player,
      );
      final result = await other.speak(const [
        SpokenPhrase('Con muốn ăn.', vietnamese),
      ], sound: const SoundPreferences());
      expect(result.withoutVoice, {vietnamese});
    });
  });

  group('a recorded voice', () {
    test('is played instead of the device voice', () async {
      tts.voices = const <Object>[];
      final result = await say(
        'Con muốn ăn.',
        language: vietnamese,
        recording: sampleRecording,
      );
      expect(result.outcome, SpeechOutcome.finished);
      expect(result.withoutVoice, isEmpty);
      expect(player.played, [sampleRecording]);
      expect(tts.said, isEmpty);
    });

    test('that cannot be played is read by the device', () async {
      player.canPlay = false;
      await say('I need help.', recording: sampleRecording);
      expect(tts.said, ['I need help.']);
    });

    test('that is replaced or stopped before it starts is not heard', () async {
      final replaced = say('I want to eat.', recording: sampleRecording);
      final next = say('I need help.');
      expect((await replaced).outcome, SpeechOutcome.interrupted);
      expect((await next).outcome, SpeechOutcome.finished);

      final stopped = say('I want to eat.', recording: sampleRecording);
      await service.stop();
      expect((await stopped).outcome, SpeechOutcome.interrupted);

      expect(player.played, isEmpty);
      expect(tts.said, ['I need help.']);
    });

    test('stops, and is not read out as well', () async {
      player.isAutomatic = false;
      final speech = say('I need help.', recording: sampleRecording);
      await pumpEventQueue();
      await service.stop();
      expect((await speech).outcome, SpeechOutcome.interrupted);
      expect(tts.said, isEmpty);
    });
  });

  group('the music of another app, which gets quieter meanwhile,', () {
    const asLoudAsBefore = 'setSharedInstance false';
    final eat = SpokenPhrase(
      'I want to eat.',
      english,
      recording: sampleRecording,
    );

    test('is as loud as before after the last recording', () async {
      await service.speak([
        const SpokenPhrase('I need help.', english),
        eat,
        eat,
      ], sound: const SoundPreferences());
      await pumpEventQueue();
      expect(tts.calls.last, asLoudAsBefore);
      expect(tts.calls.where((call) => call == asLoudAsBefore), hasLength(1));
    });

    test('is left to the plugin after a phrase the device says last', () async {
      await service.speak([
        eat,
        const SpokenPhrase('I need help.', english),
      ], sound: const SoundPreferences());
      await pumpEventQueue();
      expect(tts.said, ['I need help.']);
      expect(tts.calls, isNot(contains(asLoudAsBefore)));
    });

    test('is as loud as before after a stop', () async {
      player.isAutomatic = false;
      final speech = service.speak([eat], sound: const SoundPreferences());
      await pumpEventQueue();
      expect(tts.calls, isNot(contains(asLoudAsBefore)));
      await service.stop();
      await speech;
      await pumpEventQueue();
      expect(tts.calls.last, asLoudAsBefore);
    });

    test('is as loud as before when nothing can say what replaces a '
        'phrase', () async {
      tts
        ..isAutomatic = false
        ..voices = [
          {'name': 'Sam', 'locale': 'en-US'},
        ];
      final first = say('I need help.');
      await pumpEventQueue();
      tts.onStart();
      final second = say('Con muốn ăn.', language: vietnamese);
      await pumpEventQueue();
      tts.onCancel();
      expect((await first).outcome, SpeechOutcome.interrupted);
      expect((await second).withoutVoice, {vietnamese});
      expect(tts.calls.last, asLoudAsBefore);
    });

    test('is as loud as before after a phrase that failed', () async {
      tts.speakResult = 0;
      await say('I need help.');
      expect(tts.calls.last, asLoudAsBefore);
    });

    test('stays quiet for a phrase that follows at once', () async {
      player.isAutomatic = false;
      final first = service.speak([eat], sound: const SoundPreferences());
      await pumpEventQueue();
      final second = say('I need help.');
      await first;
      await second;
      expect(tts.calls, isNot(contains(asLoudAsBefore)));
    });

    test('and an engine that refuses is no problem', () async {
      tts.failing.add('setSharedInstance');
      final result = await say('I need help.', recording: sampleRecording);
      expect(result.outcome, SpeechOutcome.finished);
      await service.stop();
    });
  });

  test('lists the voices for one language once each', () async {
    tts.voices = [
      {'name': 'Samantha', 'locale': 'en-US'},
      {...linh, 'quality': 'enhanced'},
      linh,
      {'name': 'An', 'locale': 'vi_VN'},
      {'name': 'Online', 'locale': 'vi-VN', 'network_required': '1'},
      'not a voice',
      {'name': '', 'locale': 'vi-VN'},
      {'name': 'x' * 201, 'locale': 'vi-VN'},
    ];
    expect(await service.voicesFor(vietnamese), const [
      DeviceVoice(name: 'Linh', localeTag: 'vi-VN'),
      DeviceVoice(name: 'An', localeTag: 'vi_VN'),
    ]);
  });
}
