import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the native half of the audio plugin: every call takes a
/// moment, and a recording sounds for a moment.
class NativeAudioPlayer {
  NativeAudioPlayer(this._messenger) {
    _answer('xyz.luan/audioplayers.global', (_) async => null);
    _answer('xyz.luan/audioplayers.global/events', (_) async => null);
    _answer('xyz.luan/audioplayers', _receive);
  }
  final TestDefaultBinaryMessenger _messenger;

  static const _callTime = Duration(milliseconds: 5);
  static const recordingTime = Duration(milliseconds: 100);

  /// Called as soon as a call arrives, before it is carried out.
  void Function(String method)? onCall;
  final calls = <String>[];

  /// The files that were heard to the end.
  final heard = <String>[];
  String? _source;
  Timer? _sounding;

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
    switch (call.method) {
      case 'create':
        _answer('xyz.luan/audioplayers/events/$id', (_) async => null);
      case 'setSourceUrl':
        _source = arguments['url'] as String;
        Timer(_callTime, () => _report(id, 'audio.onPrepared'));
      case 'resume':
        _sounding?.cancel();
        _sounding = Timer(recordingTime, () {
          heard.add(_source!.split(RegExp(r'[/\\]')).last);
          _report(id, 'audio.onComplete');
        });
      case 'stop':
        _sounding?.cancel();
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
