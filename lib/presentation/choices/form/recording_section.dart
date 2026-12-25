import 'package:material_ui/material_ui.dart';

import '../../../domain/preferences/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/speech_service.dart';
import '../../../services/voice_recorder.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import '../../widgets/phrase_preview.dart';
import 'phrase_recorder.dart';
import 'record_button.dart';
import 'voice_level.dart';
import 'words_draft.dart';

/// How things are with the recording of one phrase while none is being made.
enum _Stage {
  /// There is no phrase to record.
  needsPhrase,
  offered,

  /// It is played when the phrase is said.
  used,

  /// The phrase is another one than was recorded.
  mayNotMatch,

  /// There are no words left it could be kept with.
  withoutWords,
}

/// A familiar voice saying the phrase of one language: recording it, hearing
/// it, and going back to the device's voice.
class RecordingSection extends StatelessWidget {
  const RecordingSection({
    required this.words,
    required this.recorder,
    required this.explainsPrivacy,
    required this.speech,
    required this.sound,
    required this.onRecord,
    required this.onRemove,
    super.key,
  });
  final WordsDraft words;

  /// Null when this device cannot record. What was recorded on another one
  /// can still be heard and removed.
  final PhraseRecorder? recorder;

  /// Whether to say where recordings are kept, which is said only once.
  final bool explainsPrivacy;
  final SpeechService speech;
  final SoundPreferences sound;

  /// Begins a recording of the phrase.
  final VoidCallback onRecord;
  final VoidCallback onRemove;

  _Stage get _stage => switch (words.recording) {
    null when words.typedPhrase.isEmpty => _Stage.needsPhrase,
    null => _Stage.offered,
    _ when words.isBlank => _Stage.withoutWords,
    _ when words.typedPhrase != words.recordedPhrase => _Stage.mayNotMatch,
    _ => _Stage.used,
  };

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([recorder]),
    builder: (context, _) {
      final messages = context.messages;
      final suffix = words.keySuffix;
      final recording = words.recording;
      final isRecording = recorder?.language == words.language;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          // As high as the highest of them, so the button below never moves.
          IndexedStack(
            key: Key('recording-stage$suffix'),
            alignment: AlignmentDirectional.bottomStart,
            index: isRecording ? _Stage.values.length : _stage.index,
            children: [
              for (final stage in _Stage.values)
                Text(
                  _explain(stage, messages),
                  style: caregiverBodyStyle(context),
                ),
              if (recorder case final recorder?)
                _Now(recorder: recorder, isRecording: isRecording),
            ],
          ),
          if (recorder case final recorder?)
            RecordButton(
              name: 'recording-button$suffix',
              isRecording: isRecording,
              hasRecording: recording != null,
              onPressed: isRecording
                  ? recorder.stop
                  : words.typedPhrase.isEmpty
                  ? null
                  : onRecord,
            ),
          // Off until there is a recording. Below each other, as the first
          // gets narrower while it plays.
          if (words.hasBegunRecording)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                PhrasePreview(
                  buttonKey: Key('recording-hear$suffix'),
                  label: messages.recordingHear,
                  speech: speech,
                  sound: sound,
                  phrases: [
                    if (recording != null)
                      SpokenPhrase(
                        words.typedPhrase,
                        words.language,
                        recording: recording,
                      ),
                  ],
                ),
                CaregiverSmallButton(
                  key: Key('recording-remove$suffix'),
                  icon: Icons.voice_over_off_rounded,
                  label: messages.recordingRemove,
                  onPressed: recording == null ? null : onRemove,
                ),
              ],
            ),
        ],
      );
    },
  );

  String _explain(_Stage stage, AppLocalizations messages) => switch (stage) {
    _Stage.needsPhrase => _withPrivacy(messages.recordingNeedsPhrase, messages),
    _Stage.offered => _withPrivacy(messages.recordingAbout, messages),
    _Stage.used => messages.recordingInUse,
    _Stage.mayNotMatch => messages.recordingMayNotMatch,
    _Stage.withoutWords => messages.recordingWithoutWords,
  };

  String _withPrivacy(String text, AppLocalizations messages) =>
      explainsPrivacy ? '$text ${messages.recordingPrivate}' : text;
}

/// What the microphone is doing. A screen reader is not told of it by
/// itself, as it would speak into the recording.
class _Now extends StatelessWidget {
  const _Now({required this.recorder, required this.isRecording});
  final PhraseRecorder recorder;
  final bool isRecording;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        IndexedStack(
          index: recorder.step.index,
          children: [
            for (final step in RecordingStep.values)
              Text(switch (step) {
                RecordingStep.opening => messages.recordingOpening,
                RecordingStep.listening => messages.recordingNow,
                RecordingStep.keeping => messages.recordingKeeping,
              }, style: body.copyWith(fontWeight: FontWeight.w800)),
          ],
        ),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            // A new one for each recording, which begins in silence.
            if (isRecording)
              VoiceLevel(level: recorder.level)
            else
              SizedBox.fromSize(size: VoiceLevel.size),
            // As wide as at the start, so it never moves to another line.
            IndexedStack(
              index: 1,
              children: [
                for (final seconds in [
                  VoiceRecorder.maxDuration.inSeconds,
                  recorder.secondsLeft,
                ])
                  Text(messages.recordingTimeLeft(seconds), style: body),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
