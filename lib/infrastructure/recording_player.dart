import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';

import '../domain/board/media_ref.dart';
import 'file_media_store.dart';

/// Plays a recorded familiar voice from the device's own files.
abstract interface class RecordingPlayer {
  /// Completes when the recording ends or [stop] is called. False when it is
  /// missing or cannot be heard.
  Future<bool> play(MediaRef recording, {required double volume});

  Future<void> stop();
}

class AudioplayersRecordingPlayer implements RecordingPlayer {
  AudioplayersRecordingPlayer(
    this._media, {
    this.silenceLimit = const Duration(seconds: 3),
  });
  final FileMediaStore _media;

  /// For how long nothing may be heard before a recording counts as over.
  /// Nothing reports a recording that does not start or go on, as during a
  /// phone call.
  final Duration silenceLimit;

  /// How long a player that reported the end is left to put the recording
  /// away.
  static const puttingAwayTime = Duration(seconds: 1);

  _Playback? _latest;

  @override
  Future<bool> play(MediaRef recording, {required double volume}) async {
    // From here on a stop counts, even while there is nothing to hear yet.
    final playback = _latest = _Playback();
    final file = await _media.fileOf(recording);
    if (!await file.exists()) return false;
    return playback.play(file, volume: volume, silenceLimit: silenceLimit);
  }

  @override
  Future<void> stop() async => _latest?.stop();
}

/// One recording, with a player of its own.
///
/// On iPhones and iPads a player reports the end of a recording before it puts
/// it away, and would put the next one away with it.
class _Playback {
  /// Completes with whether anything was heard, or it was stopped.
  final _over = Completer<bool>();
  AudioPlayer? _player;
  bool _hasStarted = false;
  Future<void>? _silence;

  /// A stop goes on without a player that gives no answer.
  static const _stopLimit = Duration(milliseconds: 300);

  Future<bool> play(
    File file, {
    required double volume,
    required Duration silenceLimit,
  }) async {
    if (_over.isCompleted) return _over.future;
    // The position is only asked for now and then, not for every frame.
    final player = _player = AudioPlayer()..positionUpdater = null;
    final events = player.eventStream.listen((event) {
      if (event.eventType == AudioEventType.complete) _end();
    }, onError: (_) => _giveUp(false));
    unawaited(_start(player, file, volume));
    var position = Duration.zero;
    final watch = Timer.periodic(silenceLimit, (_) async {
      final reached = _hasStarted
          ? await _positionOf(player, silenceLimit)
          : Duration.zero;
      if (reached <= position) _giveUp(position > Duration.zero);
      position = reached;
    });
    final wasHeard = await _over.future;
    watch.cancel();
    await events.cancel();
    return wasHeard;
  }

  Future<void> _start(AudioPlayer player, File file, double volume) async {
    try {
      // As for device voices: heard on silent, and over quieter music.
      await player.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.duckOthers).build(),
      );
      if (_over.isCompleted) return;
      await player.play(
        DeviceFileSource(file.path, mimeType: 'audio/mp4'),
        volume: volume,
      );
      _hasStarted = true;
    } catch (_) {
      _giveUp(false);
    }
  }

  /// Where [player] is in its recording. A busy device may take a while to
  /// say so, which must not cut the recording off.
  Future<Duration> _positionOf(AudioPlayer player, Duration limit) async {
    try {
      final position = await player.getCurrentPosition().timeout(limit);
      return position ?? Duration.zero;
    } catch (_) {
      return Duration.zero;
    }
  }

  /// Completes once nothing is heard any more.
  Future<void> stop() async {
    _giveUp(true);
    await _silence;
  }

  /// It was heard to its end.
  void _end() {
    if (_over.isCompleted) return;
    _over.complete(true);
    Timer(AudioplayersRecordingPlayer.puttingAwayTime, _dispose);
  }

  /// Nothing of it must be heard from now on.
  void _giveUp(bool wasHeard) {
    if (_over.isCompleted) return;
    _over.complete(wasHeard);
    _silence = _dispose().timeout(_stopLimit, onTimeout: () {});
  }

  Future<void> _dispose() async {
    try {
      await _player?.dispose();
    } catch (_) {
      // It was never ready, and has nothing to be heard.
    }
  }
}
