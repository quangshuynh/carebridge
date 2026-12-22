import 'dart:async';
import 'dart:typed_data';

import 'package:carebridge/services/voice_recorder.dart';

import 'sample_boards.dart';

/// A microphone that follows the same rules as the device's: one thing after
/// another, and closed by itself after the longest time.
class FakeVoiceRecorder implements VoiceRecorder {
  RecordingStart answer = RecordingStart.started;

  /// What is recorded. Null when nothing usable was.
  Uint8List? recording = sampleRecordingBytes;

  /// While set, opening or closing the microphone waits for it.
  Completer<void>? pendingStart;
  Completer<void>? pendingClose;

  /// Whether the microphone is listening.
  bool isOpen = false;
  int startCount = 0;

  Timer? _limit;
  final _level = StreamController<double>.broadcast();

  // Late, so that it runs on the clock of the test and not of its setup.
  late Future<void> _last = Future.value();

  /// Someone speaks this loud.
  void hear(double level) => _level.add(level);

  @override
  Stream<double> get level => _level.stream;

  @override
  Future<RecordingStart> start() => _inOrder(() async {
    startCount++;
    await pendingStart?.future;
    if (answer != RecordingStart.started) return answer;
    isOpen = true;
    _limit = Timer(VoiceRecorder.maxDuration, () => _inOrder(_close));
    return answer;
  });

  @override
  Future<Uint8List?> stop() => _inOrder(() async {
    await _close();
    return recording;
  });

  @override
  Future<void> cancel() => _inOrder(_close);

  Future<void> _close() async {
    _limit?.cancel();
    if (!isOpen) return;
    await pendingClose?.future;
    isOpen = false;
    _level.add(0);
  }

  Future<T> _inOrder<T>(Future<T> Function() step) {
    final result = _last.then((_) => step());
    _last = result;
    return result;
  }
}
