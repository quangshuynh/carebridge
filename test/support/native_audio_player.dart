import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the native half of the audio plugin: every call takes a
/// moment, and a recording sounds for a moment. Where iOS and Android differ,
/// it does what is harder to deal with.
class NativeAudioPlayer {
  NativeAudioPlayer(this._messenger) {
    _answer('xyz.luan/audioplayers.global', (_) async => null);
    _answer('xyz.luan/audioplayers.global/events', (_) async => null);
    _answer('xyz.luan/audioplayers', _receive);
  }
  final TestDefaultBinaryMessenger _messenger;

  static const _callTime = Duration(milliseconds: 5);

  /// How long a recording is heard.
  Duration recordingTime = const Duration(milliseconds: 100);

  /// Called as soon as a call arrives, before it is carried out.
  void Function(String method)? onCall;
  final calls = <String>[];

  /// The files that were heard to the end.
  final heard = <String>[];

  /// After which time a recording goes silent, as when a phone call comes in.
  /// Nothing reports that. Zero is never to start.
  Duration? silentAfter;

  /// How long a player that reported the end of a recording still has it.
  Duration puttingAwayTime = const Duration(milliseconds: 10);

  /// How long a busy device takes to say where a recording is.
  Duration positionTime = Duration.zero;

  /// Whether calls are answered.
  bool answers = true;
  final _players = <String, _Player>{};

  /// How many players there are, those not disposed of.
  int get players => _players.length;

  /// Whether a recording is heard right now.
  bool get isHeard => _players.values.any((player) => player.isHeard);

  void _answer(String channel, Future<Object?> Function(MethodCall) handler) {
    _messenger.setMockMethodCallHandler(MethodChannel(channel), handler);
    addTearDown(
      () => _messenger.setMockMethodCallHandler(MethodChannel(channel), null),
    );
  }

  Future<Object?> _receive(MethodCall call) async {
    final arguments = call.arguments as Map;
    final id = arguments['playerId'] as String;
    calls.add(call.method);
    onCall?.call(call.method);
    await Future<void>.delayed(_callTime);
    if (!answers) await Completer<void>().future;
    if (call.method == 'create') {
      _players[id] = _Player();
      _answer('xyz.luan/audioplayers/events/$id', (_) async => null);
      return null;
    }
    final player = _players[id];
    if (player == null) throw PlatformException(code: 'disposed');
    switch (call.method) {
      case 'setSourceUrl':
        await player.prepare(arguments['url'] as String);
        _report(id, 'audio.onPrepared');
      case 'resume':
        final source = player.source;
        if (source == null) break;
        player.start(recordingTime, silentAfter, () async {
          heard.add(source.split(RegExp(r'[/\\]')).last);
          _report(id, 'audio.onComplete');
          await Future<void>.delayed(puttingAwayTime);
          // Whatever it has by now.
          player.release();
        });
      case 'getCurrentPosition':
        await Future<void>.delayed(positionTime);
        return player.position?.inMilliseconds;
      case 'stop' || 'release':
        player.release();
      case 'dispose':
        player.release();
        _players.remove(id);
    }
    return null;
  }

  void _report(String id, String event) => unawaited(
    _messenger.handlePlatformMessage(
      'xyz.luan/audioplayers/events/$id',
      const StandardMethodCodec().encodeSuccessEnvelope({
        'event': event,
        'value': true,
      }),
      (_) {},
    ),
  );
}

class _Player {
  static const _preparingTime = Duration(milliseconds: 5);
  String? source;
  Timer? _preparing;
  Timer? _sounding;
  final _heard = Stopwatch();

  Duration? get position => source == null ? null : _heard.elapsed;
  bool get isHeard => _heard.isRunning;

  /// Never completes when the source is put away meanwhile.
  Future<void> prepare(String url) {
    release();
    source = url;
    final isReady = Completer<void>();
    _preparing = Timer(_preparingTime, isReady.complete);
    return isReady.future;
  }

  void start(Duration time, Duration? silentAfter, void Function() onEnd) {
    _sounding?.cancel();
    if (silentAfter == Duration.zero) return;
    _heard.start();
    _sounding = silentAfter == null
        ? Timer(time, onEnd)
        : Timer(silentAfter, _heard.stop);
  }

  void release() {
    source = null;
    _preparing?.cancel();
    _sounding?.cancel();
    _heard
      ..stop()
      ..reset();
  }
}
