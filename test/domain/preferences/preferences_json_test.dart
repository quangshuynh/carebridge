import 'dart:convert';

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/preferences/preferences_json.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every setting changed from its default.
final changed = Preferences(
  display: const DisplayPreferences(
    highContrast: true,
    darkBackground: true,
    cardColors: false,
    wordSize: WordSize.largest,
    pictureSize: PictureSize.small,
    cardContent: CardContent.words,
    showsMessage: false,
    reducesMotion: true,
  ),
  sound:
      const SoundPreferences(
        speaks: false,
        volume: SpeechVolume.quiet,
        pace: SpeechPace.slower,
        vibrates: false,
      ).withVoice(
        BoardLanguage.vietnamese,
        const DeviceVoice(name: 'Linh', localeTag: 'vi-VN'),
      ),
  touch: const TouchPreferences(
    hold: HoldTime.long,
    repeatPause: RepeatPause.two,
  ),
  menuLanguage: MenuLanguage.vietnamese,
);

Map<String, Object?> json() =>
    jsonDecode(jsonEncode(PreferencesJson.encode(changed)))
        as Map<String, Object?>;

void main() {
  test('starting over keeps nothing but the settings language', () {
    expect(changed.startedOver, isNot(Preferences.standard));
    expect(
      changed.startedOver,
      Preferences(menuLanguage: changed.menuLanguage),
    );
  });

  test('every setting survives being written and read', () {
    expect(PreferencesJson.decode(json()), changed);
    expect(PreferencesJson.decodeSaved(json()), changed);
    expect(
      PreferencesJson.decode(PreferencesJson.encode(Preferences.standard)),
      Preferences.standard,
    );
  });

  test('saved ids stay the same', () {
    expect(
      jsonEncode(json()),
      '''
{"display":{"highContrast":true,"darkBackground":true,"cardColors":false,
"wordSize":"largest","pictureSize":"small","cardContent":"words",
"message":false,"reduceMotion":true},
"sound":{"speech":false,"volume":"quiet","pace":"slower","vibration":false,
"voices":{"vi":{"name":"Linh","locale":"vi-VN"}}},
"touch":{"hold":"1000","repeatPause":"2000"},"menuLanguage":"vi"}'''
          .replaceAll('\n', ''),
    );
    for (final values in <List<SavedOption>>[
      WordSize.values,
      PictureSize.values,
      CardContent.values,
      SpeechVolume.values,
      SpeechPace.values,
      HoldTime.values,
      RepeatPause.values,
      MenuLanguage.values,
    ]) {
      expect(values.map((value) => value.id).toSet(), hasLength(values.length));
    }
  });

  group('one damaged setting', () {
    final damage = <String, void Function(Map<String, Object?> json)>{
      'missing': (json) => (json['display']! as Map).remove('wordSize'),
      'the wrong type': (json) => (json['display']! as Map)['wordSize'] = 3,
      'unknown': (json) => (json['display']! as Map)['wordSize'] = 'huge',
    };
    for (final MapEntry(key: what, value: apply) in damage.entries) {
      test('that is $what keeps the others when saved here', () {
        final damaged = json();
        apply(damaged);
        expect(
          PreferencesJson.decodeSaved(damaged),
          changed.copyWith(
            display: changed.display.copyWith(wordSize: WordSize.standard),
          ),
        );
      });

      test('that is $what refuses a whole backup', () {
        final damaged = json();
        apply(damaged);
        expect(() => PreferencesJson.decode(damaged), throwsFormatException);
      });
    }
  });

  test('a backup with unknown settings is refused, a saved file is not', () {
    final extra = json();
    (extra['touch']! as Map)['pressure'] = 'hard';
    expect(() => PreferencesJson.decode(extra), throwsFormatException);
    expect(PreferencesJson.decodeSaved(extra), changed);
  });

  test('anything else is the standard settings', () {
    for (final other in [null, 4, 'text', <Object?>[], <String, Object?>{}]) {
      expect(PreferencesJson.decodeSaved(other), Preferences.standard);
      expect(() => PreferencesJson.decode(other), throwsFormatException);
    }
  });

  test('a damaged voice goes back to the default voice', () {
    for (final voice in <Object?>[
      null,
      'Linh',
      <String, Object?>{},
      {'name': '', 'locale': 'vi-VN'},
      {'name': 'x' * 500, 'locale': 'vi-VN'},
    ]) {
      final damaged = json();
      ((damaged['sound']! as Map)['voices'] as Map)['vi'] = voice;
      expect(PreferencesJson.decodeSaved(damaged).sound.voices, isEmpty);
    }
  });

  test('the defaults are the board as it always was', () {
    const standard = Preferences.standard;
    expect(standard.display.highContrast, isFalse);
    expect(standard.display.showsMessage, isTrue);
    expect(standard.sound.speaks, isTrue);
    expect(standard.sound.pace.rate, 0.45);
    expect(standard.sound.volume.level, 1);
    expect(standard.touch.hold.duration, Duration.zero);
    expect(
      standard.touch.repeatPause.duration,
      const Duration(milliseconds: 600),
    );
  });
}
