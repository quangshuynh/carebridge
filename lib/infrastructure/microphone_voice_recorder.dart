import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../services/voice_recorder.dart';

/// Records with the device's own microphone into a temporary file, which is
/// deleted once the recording is handed over or forgotten.
class MicrophoneVoiceRecorder implements VoiceRecorder {
  MicrophoneVoiceRecorder({
    AudioRecorder Function()? createRecorder,
    Future<Directory> Function()? folder,
    this.limit = VoiceRecorder.maxDuration,
  }) : _createRecorder = createRecorder ?? AudioRecorder.new,
       _folder = folder ?? getTemporaryDirectory;

  final AudioRecorder Function() _createRecorder;
  final Future<Directory> Function() _folder;

  /// When the microphone is closed even if nobody asks for it.
  final Duration limit;

  /// Clear speech in at most about 120 KB.
  static const _config = RecordConfig(
    encoder: AudioEncoder.aacLc,
    bitRate: 64000,
    sampleRate: 44100,
    numChannels: 1,
    // The device itself listens, even with a Bluetooth headset connected:
    // that would take seconds to begin, sound like a telephone, and need one
    // more permission.
    androidConfig: AndroidRecordConfig(manageBluetooth: false),
    iosConfig: IosRecordConfig(
      categoryOptions: [IosAudioCategoryOption.defaultToSpeaker],
    ),
  );

  /// What the microphone measures when nobody nearby is speaking.
  static const _quietDecibels = -45;

  /// Exists only while recording, so nothing else CareBridge does can touch
  /// the microphone.
  AudioRecorder? _recorder;

  /// The recording until it is handed over or forgotten.
  File? _file;

  Timer? _limitTimer;
  final _level = StreamController<double>.broadcast();
  Future<void> _last = Future.value();

  @override
  Stream<double> get level => _level.stream;

  @override
  Future<RecordingStart> start() => _inOrder(() async {
    await _forget();
    try {
      final recorder = _recorder = _createRecorder();
      if (!await recorder.hasPermission()) {
        await _forget();
        return RecordingStart.notAllowed;
      }
      final folder = await _folder();
      final file = _file = File('${folder.path}/carebridge-recording.m4a');
      // Left there if CareBridge was closed in the middle of a recording.
      if (await file.exists()) await file.delete();
      await recorder.start(_config, path: file.path);
      // Ends by itself when the recorder is disposed.
      recorder
          .onAmplitudeChanged(const Duration(milliseconds: 100))
          .listen((loudness) => _level.add(_levelOf(loudness.current)));
      _limitTimer = Timer(limit, () => _inOrder(_closeMicrophone));
      return RecordingStart.started;
    } catch (_) {
      await _forget();
      return RecordingStart.failed;
    }
  });

  @override
  Future<Uint8List?> stop() => _inOrder(() async {
    await _closeMicrophone();
    try {
      final recording = await _file?.readAsBytes();
      return recording != null && _isFinished(recording) ? recording : null;
    } on FileSystemException {
      return null;
    } finally {
      await _deleteFile();
    }
  });

  @override
  Future<void> cancel() => _inOrder(_forget);

  /// Runs [step] after all earlier ones, so buttons pressed in quick
  /// succession can neither mix up two recordings nor leave the microphone
  /// open.
  Future<T> _inOrder<T>(Future<T> Function() step) {
    final result = _last.then((_) => step());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> _forget() async {
    await _closeMicrophone();
    await _deleteFile();
  }

  Future<void> _closeMicrophone() async {
    _limitTimer?.cancel();
    final recorder = _recorder;
    _recorder = null;
    if (recorder == null) return;
    try {
      await recorder.stop();
    } catch (_) {}
    try {
      // Lets go of the microphone even when stopping did not.
      await recorder.dispose();
    } catch (_) {}
    _level.add(0);
  }

  Future<void> _deleteFile() async {
    final file = _file;
    _file = null;
    try {
      await file?.delete();
    } on FileSystemException {
      // Nothing was written.
    }
  }

  /// An MP4 file cannot be played without its index, which is written last.
  static bool _isFinished(Uint8List recording) =>
      latin1.decode(recording).contains('moov');

  static double _levelOf(double decibels) =>
      (1 - decibels / _quietDecibels).clamp(0, 1).toDouble();
}
