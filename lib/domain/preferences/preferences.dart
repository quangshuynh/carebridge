import 'package:flutter/foundation.dart';

import '../board/board_language.dart';

/// A setting with a fixed list of values, saved by [id]. Ids never change
/// once released.
abstract interface class SavedOption {
  String get id;
}

/// How large words are drawn on the cards, before the device's own text size.
enum WordSize implements SavedOption {
  standard('standard', 1),
  large('large', 1.3),
  largest('largest', 1.65);

  const WordSize(this.id, this.scale);
  @override
  final String id;
  final double scale;
}

/// How much of a card its picture may fill.
enum PictureSize implements SavedOption {
  small('small', 0.42),
  standard('standard', 0.62),
  large('large', 0.9);

  const PictureSize(this.id, this.widthShare);
  @override
  final String id;

  /// The most of a card's width the picture takes.
  final double widthShare;
}

/// What the cards show. The words are always there for screen readers.
enum CardContent implements SavedOption {
  picturesAndWords('both'),
  pictures('pictures'),
  words('words');

  const CardContent(this.id);
  @override
  final String id;
}

enum SpeechVolume implements SavedOption {
  quiet('quiet', 0.35),
  medium('medium', 0.65),
  full('full', 1);

  const SpeechVolume(this.id, this.level);
  @override
  final String id;

  /// Relative to the device's own volume.
  final double level;
}

enum SpeechPace implements SavedOption {
  slower('slower', 0.32),
  standard('standard', 0.45),
  faster('faster', 0.55);

  const SpeechPace(this.id, this.rate);
  @override
  final String id;

  /// The speech plugin's rate, where 0.5 is the platform's normal speed.
  final double rate;
}

/// How long a finger rests on a choice before it is chosen. Only touch
/// waits: a screen reader, a keyboard, and a switch always choose at once.
enum HoldTime implements SavedOption {
  none('none', Duration.zero),
  short('300', Duration(milliseconds: 300)),
  medium('600', Duration(milliseconds: 600)),
  long('1000', Duration(seconds: 1)),
  longest('2000', Duration(seconds: 2));

  const HoldTime(this.id, this.duration);
  @override
  final String id;
  final Duration duration;
}

/// How long the same choice, chosen again, counts as an accident. Another
/// choice is never blocked.
enum RepeatPause implements SavedOption {
  none('none', Duration.zero),
  standard('600', Duration(milliseconds: 600)),
  one('1000', Duration(seconds: 1)),
  two('2000', Duration(seconds: 2)),
  five('5000', Duration(seconds: 5));

  const RepeatPause(this.id, this.duration);
  @override
  final String id;
  final Duration duration;
}

/// The language of settings and of what screen readers are told, separate
/// from the languages on the board.
enum MenuLanguage implements SavedOption {
  device('device', null),
  english('en', BoardLanguage.english),
  vietnamese('vi', BoardLanguage.vietnamese);

  const MenuLanguage(this.id, this.language);
  @override
  final String id;

  /// Null follows the device.
  final BoardLanguage? language;
}

/// One of the voices installed on the device, as the device names it.
@immutable
class DeviceVoice {
  const DeviceVoice({required this.name, required this.localeTag});
  final String name;

  /// The language and region the device reports, such as `vi-VN`. It says
  /// nothing about a regional accent.
  final String localeTag;

  static const maxTextLength = 200;

  /// Whether the voice can be told apart and saved.
  bool get isValid =>
      name.isNotEmpty &&
      name.length <= maxTextLength &&
      localeTag.length <= maxTextLength;

  @override
  bool operator ==(Object other) =>
      other is DeviceVoice &&
      other.name == name &&
      other.localeTag == localeTag;

  @override
  int get hashCode => Object.hash(name, localeTag);
}

/// How the board looks.
@immutable
class DisplayPreferences {
  const DisplayPreferences({
    this.highContrast = false,
    this.darkBackground = false,
    this.cardColors = true,
    this.wordSize = WordSize.standard,
    this.pictureSize = PictureSize.standard,
    this.cardContent = CardContent.picturesAndWords,
    this.showsMessage = true,
    this.reducesMotion = false,
  });

  /// Heavier outlines and only the strongest colors for text, icons, and
  /// borders.
  final bool highContrast;
  final bool darkBackground;

  /// Whether cards keep their own background colors.
  final bool cardColors;
  final WordSize wordSize;
  final PictureSize pictureSize;
  final CardContent cardContent;

  /// Whether the board has the area repeating what was just chosen. The
  /// chosen card is always marked.
  final bool showsMessage;

  /// No motion even when the device does not ask for that.
  final bool reducesMotion;

