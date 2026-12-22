import 'package:flutter/widgets.dart';

import '../domain/board/board_language.dart';
import '../l10n/app_localizations.dart';

extension Messages on BuildContext {
  /// Menus and messages, in the language the caregiver reads settings in.
  AppLocalizations get messages => AppLocalizations.of(this);

  /// That language, for the names of pictures and colors.
  BoardLanguage get menuLanguage =>
      BoardLanguage.byCode(Localizations.localeOf(this).languageCode) ??
      BoardLanguage.english;
}

/// The board's own words, in a language the board uses rather than the one
/// settings are read in.
AppLocalizations boardMessages(BoardLanguage language) =>
    lookupAppLocalizations(language.locale);
