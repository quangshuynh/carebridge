import 'dart:typed_data';

enum RecordingStart {
  started,

  /// The microphone may not be used, which only the caregiver can change in
  /// the device's settings.
  notAllowed,
  failed,
}

/// Records a familiar voice saying a phrase, on this device only.
abstract interface class VoiceRecorder {
  /// Long enough for the longest phrase said slowly.
  static const maxDuration = Duration(seconds: 15);

  /// Asks for the microphone the first time, then starts recording.
  Future<RecordingStart> start();

  /// How loud the voice is while recording, from 0 for silence to 1.
  Stream<double> get level;

  /// Ends the recording and returns it, or null when nothing was recorded.
  Future<Uint8List?> stop();

  /// Ends and forgets the recording.
  Future<void> cancel();
}
