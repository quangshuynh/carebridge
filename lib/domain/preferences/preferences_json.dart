import '../board/board_language.dart';
import 'preferences.dart';

/// Preferences as JSON data in a fixed field order.
///
/// A backup is read strictly with [decode]. What the device itself saved is
/// read with [decodeSaved], where one unreadable setting falls back to its
/// default and never takes the others, such as high contrast, with it.
abstract final class PreferencesJson {
  static Map<String, Object> encode(Preferences preferences) => {
    'display': {
      'highContrast': preferences.display.highContrast,
      'darkBackground': preferences.display.darkBackground,
      'cardColors': preferences.display.cardColors,
      'wordSize': preferences.display.wordSize.id,
      'pictureSize': preferences.display.pictureSize.id,
      'cardContent': preferences.display.cardContent.id,
      'message': preferences.display.showsMessage,
      'reduceMotion': preferences.display.reducesMotion,
    },
    'sound': {
      'speech': preferences.sound.speaks,
      'volume': preferences.sound.volume.id,
      'pace': preferences.sound.pace.id,
      'vibration': preferences.sound.vibrates,
      'voices': {
        for (final language in BoardLanguage.values)
          if (preferences.sound.voices[language] case final voice?)
            language.code: {'name': voice.name, 'locale': voice.localeTag},
      },
    },
    'touch': {
      'hold': preferences.touch.hold.id,
      'repeatPause': preferences.touch.repeatPause.id,
    },
    'menuLanguage': preferences.menuLanguage.id,
  };

  /// Throws a [FormatException] unless [json] is exactly what [encode]
  /// writes.
  static Preferences decode(Object? json) => _decode(json, isStrict: true);

  static Preferences decodeSaved(Object? json) =>
      _decode(json, isStrict: false);

  static Preferences _decode(Object? json, {required bool isStrict}) {
    const standard = Preferences.standard;
    final root = _Fields(json, 'settings', isStrict: isStrict);
    final display = root.object('display');
    final sound = root.object('sound');
    final voices = sound.object('voices');
    final touch = root.object('touch');
    final preferences = Preferences(
      display: DisplayPreferences(
        highContrast: display.flag(
          'highContrast',
          standard.display.highContrast,
        ),
        darkBackground: display.flag(
          'darkBackground',
          standard.display.darkBackground,
        ),
        cardColors: display.flag('cardColors', standard.display.cardColors),
        wordSize: display.option(
          'wordSize',
          WordSize.values,
          standard.display.wordSize,
        ),
        pictureSize: display.option(
          'pictureSize',
          PictureSize.values,
          standard.display.pictureSize,
        ),
        cardContent: display.option(
          'cardContent',
          CardContent.values,
          standard.display.cardContent,
        ),
        showsMessage: display.flag('message', standard.display.showsMessage),
        reducesMotion: display.flag(
          'reduceMotion',
          standard.display.reducesMotion,
        ),
      ),
      sound: SoundPreferences(
        speaks: sound.flag('speech', standard.sound.speaks),
        volume: sound.option(
          'volume',
          SpeechVolume.values,
          standard.sound.volume,
        ),
        pace: sound.option('pace', SpeechPace.values, standard.sound.pace),
        vibrates: sound.flag('vibration', standard.sound.vibrates),
        voices: Map.unmodifiable({
          for (final language in BoardLanguage.values)
            language: ?voices.voice(language.code),
        }),
      ),
      touch: TouchPreferences(
        hold: touch.option('hold', HoldTime.values, standard.touch.hold),
        repeatPause: touch.option(
          'repeatPause',
          RepeatPause.values,
          standard.touch.repeatPause,
        ),
      ),
      menuLanguage: root.option(
        'menuLanguage',
        MenuLanguage.values,
        standard.menuLanguage,
      ),
    );
    for (final fields in [root, display, sound, voices, touch]) {
      fields.finish();
    }
    return preferences;
  }
}

class _Fields {
  _Fields(Object? json, this.name, {required this.isStrict})
    : _json = json is Map<String, Object?>
          ? json
          : isStrict
          ? throw FormatException('$name must be an object')
          : const {};

  final String name;
  final bool isStrict;
  final Map<String, Object?> _json;
  final _asked = <String>{};

  static const _maxVoiceLength = 200;

  _Fields object(String field) {
    _asked.add(field);
    return _Fields(_json[field], '$name "$field"', isStrict: isStrict);
  }

  bool flag(String field, bool fallback) {
    _asked.add(field);
    final value = _json[field];
    return value is bool ? value : _wrong(field, fallback);
  }

  T option<T extends SavedOption>(String field, List<T> values, T fallback) {
    _asked.add(field);
    for (final value in values) {
      if (value.id == _json[field]) return value;
    }
    return _wrong(field, fallback);
  }

  DeviceVoice? voice(String field) {
    _asked.add(field);
    if (!_json.containsKey(field)) return null;
    final value = _json[field];
    if (value is Map<String, Object?> && value.length == 2) {
      final (name, locale) = (value['name'], value['locale']);
      if (name is String &&
          locale is String &&
          name.isNotEmpty &&
          name.length <= _maxVoiceLength &&
          locale.length <= _maxVoiceLength) {
        return DeviceVoice(name: name, localeTag: locale);
      }
    }
    return _wrong(field, null);
  }

  T _wrong<T>(String field, T fallback) => isStrict
      ? throw FormatException('$name "$field" is missing or not valid')
      : fallback;

  void finish() {
    if (!isStrict) return;
    for (final field in _json.keys) {
      if (!_asked.contains(field)) {
        throw FormatException('$name has an unknown field "$field"');
      }
    }
  }
}
