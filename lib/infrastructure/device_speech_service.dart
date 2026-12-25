import '../domain/board/board_language.dart';
import '../domain/preferences/preferences.dart';
import '../services/speech_service.dart';
import 'flutter_tts_voice.dart';
import 'recording_player.dart';

/// Says phrases with recorded familiar voices where there are any and the
/// device's own voices otherwise. Nothing leaves the device.
class DeviceSpeechService implements SpeechService {
  DeviceSpeechService({required this.voice, required this.recordings});
  final FlutterTtsVoice voice;
  final RecordingPlayer recordings;
  int _latestRequest = 0;

  @override
  Future<SpeechResult> speak(
    List<SpokenPhrase> phrases, {
    required SoundPreferences sound,
  }) async {
    final request = ++_latestRequest;
    // A newer message or a stop supersedes this one; never say a stale
    // phrase late or queue it behind the newer one.
    bool isSuperseded() => request != _latestRequest;
    await _silence();
    final withoutVoice = <BoardLanguage>{};
    var hasFailed = false;
    // After a phrase that was said to its end, the plugin itself lets other
    // apps be heard again.
    var endsWithPhrase = false;
    for (final phrase in phrases) {
      if (isSuperseded()) break;
      if (phrase.recording case final recording?) {
        endsWithPhrase = false;
        final wasPlayed = await recordings.play(
          recording,
          volume: sound.volume.level,
        );
        // A recording that is missing or damaged is read by the device.
        if (wasPlayed || isSuperseded()) continue;
      }
      if (!await voice.isAvailable(phrase.language)) {
        withoutVoice.add(phrase.language);
        continue;
      }
      if (isSuperseded()) break;
      endsWithPhrase = await voice.say(
        phrase.text,
        language: phrase.language,
        voice: sound.voices[phrase.language],
        pace: sound.pace,
        volume: sound.volume,
      );
      if (!endsWithPhrase) hasFailed = true;
    }
    if (!endsWithPhrase && !isSuperseded()) voice.letOthersBeHeard();
    return SpeechResult(
      isSuperseded()
          ? SpeechOutcome.interrupted
          : hasFailed
          ? SpeechOutcome.failed
          : SpeechOutcome.finished,
      withoutVoice: withoutVoice,
    );
  }

  @override
  Future<void> stop() async {
    final request = ++_latestRequest;
    await _silence();
    if (request == _latestRequest) voice.letOthersBeHeard();
  }

  /// Best effort: a player or engine that fails to stop must not drop the
  /// next message.
  Future<void> _silence() async {
    await Future.wait([
      for (final stop in [voice.stop, recordings.stop])
        stop().catchError((Object _) {}),
    ]);
  }

  @override
  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) =>
      voice.voicesFor(language);
}
