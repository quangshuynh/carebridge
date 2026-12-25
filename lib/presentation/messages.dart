import 'dart:ui' show LocaleStringAttribute;

import 'package:flutter/semantics.dart' show AttributedString;
import 'package:flutter/widgets.dart';

import '../domain/board/board.dart';
import '../domain/board/board_language.dart';
import '../domain/vocabulary/ready_made_boards.dart';
import '../l10n/app_localizations.dart';

extension Messages on BuildContext {
  /// Menus and messages, in the language the caregiver reads settings in.
  AppLocalizations get messages => AppLocalizations.of(this);

  /// That language, for the names of pictures and colors.
  BoardLanguage get menuLanguage =>
      BoardLanguage.byCode(Localizations.localeOf(this).languageCode) ??
      BoardLanguage.english;
}

extension BoardNames on AppLocalizations {
  /// What settings call [board].
  String nameOf(Board board) =>
      board.name == ReadyMadeBoards.firstName ? boardFirstName : board.name;
}

/// The board's own words, in a language the board uses rather than the one
/// settings are read in.
AppLocalizations boardMessages(BoardLanguage language) =>
    lookupAppLocalizations(language.locale);

/// What a screen reader says for [parts] one after another, each marked with
/// its language so it is read by a voice for that language.
AttributedString spokenText(
  Iterable<(BoardLanguage, String)> parts, {
  String separator = ' ',
}) {
  var text = AttributedString('');
  for (final (language, part) in parts) {
    if (part.isEmpty) continue;
    if (text.string.isNotEmpty) text += AttributedString(separator);
    text += AttributedString(
      part,
      attributes: [
        LocaleStringAttribute(
          range: TextRange(start: 0, end: part.length),
          locale: language.locale,
        ),
      ],
    );
  }
  return text;
}
