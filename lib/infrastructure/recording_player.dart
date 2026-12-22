import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

import '../domain/board/media_ref.dart';
import '../services/voice_recorder.dart';
import 'file_media_store.dart';

/// Plays a recorded familiar voice from the device's own files.
abstract interface class RecordingPlayer {
  /// Completes when the recording ends or [stop] is called. False when it is
  /// missing or cannot be played.
  Future<bool> play(MediaRef recording, {required double volume});

  Future<void> stop();
}

class AudioplayersRecordingPlayer implements RecordingPlayer {
  AudioplayersRecordingPlayer(this._media);
  final FileMediaStore _media;

  /// Made on first use, so a device without recordings never opens a player.
  AudioPlayer? _player;
  Completer<bool>? _playing;

  @override
  Future<bool> play(MediaRef recording, {required double volume}) async {
    final file = await _media.fileOf(recording);
    if (!await file.exists()) return false;
    final player = _player ??= AudioPlayer();
    final playing = _playing = Completer<bool>();
    void end(bool wasPlayed) {
      if (!playing.isCompleted) playing.complete(wasPlayed);
    }

    final events = player.eventStream.listen((event) {
      if (event.eventType == AudioEventType.complete) end(true);
    }, onError: (_) => end(false));
    // Only an end that was never reported reaches this.
    final limit = Timer(
      VoiceRecorder.maxDuration + const Duration(seconds: 5),
      () => end(true),
    );
    try {
      // As for device voices: heard on silent, and over quieter music.
      await player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.duckOthers).build(),
      );
      await player.play(
        DeviceFileSource(file.path, mimeType: 'audio/mp4'),
        volume: volume,
      );
      return await playing.future;
    } catch (_) {
      return false;
    } finally {
      limit.cancel();
      await events.cancel();
    }
  }

  @override
  Future<void> stop() async {
    final playing = _playing;
    if (playing != null && !playing.isCompleted) playing.complete(true);
    await _player?.stop();
  }
}
