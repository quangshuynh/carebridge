import 'package:flutter/foundation.dart';

import '../choice_visual_catalog.dart';
import 'board_language.dart';
import 'media_ref.dart';

/// What a choice shows and says in one language.
@immutable
class ChoiceWords {
  const ChoiceWords({
    required this.label,
    required this.phrase,
    this.recording,
  });

  /// The short text on the card.
  final String label;

  /// Exactly what is communicated when the choice is chosen.
  final String phrase;

  /// Someone saying [phrase], played instead of a device voice.
  final MediaRef? recording;

  ChoiceWords withRecording(MediaRef? recording) =>
      ChoiceWords(label: label, phrase: phrase, recording: recording);

  @override
  bool operator ==(Object other) =>
      other is ChoiceWords &&
      other.label == label &&
      other.phrase == phrase &&
      other.recording == recording;

  @override
  int get hashCode => Object.hash(label, phrase, recording);
}

/// The picture on a choice.
@immutable
sealed class ChoicePicture {
  const ChoicePicture();
}

/// One of the pictures that ship with CareBridge.
class IconPicture extends ChoicePicture {
  const IconPicture(this.iconId);
  final String iconId;

  @override
  bool operator ==(Object other) =>
      other is IconPicture && other.iconId == iconId;

  @override
  int get hashCode => iconId.hashCode;
}

/// One character drawn large by the device, such as an emoji or a letter.
class SymbolPicture extends ChoicePicture {
  const SymbolPicture(this.symbol);
  final String symbol;

  @override
  bool operator ==(Object other) =>
      other is SymbolPicture && other.symbol == symbol;

  @override
  int get hashCode => symbol.hashCode;
}

/// A familiar photograph kept on the device.
class PhotoPicture extends ChoicePicture {
  const PhotoPicture(this.photo, {this.showsWhole = false});
  final MediaRef photo;

  /// Shows all of the photograph, leaving space beside it, instead of
  /// filling the card and cutting off its edges.
  final bool showsWhole;

  @override
  bool operator ==(Object other) =>
      other is PhotoPicture &&
      other.photo == photo &&
      other.showsWhole == showsWhole;

  @override
  int get hashCode => Object.hash(photo, showsWhole);
}

/// Words only.
class NoPicture extends ChoicePicture {
  const NoPicture();

  @override
  bool operator ==(Object other) => other is NoPicture;

  @override
  int get hashCode => (NoPicture).hashCode;
}

/// A page of more choices, opened by choosing the choice it belongs to.
@immutable
class ChoiceFolder {
  const ChoiceFolder({this.choices = const [], this.saysPhrase = true});
  final List<BoardChoice> choices;

  /// Whether opening the folder also says its choice's phrase.
  final bool saysPhrase;

  ChoiceFolder copyWith({List<BoardChoice>? choices, bool? saysPhrase}) =>
      ChoiceFolder(
        choices: choices == null ? this.choices : List.unmodifiable(choices),
        saysPhrase: saysPhrase ?? this.saysPhrase,
      );

  @override
  bool operator ==(Object other) =>
      other is ChoiceFolder &&
      other.saysPhrase == saysPhrase &&
      listEquals(other.choices, choices);

  @override
  int get hashCode => Object.hash(saysPhrase, Object.hashAll(choices));
}

/// One choice as a caregiver configures it. The id never changes, whatever
/// is edited or wherever the choice is moved.
@immutable
class BoardChoice {
  const BoardChoice({
    required this.id,
    required this.words,
    required this.picture,
    required this.colorId,
    this.isVisible = true,
    this.folder,
  });
  final String id;

  /// The words in each language the choice has them in; never empty.
  final Map<BoardLanguage, ChoiceWords> words;
  final ChoicePicture picture;
  final String colorId;
  final bool isVisible;

  /// The page this choice opens. Null for a choice that only says its phrase.
  final ChoiceFolder? folder;

  bool get opensFolder => folder != null;

  /// Whether choosing it says its phrase.
  bool get isSpoken => folder?.saysPhrase ?? true;

  /// Every choice in its folder, those in folders inside it included, in the
  /// order a caregiver would read them.
  Iterable<BoardChoice> get everyChoiceInside sync* {
    for (final choice in folder?.choices ?? const <BoardChoice>[]) {
      yield choice;
      yield* choice.everyChoiceInside;
    }
  }

  ChoiceColorOption get colorOption => ChoiceVisualCatalog.colorById(colorId)!;

  /// The languages to use when [wanted] are asked for: those this choice has
  /// words in, or the first language it does have when it has none of them,
  /// so a choice missing a translation is still shown and heard.
  List<BoardLanguage> languagesFor(List<BoardLanguage> wanted) {
    final available = [
      for (final language in wanted)
        if (words.containsKey(language)) language,
    ];
    if (available.isNotEmpty) return available;
    for (final language in BoardLanguage.values) {
      if (words.containsKey(language)) return [language];
    }
    return const [];
  }

  /// The label in the first of [wanted] the choice has.
  String labelIn(List<BoardLanguage> wanted) =>
      words[languagesFor(wanted).first]!.label;

  /// Whether this says what [other] says, in every language both have.
  bool saysTheSameAs(BoardChoice other) {
    final inBoth = words.keys.where(other.words.containsKey);
    return inBoth.isNotEmpty &&
        inBoth.every(
          (language) =>
              words[language]!.withRecording(null) ==
              other.words[language]!.withRecording(null),
        );
  }

  /// The photographs and recordings this choice uses, not those of choices
  /// inside its folder.
  Iterable<MediaRef> get media sync* {
    if (picture case PhotoPicture(:final photo)) yield photo;
    for (final entry in words.values) {
      if (entry.recording case final recording?) yield recording;
    }
  }

  BoardChoice copyWith({
    Map<BoardLanguage, ChoiceWords>? words,
    ChoicePicture? picture,
    String? colorId,
    bool? isVisible,
  }) => BoardChoice(
    id: id,
    words: words == null ? this.words : Map.unmodifiable(words),
    picture: picture ?? this.picture,
    colorId: colorId ?? this.colorId,
    isVisible: isVisible ?? this.isVisible,
    folder: folder,
  );

  BoardChoice withId(String id) => BoardChoice(
    id: id,
    words: words,
    picture: picture,
    colorId: colorId,
    isVisible: isVisible,
    folder: folder,
  );

  /// The same choice opening [folder], or only saying its phrase when null.
  BoardChoice withFolder(ChoiceFolder? folder) => BoardChoice(
    id: id,
    words: words,
    picture: picture,
    colorId: colorId,
    isVisible: isVisible,
    folder: folder,
  );

  @override
  bool operator ==(Object other) =>
      other is BoardChoice &&
      other.id == id &&
      mapEquals(other.words, words) &&
      other.picture == picture &&
      other.colorId == colorId &&
      other.isVisible == isVisible &&
      other.folder == folder;

  @override
  int get hashCode => Object.hash(
    id,
    Object.hashAllUnordered(
      words.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
    picture,
    colorId,
    isVisible,
    folder,
  );
}

/// The words and picture a caregiver enters for a new or edited choice.
@immutable
class ChoiceDraft {
  const ChoiceDraft({
    required this.words,
    required this.picture,
    required this.colorId,
  });
  final Map<BoardLanguage, ChoiceWords> words;
  final ChoicePicture picture;
  final String colorId;
}
