import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:carebridge/infrastructure/microphone_voice_recorder.dart';
import 'package:carebridge/services/voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart';

import '../support/temporary_folder.dart';

/// The microphone as the plugin offers it. Every step can be made to fail.
class _Microphone {
  bool isAllowed = true;
  final failing = <String>{};

  /// Open while the system asks whether the microphone may be used.
  Completer<void>? question;

  /// What a finished file holds. Null when no file is written at all.
  List<int>? recording = _recordingOf('Mẹ thương con');

  final recorders = <_FakeRecorder>[];
  Iterable<_FakeRecorder> get open => recorders.where((r) => r.isOpen);

  AudioRecorder createRecorder() {
    _step('create');
    recorders.add(_FakeRecorder(this));
    return recorders.last;
  }

  void _step(String name) {
    if (failing.contains(name)) throw StateError(name);
  }
}

class _FakeRecorder implements AudioRecorder {
  _FakeRecorder(this._microphone);
  final _Microphone _microphone;

  final loudness = StreamController<Amplitude>.broadcast();
  late RecordConfig config;
  File? file;
  bool isOpen = false;
  bool isDisposed = false;
  final closed = Completer<void>();

  void _close() {
    if (isOpen) closed.complete();
    isOpen = false;
  }

  @override
  Future<bool> hasPermission({bool request = true}) async {
    _microphone._step('hasPermission');
    await _microphone.question?.future;
    return request && _microphone.isAllowed;
  }

  @override
  Future<void> start(RecordConfig config, {required String path}) async {
    this.config = config;
    isOpen = true;
    // Added to what is there, so an older recording would be noticed.
    file = await File(path).writeAsBytes([], mode: FileMode.append);
    _microphone._step('start');
  }

  @override
  Stream<Amplitude> onAmplitudeChanged(Duration interval) {
    _microphone._step('onAmplitudeChanged');
    return loudness.stream;
  }

  @override
  Future<String?> stop() async {
    _microphone._step('stop');
    if (!isOpen) return null;
    final recording = _microphone.recording;
    recording == null
        ? await file!.delete()
        : await file!.writeAsBytes(recording, mode: FileMode.append);
    _close();
    return file!.path;
  }

