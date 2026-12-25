import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the native half of the speech plugin on Android: one thread
/// that answers calls in order, and an engine that takes its time to start,
/// to begin a phrase, and to report what it does.
class NativeSpeechEngine {
  NativeSpeechEngine(this._messenger) {
    _messenger.setMockMethodCallHandler(_channel, _receive);
    addTearDown(() => _messenger.setMockMethodCallHandler(_channel, null));
  }
  static const _channel = MethodChannel('flutter_tts');
  final TestDefaultBinaryMessenger _messenger;

  /// How long each call takes.
  static const callTime = Duration(milliseconds: 5);

  /// Between being asked for a phrase and its first sound.
  static const latency = Duration(milliseconds: 200);

  /// How long every phrase takes.
  static const phraseTime = Duration(seconds: 1);

  /// How long it takes to connect to an engine again.
  Duration connectingTime = const Duration(milliseconds: 400);

  /// False while the engine still starts: calls wait, unanswered.
  bool isReady = true;

  /// Whether the device has an engine at all.
  bool exists = true;

  /// What the engine reads in until it is told another language.
  String defaultLanguage = 'en-US';

  /// Whether a phrase begins at the very moment it is stopped.
  bool startsWhileStopping = false;

  /// How long the report about a phrase that was stopped takes. The engine
  /// reports from threads of its own.
  Duration reportTime = const Duration(milliseconds: 1);

  /// Called as soon as a call arrives, before it is carried out.
  void Function(String method)? onCall;

  /// The phrases that were asked for, and those that were heard to the end.
  final asked = <String>[];
  final heard = <String>[];

  /// The language of the voice that read each phrase in [heard].
  final heardIn = <String>[];
  final calls = <String>[];

  late String _language = defaultLanguage;
  bool _isOpen = true;
  bool get _isConnected => exists && _isOpen;

  /// Calls on their way, and those that wait for an engine to start.
  final _calls = <(MethodCall, Completer<Object?>)>[];
  final _waiting = <(MethodCall, Completer<Object?>)>[];
  bool _isWorking = false;
  String? _phrase;
  bool _hasBegun = false;
  Timer? _speaking;

  /// The system closes the engine, for example to update it. Nothing reports
  /// that. All it was told is forgotten.
  void close() {
    _isOpen = false;
    _phrase = null;
    _speaking?.cancel();
  }

  void _connect([Completer<Object?>? answer]) {
    isReady = false;
    Timer(connectingTime, () {
      start();
      answer?.complete(1);
    });
  }

  /// The engine has started. The plugin carries out all that waited for it,
  /// and only then has it read in the engine's own language.
  void start() {
    isReady = true;
    _isOpen = true;
    _language = defaultLanguage;
    final waiting = [..._waiting];
    _waiting.clear();
    for (final (call, answer) in waiting) {
      _carryOut(call, answer);
    }
    _language = defaultLanguage;
  }

  Future<Object?> _receive(MethodCall call) {
    final answer = Completer<Object?>();
    calls.add(call.method);
    _calls.add((call, answer));
    unawaited(_work());
    onCall?.call(call.method);
    return answer.future;
  }

  Future<void> _work() async {
    if (_isWorking) return;
    _isWorking = true;
    while (_calls.isNotEmpty) {
      await Future<void>.delayed(callTime);
      final (call, answer) = _calls.removeAt(0);
      isReady ? _carryOut(call, answer) : _waiting.add((call, answer));
    }
    _isWorking = false;
  }

  void _carryOut(MethodCall call, Completer<Object?> answer) {
    switch (call.method) {
      case 'speak' when !_isConnected:
        // The only call for which the plugin connects by itself. Without any
        // engine it goes unanswered, and a second one never ends.
        _waiting.add((call, answer));
        if (exists) _connect();
      case 'speak':
        final arguments = call.arguments;
        _speak(arguments is Map ? arguments['text'] as String : '$arguments');
        answer.complete(1);
      case 'stop':
        _stop();
        answer.complete(1);
      case 'getVoices':
        answer.complete(
          _isConnected
              ? [
                  {'name': 'Sam', 'locale': 'en-US'},
                  {'name': 'Linh', 'locale': 'vi-VN'},
                ]
              : null,
        );
      case 'isLanguageAvailable':
        answer.complete(_isConnected);
      case 'setLanguage':
        if (_isConnected) _language = call.arguments as String;
        answer.complete(_isConnected ? 1 : 0);
      case 'setVoice' when !_isConnected:
        answer.completeError(PlatformException(code: 'error'));
      case 'getDefaultEngine':
        answer.complete(exists ? 'org.example.engine' : null);
      case 'setEngine':
        _connect(answer);
      default:
        answer.complete(1);
    }
  }

  void _speak(String phrase) {
    asked.add(phrase);
    _phrase = phrase;
    final language = _language;
    _hasBegun = false;
    _speaking?.cancel();
    _speaking = Timer(latency, () {
      _hasBegun = true;
      _report('speak.onStart');
      _speaking = Timer(phraseTime, () {
        heard.add(phrase);
        heardIn.add(language);
        _phrase = null;
        _report('speak.onComplete');
      });
    });
  }

  void _stop() {
    _speaking?.cancel();
    if (_phrase == null) return;
    _phrase = null;
    final begins = startsWhileStopping && !_hasBegun;
    Timer(reportTime, () {
      if (begins) _report('speak.onStart');
      _report('speak.onCancel');
    });
  }

  void _report(String event) => unawaited(
    _messenger.handlePlatformMessage(
      _channel.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(event, true)),
      (_) {},
    ),
  );
}
