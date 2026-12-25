import 'dart:async';

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/services/speech_service.dart';

class FakeSpeechService implements SpeechService {
  /// Every request as it was made.
  final List<List<SpokenPhrase>> requests = [];
  final List<SoundPreferences> sounds = [];

  /// While set, speech goes on until it is completed.
  Completer<void>? pendingSpeech;
  Object? error;
  int stopCount = 0;
  SpeechResult result = const SpeechResult(SpeechOutcome.finished);
  Map<BoardLanguage, List<DeviceVoice>> voices = {
    BoardLanguage.english: const [
      DeviceVoice(name: 'Samantha', localeTag: 'en-US'),
    ],
    BoardLanguage.vietnamese: const [
      DeviceVoice(name: 'Linh', localeTag: 'vi-VN'),
    ],
  };

  List<String> get spokenPhrases => [
    for (final request in requests)
      for (final phrase in request) phrase.text,
  ];

  @override
  Future<SpeechResult> speak(
    List<SpokenPhrase> phrases, {
    required SoundPreferences sound,
  }) async {
    requests.add(phrases);
    sounds.add(sound);
    if (error != null) throw error!;
    await pendingSpeech?.future;
    return result;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    if (error != null) throw error!;
  }

  @override
  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) async {
    if (error != null) throw error!;
    return voices[language] ?? const [];
  }
}
