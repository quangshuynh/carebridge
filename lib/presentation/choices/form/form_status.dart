import '../../../l10n/app_localizations.dart';
import '../../../services/voice_recorder.dart';
import 'phrase_recorder.dart';
import 'photo_result.dart';

/// What the latest thing the caregiver did on the form led to.
class FormStatus {
  const FormStatus.done(this.message)
    : name = 'choice-form-status',
      isProblem = false;
  const FormStatus.problem(this.message)
    : name = 'choice-form-status',
      isProblem = true;

  /// Why the choice was not saved.
  const FormStatus.notSaved(this.message)
    : name = 'choice-save-error',
      isProblem = true;

  /// [saveButton] is what the button is called that keeps the recording.
  factory FormStatus.afterRecording(
    RecordingEnd end,
    AppLocalizations messages, {
    required String saveButton,
  }) => switch (end) {
    RecordingEnd.kept => FormStatus.done(messages.recordingReady(saveButton)),
    RecordingEnd.keptAtLimit => FormStatus.done(
      messages.recordingReadyAtLimit(
        VoiceRecorder.maxDuration.inSeconds,
        saveButton,
      ),
    ),
    RecordingEnd.interrupted => FormStatus.problem(
      messages.recordingInterrupted,
    ),
    RecordingEnd.notAllowed => FormStatus.problem(messages.recordingNotAllowed),
    RecordingEnd.failed => FormStatus.problem(messages.recordingFailed),
    RecordingEnd.empty => FormStatus.problem(messages.recordingEmpty),
    RecordingEnd.notStored => FormStatus.problem(messages.recordingNotStored),
  };

  /// Null when the caregiver changed their mind.
  static FormStatus? afterPhoto(
    PhotoEnd end,
    AppLocalizations messages, {
    required String saveButton,
  }) => switch (end) {
    PhotoEnd.cancelled => null,
    PhotoEnd.kept => FormStatus.done(messages.photoReady(saveButton)),
    PhotoEnd.notAllowed => FormStatus.problem(messages.photoNotAllowed),
    PhotoEnd.failed => FormStatus.problem(messages.photoFailed),
    PhotoEnd.notStored => FormStatus.problem(messages.photoNotStored),
  };

  /// Its key.
  final String name;
  final String message;
  final bool isProblem;
}