  DisplayPreferences copyWith({
    bool? highContrast,
    bool? darkBackground,
    bool? cardColors,
    WordSize? wordSize,
    PictureSize? pictureSize,
    CardContent? cardContent,
    bool? showsMessage,
    bool? reducesMotion,
  }) => DisplayPreferences(
    highContrast: highContrast ?? this.highContrast,
    darkBackground: darkBackground ?? this.darkBackground,
    cardColors: cardColors ?? this.cardColors,
    wordSize: wordSize ?? this.wordSize,
    pictureSize: pictureSize ?? this.pictureSize,
    cardContent: cardContent ?? this.cardContent,
    showsMessage: showsMessage ?? this.showsMessage,
    reducesMotion: reducesMotion ?? this.reducesMotion,
  );

  @override
  bool operator ==(Object other) =>
      other is DisplayPreferences &&
      other.highContrast == highContrast &&
      other.darkBackground == darkBackground &&
      other.cardColors == cardColors &&
      other.wordSize == wordSize &&
      other.pictureSize == pictureSize &&
      other.cardContent == cardContent &&
      other.showsMessage == showsMessage &&
      other.reducesMotion == reducesMotion;

  @override
  int get hashCode => Object.hash(
    highContrast,
    darkBackground,
    cardColors,
    wordSize,
    pictureSize,
    cardContent,
    showsMessage,
    reducesMotion,
  );
}

/// What is heard and felt when something is chosen.
@immutable
class SoundPreferences {
  const SoundPreferences({
    this.speaks = true,
    this.volume = SpeechVolume.full,
    this.pace = SpeechPace.standard,
    this.vibrates = true,
    this.voices = const {},
  });
  final bool speaks;
  final SpeechVolume volume;
  final SpeechPace pace;
  final bool vibrates;

  /// The chosen voice for a language. The device's own default is used for a
  /// language without one, or when the voice is no longer installed.
  final Map<BoardLanguage, DeviceVoice> voices;

  SoundPreferences copyWith({
    bool? speaks,
    SpeechVolume? volume,
    SpeechPace? pace,
    bool? vibrates,
  }) => SoundPreferences(
    speaks: speaks ?? this.speaks,
    volume: volume ?? this.volume,
    pace: pace ?? this.pace,
    vibrates: vibrates ?? this.vibrates,
    voices: voices,
  );

  /// Null goes back to the device's default voice.
  SoundPreferences withVoice(BoardLanguage language, DeviceVoice? voice) =>
      SoundPreferences(
        speaks: speaks,
        volume: volume,
        pace: pace,
        vibrates: vibrates,
        voices: Map.unmodifiable({
          for (final entry in voices.entries)
            if (entry.key != language) entry.key: entry.value,
          language: ?voice,
        }),
      );

  @override
  bool operator ==(Object other) =>
      other is SoundPreferences &&
      other.speaks == speaks &&
      other.volume == volume &&
      other.pace == pace &&
      other.vibrates == vibrates &&
      mapEquals(other.voices, voices);

  @override
  int get hashCode => Object.hash(
    speaks,
    volume,
    pace,
    vibrates,
    Object.hashAllUnordered(
      voices.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );
}

/// How touch is read.
@immutable
class TouchPreferences {
  const TouchPreferences({
    this.hold = HoldTime.none,
    this.repeatPause = RepeatPause.standard,
  });
  final HoldTime hold;
  final RepeatPause repeatPause;

  TouchPreferences copyWith({HoldTime? hold, RepeatPause? repeatPause}) =>
      TouchPreferences(
        hold: hold ?? this.hold,
        repeatPause: repeatPause ?? this.repeatPause,
      );

  @override
  bool operator ==(Object other) =>
      other is TouchPreferences &&
      other.hold == hold &&
      other.repeatPause == repeatPause;

  @override
  int get hashCode => Object.hash(hold, repeatPause);
}

/// Everything about how CareBridge looks, sounds, and responds, whichever
/// board is in use. Kept on the device only.
@immutable
class Preferences {
  const Preferences({
    this.display = const DisplayPreferences(),
    this.sound = const SoundPreferences(),
    this.touch = const TouchPreferences(),
    this.menuLanguage = MenuLanguage.device,
  });

  /// The default for a first launch, or when nothing could be read.
  static const standard = Preferences();

  final DisplayPreferences display;
  final SoundPreferences sound;
  final TouchPreferences touch;
  final MenuLanguage menuLanguage;

  /// The same, but choices say nothing.
  Preferences get withoutSpeech =>
      copyWith(sound: sound.copyWith(speaks: false));

  /// The standard look, sound, and touch, in the same settings language.
  Preferences get startedOver => Preferences(menuLanguage: menuLanguage);

  Preferences copyWith({
    DisplayPreferences? display,
    SoundPreferences? sound,
    TouchPreferences? touch,
    MenuLanguage? menuLanguage,
  }) => Preferences(
    display: display ?? this.display,
    sound: sound ?? this.sound,
    touch: touch ?? this.touch,
    menuLanguage: menuLanguage ?? this.menuLanguage,
  );

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.display == display &&
      other.sound == sound &&
      other.touch == touch &&
      other.menuLanguage == menuLanguage;

  @override
  int get hashCode => Object.hash(display, sound, touch, menuLanguage);
}
