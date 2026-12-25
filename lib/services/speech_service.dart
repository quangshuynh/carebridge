import 'package:flutter/foundation.dart';

import '../domain/board/board_language.dart';
import '../domain/board/media_ref.dart';
import '../domain/preferences/preferences.dart';

/// One phrase in one language, with a familiar voice saying it when there is
/// a recording.
@immutable
class SpokenPhrase {
  const SpokenPhrase(this.text, this.language, {this.recording});
  final String text;
  final BoardLanguage language;
  final MediaRef? recording;

  @override
  bool operator ==(Object other) =>
      other is SpokenPhrase &&
      other.text == text &&
      other.language == language &&
      other.recording == recording;

  @override
  int get hashCode => Object.hash(text, language, recording);

  @override
  String toString() => 'SpokenPhrase(${language.code}: $text)';
}

enum SpeechOutcome {
  /// Everything was said, apart from [SpeechResult.withoutVoice].
  finished,

  /// Something newer, or a stop, ended it early.
  interrupted,

  /// The device could not say it.
  failed,
}

@immutable
class SpeechResult {
  const SpeechResult(this.outcome, {this.withoutVoice = const {}});
  final SpeechOutcome outcome;

  /// Languages that were left out because the device has no voice for them.
  final Set<BoardLanguage> withoutVoice;
}

abstract interface class SpeechService {
  /// Says [phrases] in order, replacing anything being said or waiting to
  /// be. Completes once it was said, was interrupted, or failed.
  Future<SpeechResult> speak(
    List<SpokenPhrase> phrases, {
    required SoundPreferences sound,
  });

  /// Stops at once and discards anything waiting.
  Future<void> stop();

  /// The voices installed on this device for [language], leaving out those
  /// that would need a network.
  Future<List<DeviceVoice>> voicesFor(BoardLanguage language);
}
