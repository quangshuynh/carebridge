import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../domain/board/board_language.dart';
import '../domain/preferences/preferences.dart';

/// The device's own text-to-speech, one utterance at a time.
///
/// The plugin reports what the engine does as events that do not say which
/// utterance they belong to, and it answers late while the engine starts, or
/// never when there is none. So this follows the events itself, which count
/// for an utterance only once the engine was asked to say it, and nothing
/// waits without a limit.
class FlutterTtsVoice {
  FlutterTtsVoice({
    FlutterTts? tts,
    this.startLimit = const Duration(seconds: 10),
    this.stopLimit = const Duration(milliseconds: 300),
  }) : _tts = tts ?? FlutterTts() {
    _tts
      ..setStartHandler(() => _utterance?.start())
      ..setCompletionHandler(() => _onEnd(wasSaid: true))
      ..setCancelHandler(() => _onEnd(wasSaid: false))
      ..setErrorHandler((_) => _utterance?.fail());
  }

  final FlutterTts _tts;

  /// How long a slow engine may take to begin, from the moment something is
  /// chosen, before it counts as failed. An engine that was asked in time may
  /// still be heard later; that is better than cutting off what someone chose
  /// to say. One that was not asked by then is not asked any more.
  final Duration startLimit;

  /// How long to wait for the engine to stop, and to report that it did.
  final Duration stopLimit;

  _Utterance? _utterance;

  /// Languages known to have a voice. A language without one is looked up
  /// again each time, because a caregiver may install one meanwhile.
  final _available = <BoardLanguage>{};

  static const _localeTags = {
    BoardLanguage.english: 'en-US',
    BoardLanguage.vietnamese: 'vi-VN',
  };

  void _onEnd({required bool wasSaid}) {
    // An end before the start is the previous utterance's, arriving late.
    if (_utterance?.hasStarted ?? false) _utterance!.end(wasSaid: wasSaid);
  }

  /// Says [text] and completes with whether all of it was said.
  Future<bool> say(
    String text, {
    required BoardLanguage language,
    required DeviceVoice? voice,
    required SpeechPace pace,
    required SpeechVolume volume,
  }) async {
    final utterance = _utterance = _Utterance(startLimit, _sayingLimit(text));
    unawaited(
      _ask(utterance, text, [
        // Each setting is optional: failing to apply one must not prevent
        // speaking with the device's default voice.
        () => _tts.setLanguage(_localeTags[language]!),
        if (voice != null)
          () => _tts.setVoice({'name': voice.name, 'locale': voice.localeTag}),
        () => _tts.setSpeechRate(pace.rate),
        () => _tts.setVolume(volume.level),
        // iOS only (a no-op elsewhere): the playback category keeps the
        // communicator's voice audible when the ring/silent switch is on
        // silent. Set again each time, because recording a voice changes it.
        () => _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
        ]),
      ]),
    );
    final wasSaid = await utterance.wasSaid;
    if (_utterance == utterance) _utterance = null;
    if (!wasSaid) _available.remove(language);
    return wasSaid;
  }

  Future<void> _ask(
    _Utterance utterance,
    String text,
    List<Future<Object?> Function()> settings,
  ) async {
    for (final setting in settings) {
      if (!utterance.isWanted) return;
      await _attempt(setting);
    }
    if (!utterance.isWanted) return;
    utterance.isAsked = true;
    try {
      if (await _tts.speak(text) == 0) utterance.fail();
    } catch (_) {
      utterance.fail();
    }
  }

  /// Far longer than any engine needs, so only an end that was never
  /// reported reaches it.
  static Duration _sayingLimit(String text) =>
      Duration(milliseconds: 6000 + 250 * text.length);

  /// Stops at once. Waits briefly for the engine to report it, so that end
  /// is not mistaken for the end of what is said next.
  Future<void> stop() async {
    final utterance = _utterance?..isStopped = true;
    try {
      await _tts.stop().timeout(stopLimit, onTimeout: () => null);
      if (utterance != null && utterance.hasStarted) {
        await utterance.wasSaid.timeout(stopLimit, onTimeout: () => false);
      }
    } finally {
      utterance?.end(wasSaid: false);
    }
  }

  /// Whether the device can say something in [language]. English is always
  /// tried, with whatever voice the device has; Vietnamese read by an
  /// English voice would not be understood, so it needs its own.
  Future<bool> isAvailable(BoardLanguage language) async {
    if (language == BoardLanguage.english) return true;
    if (_available.contains(language)) return true;
    final isFound = await _attempt(() => _finds(language)) == true;
    if (isFound) _available.add(language);
    return isFound;
  }

  Future<bool> _finds(BoardLanguage language) async {
    final listed = await _listVoices();
    if (listed.isNotEmpty) {
      return _usable(listed).any((voice) => _speaks(voice, language));
    }
    // Some engines do not list their voices.
    return await _tts.isLanguageAvailable(_localeTags[language]!) == true;
  }

  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) async {
    final voices = {
      for (final voice in _usable(await _listVoices()))
        if (_speaks(voice, language)) voice,
    };
    return voices.toList()..sort(
      (a, b) => a.localeTag == b.localeTag
          ? a.name.compareTo(b.name)
          : a.localeTag.compareTo(b.localeTag),
    );
  }

  static bool _speaks(DeviceVoice voice, BoardLanguage language) =>
      voice.localeTag.toLowerCase().split(RegExp('[-_]')).first ==
      language.code;

  Future<List<Object?>> _listVoices() async {
    final listed = await _attempt(() async => await _tts.getVoices);
    return listed is List ? listed : const [];
  }

  /// The voices that are already installed and work without a network.
  static Iterable<DeviceVoice> _usable(List<Object?> listed) => [
    for (final voice in listed)
      if (voice case {'name': final String name, 'locale': final String tag}
          when '${voice['network_required']}' != '1' &&
              !'${voice['features']}'.contains('notInstalled'))
        DeviceVoice(name: name, localeTag: tag),
  ].where((voice) => voice.isValid);

  Future<Object?> _attempt(Future<Object?> Function() action) async {
    try {
      return await action().timeout(startLimit);
    } catch (_) {
      return null;
    }
  }
}

/// From the choice to the end of the sound. It ends by itself when the engine
/// does not begin or finish in time.
class _Utterance {
  _Utterance(Duration startLimit, this._sayingLimit) {
    _limit = Timer(startLimit, () => end(wasSaid: false));
  }
  final Duration _sayingLimit;
  final _ended = Completer<bool>();
  late Timer _limit;

  /// Whether the engine was asked to say it. What the engine reports before
  /// that is about something else.
  bool isAsked = false;
  bool isStopped = false;
  bool _hasStarted = false;

  bool get hasStarted => _hasStarted;
  bool get isWanted => !isStopped && !_ended.isCompleted;
  Future<bool> get wasSaid => _ended.future;

  void start() {
    if (!isAsked || _ended.isCompleted) return;
    _hasStarted = true;
    _limit.cancel();
    _limit = Timer(_sayingLimit, () => end(wasSaid: true));
  }

  void fail() {
    if (isAsked) end(wasSaid: false);
  }

  void end({required bool wasSaid}) {
    _limit.cancel();
    if (!_ended.isCompleted) _ended.complete(wasSaid);
  }
}
