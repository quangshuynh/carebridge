import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../domain/board/board_language.dart';
import '../../../domain/board/media_ref.dart';
import '../../../domain/preferences/preferences.dart';
import '../../../services/media_store.dart';
import '../../../services/speech_service.dart';
import '../../../services/voice_recorder.dart';

/// What the microphone is doing.
enum RecordingStep {
  /// It is being opened, which may ask for permission first.
  opening,
  listening,

  /// It is closed, and what was said is being put into the media store.
  keeping,
}

/// How a recording ended.
enum RecordingEnd {
  kept,

  /// Kept, after the longest time a recording can take.
  keptAtLimit,

  /// Something else came first, so nothing is kept.
  interrupted,
  notAllowed,
  failed,

  /// Nothing was recorded.
  empty,

  /// The device could not keep it.
  notStored,
}

/// How it ended, and the recording if there is one.
typedef RecordingResult = ({RecordingEnd end, MediaRef? file});

/// The microphone while a form is open. One phrase is recorded at a time,
/// and CareBridge says nothing meanwhile.
class PhraseRecorder extends ChangeNotifier {
  PhraseRecorder({
    required this.microphone,
    required this.media,
    required this.speech,
  });
  final VoiceRecorder microphone;
  final MediaStore media;
  final SpeechService speech;

  BoardLanguage? _language;
  RecordingStep _step = RecordingStep.opening;
  int _secondsLeft = VoiceRecorder.maxDuration.inSeconds;
  Completer<RecordingEnd> _end = Completer();
  Future<void>? _running;
  bool _isDisposed = false;

  /// The language being recorded. Null while the microphone is not in use.
  BoardLanguage? get language => _language;
  RecordingStep get step => _step;
  int get secondsLeft => _secondsLeft;
  Stream<double> get level => microphone.level;

  /// Records a phrase in [language] until [stop], [cancel], or the longest
  /// time. A phrase already being recorded is interrupted.
  Future<RecordingResult> record(BoardLanguage language) {
    final earlier = cancel();
    final end = _end = Completer();
    _language = language;
    _secondsLeft = VoiceRecorder.maxDuration.inSeconds;
    _show(RecordingStep.opening);
    final recording = _record(end, after: earlier).whenComplete(() {
      if (_end != end) return;
      _language = null;
      _notify();
    });
    _running = recording;
    return recording;
  }

  /// Ends the recording and keeps it, or drops one that has not begun.
  void stop() => _finish(
    _step == RecordingStep.opening
        ? RecordingEnd.interrupted
        : RecordingEnd.kept,
  );

  /// Ends the recording without keeping it. Completes once the microphone is
  /// closed.
  Future<void> cancel() async {
    _finish(RecordingEnd.interrupted);
    await _running;
  }

  Future<RecordingResult> _record(
    Completer<RecordingEnd> end, {
    required Future<void> after,
  }) async {
    await after;
    await _silence();
    if (end.isCompleted) return _none(RecordingEnd.interrupted);
    switch (await microphone.start()) {
      case RecordingStart.notAllowed:
        return _none(RecordingEnd.notAllowed);
      case RecordingStart.failed:
        return _none(RecordingEnd.failed);
      case RecordingStart.started:
    }
    final countdown = Timer.periodic(const Duration(seconds: 1), (_) {
      _secondsLeft--;
      if (_secondsLeft == 0) _finish(RecordingEnd.keptAtLimit);
      _notify();
    });
    if (!end.isCompleted) _show(RecordingStep.listening);
    final ended = await end.future;
    countdown.cancel();
    if (ended == RecordingEnd.interrupted) {
      await microphone.cancel();
      return _none(ended);
    }
    _show(RecordingStep.keeping);
    final bytes = await microphone.stop();
    if (bytes == null) return _none(RecordingEnd.empty);
    try {
      return (end: ended, file: await media.add(MediaKind.recording, bytes));
    } catch (_) {
      return _none(RecordingEnd.notStored);
    }
  }

  static RecordingResult _none(RecordingEnd end) => (end: end, file: null);

  void _finish(RecordingEnd end) {
    if (!_end.isCompleted) _end.complete(end);
  }

  /// Whatever is being said would be recorded too.
  Future<void> _silence() async {
    try {
      await speech.stop();
    } catch (_) {
      // The caregiver hears it in the recording and can record again.
    }
  }

  void _show(RecordingStep step) {
    _step = step;
    _notify();
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _finish(RecordingEnd.interrupted);
    super.dispose();
  }
}

/// Speech that first ends a recording, so nothing is said into it.
class SpeechAfterRecording implements SpeechService {
  SpeechAfterRecording(this._speech, this._recorder);
  final SpeechService _speech;
  final PhraseRecorder _recorder;
  int _request = 0;

  @override
  Future<SpeechResult> speak(
    List<SpokenPhrase> phrases, {
    required SoundPreferences sound,
  }) async {
    final request = ++_request;
    await _recorder.cancel();
    // It may have been stopped while the microphone was closing.
    return request == _request
        ? _speech.speak(phrases, sound: sound)
        : const SpeechResult(SpeechOutcome.interrupted);
  }

  @override
  Future<void> stop() {
    _request++;
    return _speech.stop();
  }

  @override
  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) =>
      _speech.voicesFor(language);
}
