import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';

import '../domain/board/board_language.dart';
import '../domain/preferences/preferences.dart';

/// The device's own text-to-speech, one utterance at a time.
///
/// The plugin reports what the engine does as events that do not say which
/// utterance they belong to, and it can leave its own completion futures
/// waiting forever. So this follows the events itself: an end only counts
/// after the utterance's own start, and nothing waits without a limit.
class FlutterTtsVoice {
  FlutterTtsVoice({
    FlutterTts? tts,
    this.startLimit = const Duration(seconds: 10),
    this.stopLimit = const Duration(milliseconds: 300),
  }) : _tts = tts ?? FlutterTts() {
    _tts
      ..setStartHandler(() => _utterance?.hasStarted = true)
      ..setCompletionHandler(() => _onEnd(wasSaid: true))
      ..setCancelHandler(() => _onEnd(wasSaid: false))
      ..setErrorHandler((_) => _utterance?.end(wasSaid: false));
  }

  final FlutterTts _tts;

  /// How long a slow engine may take to begin before the utterance counts as
  /// failed. It may still be heard later; that is better than cutting off
  /// what someone chose to say.
  final Duration startLimit;

  /// How long to wait for the previous utterance to report that it ended.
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
    final utterance = _utterance = _Utterance();
    try {
      await _useVoice(language, voice);
      await _attempt(() => _tts.setSpeechRate(pace.rate));
      await _attempt(() => _tts.setVolume(volume.level));
      // iOS only (a no-op elsewhere): the playback category keeps the
      // communicator's voice audible when the ring/silent switch is on
      // silent. Set again each time, because recording a voice changes it.
      await _attempt(
        () => _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
        ]),
      );
      if (utterance.hasEnded) return false;
      if (await _tts.speak(text) == 0) return false;
      utterance.limit(startLimit, sayingLimit: _sayingLimit(text));
      final wasSaid = await utterance.wasSaid;
      if (!wasSaid) _available.remove(language);
      return wasSaid;
    } catch (_) {
      return false;
    } finally {
      utterance.end(wasSaid: false);
      if (_utterance == utterance) _utterance = null;
    }
  }

  /// Far longer than any engine needs, so only an end that was never
  /// reported reaches it.
  static Duration _sayingLimit(String text) =>
      Duration(milliseconds: 6000 + 250 * text.length);

  Future<void> _useVoice(BoardLanguage language, DeviceVoice? voice) async {
    // Each setting is optional: failing to apply one must not prevent
    // speaking with the device's default voice.
    await _attempt(() => _tts.setLanguage(_localeTags[language]!));
    if (voice == null) return;
    await _attempt(
      () => _tts.setVoice({'name': voice.name, 'locale': voice.localeTag}),
    );
  }

  /// Stops at once. Waits briefly for the engine to report it, so that end
  /// is not mistaken for the end of what is said next.
  Future<void> stop() async {
    final utterance = _utterance;
    try {
      await _tts.stop();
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
    final listed = await _listVoices();
    final bool found;
    if (listed.isNotEmpty) {
      found = _usable(listed).any((voice) => _speaks(voice, language));
    } else {
      // Some engines do not list their voices.
      found =
          await _attempt(
            () => _tts.isLanguageAvailable(_localeTags[language]!),
          ) ==
          true;
    }
    if (found) _available.add(language);
    return found;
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

  static Future<Object?> _attempt(Future<Object?> Function() action) async {
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }
}

class _Utterance {
  final _ended = Completer<bool>();
  Timer? _timer;
  Duration? _sayingLimit;
  bool _hasStarted = false;

  bool get hasEnded => _ended.isCompleted;
  Future<bool> get wasSaid => _ended.future;

  bool get hasStarted => _hasStarted;
  set hasStarted(bool started) {
    _hasStarted = started;
    if (_sayingLimit case final limit? when !hasEnded) {
      _timer?.cancel();
      _timer = Timer(limit, () => end(wasSaid: true));
    }
  }

  void limit(Duration startLimit, {required Duration sayingLimit}) {
    if (hasEnded) return;
    _sayingLimit = sayingLimit;
    _timer = _hasStarted
        ? Timer(sayingLimit, () => end(wasSaid: true))
        : Timer(startLimit, () => end(wasSaid: false));
  }

  void end({required bool wasSaid}) {
    _timer?.cancel();
    if (!_ended.isCompleted) _ended.complete(wasSaid);
  }
}
