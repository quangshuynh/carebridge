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

  /// How many phrases were stopped whose end is still to be reported.
  int _unreported = 0;

  /// Set while connecting to the engine again.
  Future<bool>? _connecting;

  /// Languages known to have a voice. A language without one is looked up
  /// again each time, because a caregiver may install one meanwhile.
  final _available = <BoardLanguage>{};

  static const _localeTags = {
    BoardLanguage.english: 'en-US',
    BoardLanguage.vietnamese: 'vi-VN',
  };

  void _onEnd({required bool wasSaid}) {
    final utterance = _utterance;
    if (wasSaid) {
      // Reports come in order, so none about an earlier phrase follows.
      _unreported = 0;
    } else if (_unreported > 0 && !(utterance?.isStopped ?? false)) {
      _unreported--;
      return;
    }
    // An end before the start is the previous utterance's, arriving late.
    if (utterance != null && utterance.hasStarted) {
      utterance.end(wasSaid: wasSaid);
    }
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
    unawaited(() async {
      // Calls wait while an engine starts. The plugin then carries them out
      // before it has the engine read in its own language, so the language
      // must not be one of them: it is only set once this was answered.
      await _set(utterance, () => _tts.setVolume(volume.level));
      if (await _chooseVoice(utterance, language, voice)) {
        await _ask(utterance, text, pace);
      } else {
        utterance.end(wasSaid: false);
      }
    }());
    final wasSaid = await utterance.wasSaid;
    if (_utterance == utterance) _utterance = null;
    if (!wasSaid && !utterance.isStopped) _available.remove(language);
    return wasSaid;
  }

  /// Whether what comes next is read by a voice for [language], [chosen] if
  /// the device still has it.
  Future<bool> _chooseVoice(
    _Utterance utterance,
    BoardLanguage language,
    DeviceVoice? chosen,
  ) async {
    Future<bool> setLanguage() async {
      await _connecting;
      return _set(utterance, () => _tts.setLanguage(_localeTags[language]!));
    }

    Future<bool> use(DeviceVoice voice) => _set(
      utterance,
      () => _tts.setVoice({'name': voice.name, 'locale': voice.localeTag}),
    );

    var isFound = await setLanguage();
    var others = const <DeviceVoice>[];
    if (!isFound && utterance.isWanted) {
      // Looking for voices also connects to an engine that was closed.
      final listed = await _listVoices();
      // Asked for a phrase without any engine, the plugin never answers, and
      // asked for another it never ends.
      if (listed == null) return false;
      others = _voicesIn(language, listed);
      isFound = await setLanguage();
    }
    if (chosen != null && await use(chosen)) return true;
    if (isFound) return true;
    // An iPhone knows the languages of the voices there were when CareBridge
    // started, and those of others only by the voice's name.
    for (final voice in others) {
      if (await use(voice)) return true;
    }
    return _canUseAnyVoice(language);
  }

  /// English is tried with whatever voice the device has. Vietnamese read by
  /// the voice of another language would not be understood.
  static bool _canUseAnyVoice(BoardLanguage language) =>
      language == BoardLanguage.english;

  Future<void> _ask(_Utterance utterance, String text, SpeechPace pace) async {
    // Failing to apply one of these must not prevent speaking.
    await _set(utterance, () => _tts.setSpeechRate(pace.rate));
    // iOS only (a no-op elsewhere): the playback category keeps the
    // communicator's voice audible when the ring/silent switch is on silent.
    // Set again each time, because recording a voice changes it.
    await _set(
      utterance,
      () => _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.duckOthers,
      ]),
    );
    if (!utterance.isWanted) return;
    utterance.isAsked = true;
    try {
      if (await _tts.speak(text) == 0) utterance.fail();
    } catch (_) {
      utterance.fail();
    }
  }

  /// Whether the engine applied a setting. One for an utterance that is no
  /// longer wanted would change how the next is said.
  Future<bool> _set(
    _Utterance utterance,
    Future<Object?> Function() setting,
  ) async => utterance.isWanted && await _attempt(setting) == 1;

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
      if (utterance != null) {
        if (utterance.isAsked && !utterance.hasEnded) _unreported++;
        utterance.end(wasSaid: false);
      }
    }
  }

  /// Lets other apps be as loud as before. On iPhones they get quieter while
  /// CareBridge is heard, until it says that it is done. The plugin says so
  /// after a phrase, though not after one that was stopped, and nothing does
  /// after a recording.
  void letOthersBeHeard() => unawaited(
    _tts.setSharedInstance(false).then((_) {}, onError: (Object _) {}),
  );

  /// Whether the device can say something in [language].
  Future<bool> isAvailable(BoardLanguage language) async {
    if (_canUseAnyVoice(language) || _available.contains(language)) return true;
    final isFound = await _attempt(() => _finds(language)) == true;
    if (isFound) _available.add(language);
    return isFound;
  }

  Future<bool> _finds(BoardLanguage language) async {
    final listed = await _listVoices();
    if (listed == null) return false;
    if (listed.isNotEmpty) {
      return _usable(listed).any((voice) => _speaks(voice, language));
    }
    // Some engines do not list their voices.
    return await _tts.isLanguageAvailable(_localeTags[language]!) == true;
  }

  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) async =>
      _voicesIn(language, await _listVoices() ?? const []);

  static List<DeviceVoice> _voicesIn(
    BoardLanguage language,
    List<Object?> listed,
  ) {
    final voices = {
      for (final voice in _usable(listed))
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

  /// What the engine lists as its voices, which may be nothing. Null when
  /// the device has no engine.
  Future<List<Object?>?> _listVoices() async {
    try {
      var listed = await _tts.getVoices.timeout(startLimit);
      if (listed == null) {
        final isConnected = await (_connecting ??= _connect().whenComplete(
          () => _connecting = null,
        ));
        if (!isConnected) return null;
        listed = await _tts.getVoices.timeout(startLimit);
      }
      return listed is List ? listed : const [];
    } catch (_) {
      return const [];
    }
  }

  /// Android closes the engine at times, for example to update it, and then
  /// has no list of voices at all. Asked to speak, the plugin connects again
  /// by itself, but would read the phrase with the voice an engine starts
  /// with, whatever its language. Completes with whether there is an engine.
  Future<bool> _connect() async {
    try {
      final name = await _tts.getDefaultEngine.timeout(startLimit);
      if (name is! String || name.isEmpty) return false;
      await _tts.setEngine(name).timeout(startLimit);
    } catch (_) {
      return false;
    }
    // A phrase that got no answer while there was no engine would be said
    // now, long after it was chosen.
    await _attempt(_tts.stop);
    return true;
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
  bool get hasEnded => _ended.isCompleted;
  bool get isWanted => !isStopped && !hasEnded;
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