  @override
  Future<void> dispose() async {
    _close();
    isDisposed = true;
    await loudness.close();
    _microphone._step('dispose');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Microphone microphone;
  late Directory folder;
  late MicrophoneVoiceRecorder recorder;

  MicrophoneVoiceRecorder create({
    Duration limit = VoiceRecorder.maxDuration,
  }) => MicrophoneVoiceRecorder(
    createRecorder: microphone.createRecorder,
    folder: () async => folder,
    limit: limit,
  );

  setUp(() async {
    microphone = _Microphone();
    folder = await temporaryFolder();
    recorder = create();
  });

  /// The microphone is closed, and no part of a voice is left on the device.
  Future<void> expectNothingLeft() async {
    expect(microphone.open, isEmpty);
    expect(microphone.recorders.every((r) => r.isDisposed), isTrue);
    expect(await folder.list().toList(), isEmpty);
  }

  test('the microphone is not touched before the first recording', () async {
    final listening = recorder.level.listen((_) {});
    addTearDown(listening.cancel);
    expect(await recorder.stop(), isNull);
    await recorder.cancel();
    expect(microphone.recorders, isEmpty);
  });

  test('records clear speech in a small file, and hands it over', () async {
    expect(await recorder.start(), RecordingStart.started);
    final used = microphone.recorders.single;
    expect(used.isOpen, isTrue);
    expect(used.file!.parent.path, folder.path);
    expect(used.file!.path, endsWith('.m4a'));
    expect(used.config.encoder, AudioEncoder.aacLc);
    expect(used.config.numChannels, 1);
    expect(used.config.sampleRate, 44100);
    expect(used.config.bitRate, 64000);
    expect(used.config.androidConfig.manageBluetooth, isFalse);

    expect(await recorder.stop(), _recordingOf('Mẹ thương con'));
    await expectNothingLeft();
    expect(await recorder.stop(), isNull);
  });

  test('says when the microphone may not be used, until it may', () async {
    microphone.isAllowed = false;
    expect(await recorder.start(), RecordingStart.notAllowed);
    expect(microphone.recorders.single.file, isNull);
    expect(await recorder.stop(), isNull);
    await expectNothingLeft();

    microphone.isAllowed = true;
    expect(await recorder.start(), RecordingStart.started);
    expect(await recorder.stop(), isNotNull);
  });

  for (final step in [
    'create',
    'hasPermission',
    'start',
    'onAmplitudeChanged',
  ]) {
    test('a failure to $step leaves nothing behind', () async {
      microphone.failing.add(step);
      expect(await recorder.start(), RecordingStart.failed);
      expect(await recorder.stop(), isNull);
      await expectNothingLeft();

      microphone.failing.clear();
      expect(await recorder.start(), RecordingStart.started);
      expect(await recorder.stop(), isNotNull);
    });
  }

  test('without room for a file, recording fails', () async {
    await folder.delete();
    expect(await recorder.start(), RecordingStart.failed);
    expect(microphone.open, isEmpty);
  });

  test('the microphone is closed even when stopping fails', () async {
    await recorder.start();
    microphone.failing.add('stop');
    expect(await recorder.stop(), isNull);
    await expectNothingLeft();
  });

  test('a recording is kept even when closing reports a failure', () async {
    await recorder.start();
    microphone.failing.add('dispose');
    expect(await recorder.stop(), _recordingOf('Mẹ thương con'));
    await expectNothingLeft();
  });

  for (final (name, recording) in [
    ('no file', null),
    ('an empty file', <int>[]),
    ('a file without its end', utf8.encode('ftyp mdat Mẹ thương')),
  ]) {
    test('$name is no recording', () async {
      microphone.recording = recording;
      await recorder.start();
      expect(await recorder.stop(), isNull);
      await expectNothingLeft();
    });
  }

  test('a cancelled recording is forgotten', () async {
    await recorder.start();
    await recorder.cancel();
    await expectNothingLeft();
    expect(await recorder.stop(), isNull);
  });

  test('starting again forgets the first recording', () async {
    await recorder.start();
    microphone.recording = _recordingOf('first');
    expect(await recorder.start(), RecordingStart.started);
    expect(microphone.open, [microphone.recorders.last]);

    microphone.recording = _recordingOf('second');
    expect(await recorder.stop(), _recordingOf('second'));
    await expectNothingLeft();
  });

  test('a recording cut off by closing CareBridge is replaced', () async {
    await recorder.start();
    await microphone.recorders.single.file!.writeAsString('cut off');
    final reopened = create();
    await reopened.start();
    expect(await reopened.stop(), _recordingOf('Mẹ thương con'));
  });

  group('limit', () {
    test('is the longest a recording may be', () {
      expect(MicrophoneVoiceRecorder().limit, VoiceRecorder.maxDuration);
    });

    test('closes the microphone and keeps the recording', () async {
      recorder = create(limit: const Duration(milliseconds: 20));
      await recorder.start();
      await microphone.recorders.single.closed.future;
      expect(await recorder.stop(), _recordingOf('Mẹ thương con'));
      await expectNothingLeft();
    });

    test('is counted anew for each recording', () async {
      const limit = Duration(milliseconds: 200);
      recorder = create(limit: limit);
      await recorder.start();
      await Future<void>.delayed(limit ~/ 2);
      await recorder.stop();
      await recorder.start();
      final time = Stopwatch()..start();
      await microphone.recorders.last.closed.future;
      expect(time.elapsed, greaterThan(limit * 0.9));
      await recorder.cancel();
    });
  });

  group('pressed in quick succession,', () {
    test('start and stop leave the microphone closed', () async {
      final started = recorder.start();
      final recording = recorder.stop();
      expect(await started, RecordingStart.started);
      expect(await recording, _recordingOf('Mẹ thương con'));
      await expectNothingLeft();
    });

    test('cancel waits for the answer about the microphone', () async {
      final question = microphone.question = Completer<void>();
      final started = recorder.start();
      final cancelled = recorder.cancel();
      question.complete();
      expect(await started, RecordingStart.started);
      await cancelled;
      await expectNothingLeft();
    });

    test('start twice records once', () async {
      await Future.wait([recorder.start(), recorder.start()]);
      expect(microphone.open, [microphone.recorders.last]);
      expect(await recorder.stop(), isNotNull);
      await expectNothingLeft();
    });
  });

  test('shows how loud the voice is, and silence at the end', () async {
    final levels = <double>[];
    final listening = recorder.level.listen(levels.add);
    addTearDown(listening.cancel);

    for (var take = 1; take <= 2; take++) {
      levels.clear();
      await recorder.start();
      for (final decibels in [-160.0, -45.0, -22.5, 0.0, 3.0]) {
        microphone.recorders.last.loudness.add(
          Amplitude(current: decibels, max: 0),
        );
      }
      await pumpEventQueue();
      expect(levels, [0, 0, 0.5, 1, 1]);

      await recorder.stop();
      await pumpEventQueue();
      expect(levels.last, 0);
      expect(levels, hasLength(6));
    }
  });
}

/// The parts of an MP4 file, with its index at the end.
List<int> _recordingOf(String voice) => utf8.encode('ftyp mdat $voice moov');
