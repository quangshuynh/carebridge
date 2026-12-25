import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/infrastructure/file_media_store.dart';
import 'package:carebridge/infrastructure/recording_player.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/native_audio_player.dart';
import '../support/sample_boards.dart';
import '../support/temporary_folder.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late NativeAudioPlayer native;
  late Directory folder;
  late FileMediaStore media;
  late AudioplayersRecordingPlayer player;

  /// Called whenever the player looks for a file.
  void Function()? onLookUp;

  setUp(() async {
    native = NativeAudioPlayer(
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger,
    );
    folder = await temporaryFolder();
    onLookUp = null;
    media = FileMediaStore(
      folder: () async {
        onLookUp?.call();
        return folder;
      },
    );
    await media.add(MediaKind.recording, sampleRecordingBytes);
    player = AudioplayersRecordingPlayer(media);
  });

  Future<bool> play([MediaRef? recording]) =>
      player.play(recording ?? sampleRecording, volume: 1);

  /// Long enough for anything still playing to be heard to its end.
  Future<void> waitAndListen() =>
      Future<void>.delayed(native.recordingTime * 3);

  /// However long it takes on a busy computer.
  Future<void> until(bool Function() isSo) async {
    while (!isSo()) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
  }

  test('a recording is heard to its end', () async {
    expect(await play(), isTrue);
    expect(native.heard, [sampleRecording.name]);
  });

  test('a missing recording is not played, and no player is made', () async {
    final missing = MediaRef.of(MediaKind.recording, [1, 2, 3]);
    expect(await play(missing), isFalse);
    expect(native.calls, isEmpty);
  });

  test('stopped while its file is looked up, it is never heard', () async {
    onLookUp = () => unawaited(player.stop());
    expect(await play(), isTrue, reason: 'it was stopped, not missing');
    await waitAndListen();
    expect(native.heard, isEmpty);
  });

  for (final isFirst in [true, false]) {
    test('stopped during any call to the device, it is never heard, '
        '${isFirst ? 'the first time' : 'after others were played'}', () async {
      if (!isFirst) await play();
      native.calls.clear();
      await play();
      final calls = native.calls.toSet();
      expect(calls, containsAll(['setSourceUrl', 'resume']));
      for (final call in calls) {
        if (isFirst) {
          player = AudioplayersRecordingPlayer(
            FileMediaStore(folder: () async => folder),
          );
        }
        native.heard.clear();
        var isPressed = false;
        native.onCall = (method) {
          if (method != call || isPressed) return;
          isPressed = true;
          unawaited(player.stop());
        };
        expect(await play(), isTrue, reason: call);
        await waitAndListen();
        expect(isPressed, isTrue, reason: call);
        expect(native.heard, isEmpty, reason: call);
      }
    });
  }

  test('after a stop the next recording is heard', () async {
    onLookUp = () => unawaited(player.stop());
    await play();
    onLookUp = null;
    expect(await play(), isTrue);
    expect(native.heard, [sampleRecording.name]);
  });

  test('a stop is over only when nothing is heard any more', () async {
    final playback = play();
    await until(() => native.isHeard);
    await player.stop();
    expect(native.isHeard, isFalse);
    await playback;
  });

  test('nothing more is asked of a player whose recording is over', () async {
    const limit = Duration(milliseconds: 200);
    player = AudioplayersRecordingPlayer(media, silenceLimit: limit);
    await play();
    native.calls.clear();
    await Future<void>.delayed(limit * 2);
    expect(native.calls, isNot(contains('getCurrentPosition')));
  });

  test('recordings right after each other are all heard, though a player that '
      'reports its end still has to put the last one away', () async {
    final others = [
      for (var i = 0; i < 3; i++)
        await media.add(MediaKind.recording, Uint8List.fromList([1, 2, i])),
    ];
    for (final milliseconds in [1, 10, 20, 40, 80]) {
      native
        ..puttingAwayTime = Duration(milliseconds: milliseconds)
        ..heard.clear();
      for (final recording in others) {
        expect(
          await play(recording).timeout(const Duration(seconds: 1)),
          isTrue,
          reason: '$milliseconds ms',
        );
      }
      expect(native.heard, [for (final other in others) other.name]);
    }
  });

  test('no player is kept for a recording that is over', () async {
    for (var i = 0; i < 3; i++) {
      await play();
    }
    unawaited(play());
    await until(() => native.isHeard);
    await player.stop();
    expect(native.players, greaterThan(0), reason: 'the others end in time');
    await until(() => native.players == 0);
  });

  group('when nothing is heard,', () {
    const limit = Duration(milliseconds: 200);
    setUp(() {
      native.recordingTime = limit * 2;
      player = AudioplayersRecordingPlayer(media, silenceLimit: limit);
    });

    test('a recording that never starts, as during a phone call, is given up '
        'for good', () async {
      native.silentAfter = Duration.zero;
      expect(await play(), isFalse);
      native.silentAfter = null;
      await waitAndListen();
      expect(native.heard, isEmpty);
      expect(native.players, 0);
    });

    test('a recording that goes silent on the way is over', () async {
      native.silentAfter = limit ~/ 2;
      expect(await play(), isTrue);
    });

    test('a recording that is not even ready to start is given up', () async {
      native.answers = false;
      expect(await play(), isFalse);
    });

    test('a longer recording is still heard to its end', () async {
      expect(await play(), isTrue);
      expect(native.heard, [sampleRecording.name]);
    });

    test('nor is a recording cut off because the device is busy', () async {
      const limit = Duration(milliseconds: 700);
      native
        ..recordingTime = limit * 2
        ..positionTime = const Duration(milliseconds: 400);
      player = AudioplayersRecordingPlayer(media, silenceLimit: limit);
      expect(await play(), isTrue);
      expect(native.heard, [sampleRecording.name]);
    });
  });

  test('a player that gives no answer does not hold up a stop', () async {
    native.answers = false;
    final playing = play();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    await player.stop().timeout(const Duration(seconds: 1));
    expect(await playing, isTrue, reason: 'it was stopped, not missing');
  });
}
