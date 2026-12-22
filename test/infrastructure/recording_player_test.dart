import 'dart:async';
import 'dart:io';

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
  late AudioplayersRecordingPlayer player;

  /// Called whenever the player looks for a file.
  void Function()? onLookUp;

  setUp(() async {
    native = NativeAudioPlayer(
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger,
    );
    folder = await temporaryFolder();
    onLookUp = null;
    final media = FileMediaStore(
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
      Future<void>.delayed(NativeAudioPlayer.recordingTime * 3);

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
}
