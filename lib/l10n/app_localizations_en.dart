// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get boardIdle => 'Choose what you want to say';

  @override
  String boardSays(String phrase) {
    return 'Says: $phrase';
  }

  @override
  String boardSelected(String phrase) {
    return 'Selected. $phrase';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsOpenHint => 'open settings';

  @override
  String get backToBoard => 'Back to board';

  @override
  String get highContrast => 'High contrast';

  @override
  String get stateOn => 'On';

  @override
  String get stateOff => 'Off';

  @override
  String get systemHighContrastNote =>
      'High contrast is also on while the device asks for more contrast.';

  @override
  String get choicesTitle => 'Choices';

  @override
  String get settingsChoicesBody =>
      'Add choices, change their words, pictures, and order, or hide them from the board.';

  @override
  String get editChoices => 'Edit choices';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupBody =>
      'Save your boards and settings to a file you keep, or replace them from a CareBridge backup file. The boards are never part of the device’s own cloud backup, so save a new file after bigger changes.';

  @override
  String get backupExport => 'Export board backup';

  @override
  String get backupImport => 'Import board backup';

  @override
  String get backupExported => 'Backup saved. Your settings are unchanged.';

  @override
  String get backupExportCancelled => 'Export cancelled. No file was saved.';

  @override
  String get backupExportFailed =>
      'The backup could not be saved there. Try another place. Your settings are unchanged.';

  @override
  String get backupImported =>
      'Backup imported. Your settings and choices were replaced.';

  @override
  String get backupImportCancelled => 'Import cancelled. Nothing was changed.';

  @override
  String get backupImportUnreadable =>
      'That file could not be opened. Nothing was changed.';

  @override
  String get backupImportFailed =>
      'What is in the backup could not be saved on this device. Nothing was changed. Try again.';

  @override
  String get backupTooLarge =>
      'That file is too large to be a CareBridge backup. Nothing was changed.';

  @override
  String get backupNewerVersion =>
      'That backup is from a newer version of CareBridge. Update CareBridge, then try again. Nothing was changed.';

  @override
  String get backupDamaged =>
      'That backup is damaged or has settings CareBridge does not support. Nothing was changed.';

  @override
  String get backupNotBackup =>
      'That file is not a CareBridge backup. Nothing was changed.';

  @override
  String get importTitle => 'Replace current settings?';

  @override
  String get importBody =>
      'The settings in CareBridge will be replaced by the ones in this backup.';

  @override
  String importHighContrast(String now, String after) {
    return 'High contrast: $now now, $after after import.';
  }

  @override
  String importChoicesAfter(String choices) {
    return 'Choices after import: $choices.';
  }

  @override
  String importChoicesNow(String choices) {
    return 'They replace the choices on the board now: $choices.';
  }

  @override
  String get importNoChoices =>
      'This older backup has no choices, so the choices on the board stay the same.';

  @override
  String importHidden(int count) {
    return '($count hidden)';
  }

  @override
  String get importCancel => 'Keep what is here now';

  @override
  String get importConfirm => 'Use the backup';

  @override
  String get editSaved => 'Saved. The board shows this change.';

  @override
  String get editSaveFailed =>
      'This change could not be saved. Nothing changed. Try again.';

  @override
  String get editNoneVisible =>
      'At least one choice must stay on the board. Nothing changed.';

  @override
  String editTooMany(int count) {
    return 'This page already has the most choices it can hold ($count). Nothing changed.';
  }

  @override
  String get editUnknownChoice =>
      'That choice is no longer on the board. Nothing changed.';

  @override
  String get editNotAllowed => 'That change is not allowed. Nothing changed.';

  @override
  String get restoreTitle => 'Restore the original six choices?';

  @override
  String restoreBody(int added) {
    String _temp0 = intl.Intl.pluralLogic(
      added,
      locale: localeName,
      other: 'The $added added choices and changes',
      one: 'The 1 added choice and changes',
      zero: 'Changes',
    );
    return 'Food, Drink, Drive, Help, Rest, and Finished come back with their original words, pictures, and order. $_temp0 you made are removed, also in folders, quick answers, and favorites. You can undo this.';
  }

  @override
  String get restoreCancel => 'Keep the choices here now';

  @override
  String get restoreConfirm => 'Restore original';

  @override
  String get choicesIntro =>
      'Tap a choice to change its words, picture, or place, or to hide or show it.';

  @override
  String get choicesLoadProblem =>
      'The saved boards could not be read, so the original choices are shown. If you have a backup, you can import it in settings.';

  @override
  String get choicesAdd => 'Add a choice';

  @override
  String choicesFull(int count) {
    return 'This page holds at most $count choices, hidden ones included. Move or delete one to make room.';
  }

  @override
  String get choicesRestoreOriginal => 'Restore original six choices';

  @override
  String choiceRow(
    String label,
    String phrase,
    String state,
    int position,
    int count,
  ) {
    return '$label. Says: $phrase $state. Position $position of $count.';
  }

  @override
  String get choiceRowHint => 'change this choice';

  @override
  String get choiceShown => 'On the board';

  @override
  String get choiceHidden => 'Hidden from the board';

  @override
  String get choiceHiddenBadge => 'Hidden';

  @override
  String get choiceTitle => 'Choice';

  @override
  String get choiceMissing => 'This choice is no longer on the board.';

  @override
  String choicePlace(int position, int count, String state) {
    return 'Position $position of $count. $state.';
  }

  @override
  String editSavedAs(String state) {
    return 'Saved. $state';
  }

  @override
  String choiceSays(String phrase) {
    return 'Says: $phrase';
  }

  @override
  String get choiceEdit => 'Change words or picture';

  @override
  String get choiceMoveEarlier => 'Move earlier';

  @override
  String get choiceMoveLater => 'Move later';

  @override
  String get choiceHide => 'Hide from board';

  @override
  String get choiceShow => 'Show on board';

  @override
  String get formNewTitle => 'New choice';

  @override
  String get formEditTitle => 'Change choice';

  @override
  String get formLabel => 'Words on the button';

  @override
  String get formPhrase => 'What CareBridge says';

  @override
  String get formPhraseHelp => 'Spoken exactly as written.';

  @override
  String get formPicture => 'Picture';

  @override
  String get formColor => 'Color';

  @override
  String get formPreviewEmpty => 'Choose a picture below';

  @override
  String get formAdd => 'Add to board';

  @override
  String get formSave => 'Save changes';

  @override
  String get cancel => 'Cancel';

  @override
  String get formBlankLabel => 'Enter the words for the button.';

  @override
  String get formBlankPhrase => 'Enter what CareBridge should say.';

  @override
  String formTooLong(int count) {
    return 'Use $count characters or fewer.';
  }

  @override
  String get formInvalidText => 'Use letters, numbers, and punctuation only.';

  @override
  String get formNoPicture => 'Choose a picture, or “No picture”.';

  @override
  String get formAttention =>
      'Some details need attention. See the messages above.';

  @override
  String get formStillSaving => 'Another change is still saving. Try again.';

  @override
  String get discardTitle => 'Leave without saving?';

  @override
  String get discardBody => 'The changes on this page will be lost.';

  @override
  String get discardCancel => 'Keep editing';

  @override
  String get discardConfirm => 'Leave without saving';

  @override
  String get backupExportTooLarge =>
      'The photographs and recordings are too large for one backup. Remove some, then try again. Your settings are unchanged.';

  @override
  String backupLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count photographs or recordings are no longer on this device, so they are not in the backup.',
      one: '1 photograph or recording is no longer on this device, so it is not in the backup.',
    );
    return '$_temp0';
  }

  @override
  String importBoardsAfter(String boards) {
    return 'Boards after import: $boards.';
  }

  @override
  String importBoardsNow(String boards) {
    return 'They replace the boards here now: $boards.';
  }

  @override
  String importBoard(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choices',
      one: '1 choice',
    );
    return '$name ($_temp0)';
  }

  @override
  String importMedia(int photos, int recordings) {
    return 'Photographs: $photos. Recordings: $recordings.';
  }

  @override
  String get editUndo => 'Undo';

  @override
  String get editRedo => 'Redo';

  @override
  String get editUndone => 'Undone. The last change was taken back.';

  @override
  String get editRedone => 'The change was made again.';

  @override
  String get editRestored =>
      'The earlier version is back. You can still undo this.';

  @override
  String get editStartedOver =>
      'The board is back to the original choices. You can still undo this.';

  @override
  String get previewHear => 'Hear it';

  @override
  String get previewStop => 'Stop';

  @override
  String previewNoVoice(String language) {
    return 'This device has no voice for $language. You can add one in the device’s settings.';
  }

  @override
  String get previewFailed => 'This device could not say it. Try again.';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageVietnamese => 'Vietnamese';

  @override
  String get boardOpensMore => 'Opens more choices.';

  @override
  String get boardBack => 'Back';

  @override
  String get boardFavorites => 'Favorites';

  @override
  String get boardRecent => 'Recent';

  @override
  String get boardClear => 'Clear';

  @override
  String get boardPrevious => 'Previous';

  @override
  String get boardNext => 'Next';

  @override
  String boardPart(int number, int count) {
    return 'Page $number of $count';
  }

  @override
  String get boardStop => 'Stop speaking';

  @override
  String get boardNothingHere => 'Nothing here yet';

  @override
  String get boardNoFavorites => 'No favorites yet';

  @override
  String get boardNoRecent => 'Nothing chosen yet';

  @override
  String get previewTry => 'Try the board';

  @override
  String get previewTitle =>
      'Trying the board. Nothing chosen here is remembered.';

  @override
  String get previewClose => 'Back to settings';

  @override
  String get previewPicture => 'How the board looks on this device';

  @override
  String get touchTry => 'Try it here';

  @override
  String get touchTryHelp =>
      'This choice follows the settings above. It says nothing, and nothing is remembered.';

  @override
  String touchTried(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Chosen $count times',
      one: 'Chosen once',
      zero: 'Not chosen yet',
    );
    return '$_temp0';
  }

  @override
  String get boardListTitle => 'Boards';

  @override
  String boardListValue(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boards',
      one: '1 board',
    );
    return 'In use: $name. $_temp0.';
  }

  @override
  String get boardListIntro =>
      'A board is a complete set of choices with its own languages and layout. You can keep several, for example one for home and one for school. Only one is in use, and you can change it only here.';

  @override
  String boardChoiceCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choices',
      one: '1 choice',
      zero: 'No choices yet',
    );
    return '$_temp0';
  }

  @override
  String get boardInUse => 'In use';

  @override
  String get boardAdd => 'Add a board';

  @override
  String boardLimit(int count) {
    return 'CareBridge keeps at most $count boards. Delete one to add another.';
  }

  @override
  String boardAdded(String name) {
    return '“$name” was added. It is not in use yet.';
  }

  @override
  String boardDeleted(String name) {
    return '“$name” was deleted.';
  }

  @override
  String get boardTitle => 'Board';

  @override
  String get boardUse => 'Use this board';

  @override
  String get boardNotUsable =>
      'This board cannot be used yet, because its main page has nothing to choose. Add or show a choice there first.';

  @override
  String boardNowInUse(String name) {
    return '“$name” is in use now.';
  }

  @override
  String get boardRename => 'Rename';

  @override
  String get boardCopy => 'Make a copy';

  @override
  String boardCopyName(String name) {
    return '$name (copy)';
  }

  @override
  String get boardDelete => 'Delete this board';

  @override
  String get boardDeleteInUse =>
      'The board in use cannot be deleted. Use another board first.';

  @override
  String get boardDeleteTitle => 'Delete this board?';

  @override
  String boardDeleteBody(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: ' with its $count choices',
      one: ' with its 1 choice',
      zero: '. It has no choices',
    );
    return '“$name” is deleted$_temp0. Other boards stay as they are. You can undo this.';
  }

  @override
  String get boardDeleteCancel => 'Keep this board';

  @override
  String get boardDeleteConfirm => 'Delete board';

  @override
  String get boardGone => 'This board is no longer here.';

  @override
  String get boardSavedNotInUse =>
      'Saved. The change shows once this board is in use.';

  @override
  String get boardNewTitle => 'New board';

  @override
  String get boardStartFrom => 'Start from';

  @override
  String get boardNewNote =>
      'The new board has the same languages as the board in use. Adding it does not change which board is in use.';

  @override
  String get boardStartOriginal => 'Original choices';

  @override
  String get boardStartOriginalHelp =>
      'The six choices CareBridge starts with.';

  @override
  String get boardStartEveryday => 'Everyday';

  @override
  String get boardStartEverydayHelp =>
      'Quick answers, words used often, and folders such as food, things to do, and feelings.';

  @override
  String get boardStartFour => 'Four large choices';

  @override
  String get boardStartFourHelp => 'More, Finished, Help, and Stop.';

  @override
  String get boardStartYesNo => 'Yes and no';

  @override
  String get boardStartYesNoHelp =>
      'Two choices, as large as the screen allows.';

  @override
  String get boardStartEmpty => 'Empty board';

  @override
  String get boardStartEmptyHelp => 'No choices yet. Add some before using it.';

  @override
  String get boardAddThis => 'Add this board';

  @override
  String get boardName => 'Name of the board';

  @override
  String get boardNameHelp => 'Only shown in settings, never on the board.';

  @override
  String get boardNameBlank => 'Enter a name for the board.';

  @override
  String boardRenamed(String name) {
    return 'This board is now called “$name”.';
  }

  @override
  String get layoutTitle => 'Board layout';

  @override
  String layoutOf(String name) {
    return 'Board: $name';
  }

  @override
  String get layoutPageTitle => 'Choices on one page';

  @override
  String get layoutPageHelp =>
      '“All at once” shows every choice, as large as they fit. With a number, each choice keeps its place when others are added after it. Either way, choices that do not fit go to the next pages.';

  @override
  String get layoutAllAtOnce => 'All at once';

  @override
  String layoutOnOnePage(int count) {
    return '$count on one page';
  }

  @override
  String get layoutKeepPlaces => 'Keep places';

  @override
  String get layoutKeepPlacesHelp =>
      'A hidden choice leaves its place empty, so the others do not move.';

  @override
  String get layoutButtonsTitle => 'Buttons on the board';

  @override
  String get layoutFavorites => 'Favorites';

  @override
  String get layoutFavoritesHelp =>
      'Opens a page with the choices marked as favorites.';

  @override
  String get layoutRecent => 'Recent';

  @override
  String get layoutRecentHelp =>
      'Opens a page with the last choices made. They are kept only on this device, and turning this off forgets them.';

  @override
  String get layoutClear => 'Clear';

  @override
  String get layoutClearHelp =>
      'Takes the message back, so nothing stays chosen and speaking stops.';

  @override
  String get resetSectionTitle => 'Protect and start over';

  @override
  String get resetSectionHelp =>
      'Bring back earlier boards, ask for a code before settings open, or start over.';

  @override
  String get versionListTitle => 'Earlier versions';

  @override
  String versionIntro(int count) {
    return 'Each time settings are opened, CareBridge keeps the boards as they were before the first change. It also keeps them before a backup is imported, an earlier version is brought back, or the boards start over. The last $count versions are kept.';
  }

  @override
  String get versionReading => 'Reading the earlier versions.';

  @override
  String get versionNone => 'There is no earlier version yet.';

  @override
  String get versionReadFailed =>
      'The earlier versions could not be read. The boards here now are not affected.';

  @override
  String get versionTryAgain => 'Try again';

  @override
  String versionTime(String date, String time) {
    return '$date at $time';
  }

  @override
  String get versionReasonChanges => 'Before changes in settings';

  @override
  String get versionReasonImport => 'Before a backup was imported';

  @override
  String get versionReasonRestore =>
      'Before an earlier version was brought back';

  @override
  String get versionReasonReset => 'Before starting over';

  @override
  String get versionTitle => 'Earlier version';

  @override
  String get versionComesBack => 'What comes back';

  @override
  String get versionReplaces => 'What it replaces';

  @override
  String get versionOnlyBoards =>
      'Only boards come back. All other settings stay as they are now.';

  @override
  String get versionSame =>
      'The boards here now are the same as this version, so there is nothing to bring back.';

  @override
  String get versionBringBack => 'Bring this back';

  @override
  String get versionConfirmTitle => 'Bring this version back?';

  @override
  String get versionConfirmBody =>
      'It replaces the boards here now. They are kept as an earlier version, and you can undo this.';

  @override
  String get resetCancel => 'Keep as it is';

  @override
  String get versionConfirm => 'Bring back';

  @override
  String get resetTitle => 'Start over';

  @override
  String get resetIntro =>
      'There are three ways to start over. Each changes only what it says, and asks first.';

  @override
  String get resetBoardsTitle => 'Boards';

  @override
  String get resetBoardsHelp =>
      'Replaces every board with the one CareBridge starts with: the original six choices, in English. All other settings stay as they are. The boards here now are kept as an earlier version.';

  @override
  String get resetBoards => 'Bring back the original choices';

  @override
  String get resetBoardsConfirmTitle => 'Bring back the original choices?';

  @override
  String resetBoardsConfirmBody(String boards) {
    return 'These boards are replaced: $boards. They are kept as an earlier version, and you can undo this.';
  }

  @override
  String get resetBoardsConfirm => 'Replace the boards';

  @override
  String get resetPreferencesTitle => 'Look, sound, and touch';

  @override
  String get resetPreferencesHelp =>
      'Puts contrast, sizes, sound, the chosen voice, and touch timing back to standard. Boards, the settings language, and the code stay as they are.';

  @override
  String get resetPreferences => 'Use standard settings';

  @override
  String get resetPreferencesConfirmTitle => 'Use standard settings?';

  @override
  String get resetPreferencesConfirmBody =>
      'Everything set for look, sound, and touch goes back to standard. You can undo this while this page is open.';

  @override
  String get resetPreferencesDone =>
      'Look, sound, and touch are back to standard.';

  @override
  String get resetPreferencesUndone =>
      'Look, sound, and touch are as they were before.';

  @override
  String get resetEverythingTitle => 'Everything in CareBridge';

  @override
  String get resetEverythingHelp =>
      'Erases every board, earlier version, photograph, recording, recent choice, and setting, and the code. CareBridge is then as on its first day. This cannot be undone. To keep anything, export a board backup first, under Backup in settings. Backup files are not touched.';

  @override
  String get resetEverything => 'Erase everything';

  @override
  String get resetEverythingConfirmTitle => 'Erase everything in CareBridge?';

  @override
  String resetEverythingConfirmBody(String boards) {
    return 'This cannot be undone. Lost for good: $boards, every earlier version, photograph, recording, and recent choice, all settings, and the code.';
  }

  @override
  String get resetEverythingCancel => 'Keep everything';

  @override
  String get resetEverythingFailed =>
      'Not everything could be erased. Something is still on this device. Try again.';

  @override
  String get codeTitle => 'Protect settings';

  @override
  String get codeOn => 'On. A code is asked for.';

  @override
  String get codeOff => 'Off. No code is asked for.';

  @override
  String codeIntro(int seconds) {
    return 'Settings can ask for a code of four digits, so they are not opened by accident. It does not keep anyone out: anyone can remove it by holding a button for $seconds seconds.';
  }

  @override
  String get codeKept =>
      'CareBridge keeps the code on this device. It is never part of a board backup.';

  @override
  String codeIfForgotten(String forgotten, int seconds) {
    return 'If it is forgotten, press “$forgotten” where the code is asked for, then hold the button there for $seconds seconds. Only the code is removed.';
  }

  @override
  String get codeTurnOn => 'Turn on a code';

  @override
  String get codeChange => 'Change the code';

  @override
  String get codeTurnOff => 'Turn off the code';

  @override
  String get codeTurnOffTitle => 'Turn off the code?';

  @override
  String get codeTurnOffBody =>
      'Settings then open without a code. A new one can be turned on at any time.';

  @override
  String get codeTurnOffCancel => 'Keep the code';

  @override
  String get codeTurnedOn =>
      'The code is on. It is asked for the next time settings are opened.';

  @override
  String get codeChanged => 'The code was changed.';

  @override
  String get codeTurnedOff => 'The code is off. Settings open without one.';

  @override
  String get codeSaveFailed =>
      'The code could not be saved. Nothing changed. Try again.';

  @override
  String get codeRemoveFailed =>
      'The code could not be turned off. It is still asked for. Try again.';

  @override
  String get codeNew => 'Enter a new code of four digits.';

  @override
  String get codeRepeat => 'Enter the same code again.';

  @override
  String get codeDifferent =>
      'The two codes were different. Enter a new code of four digits.';

  @override
  String get codeEnter => 'Enter the code to open settings.';

  @override
  String get codeWrong => 'That is not the code. Try again.';

  @override
  String codeDigits(int entered, int total) {
    return '$entered of $total digits entered';
  }

  @override
  String get codeDeleteDigit => 'Delete the last digit';

  @override
  String get codeForgotten => 'Forgot the code?';

  @override
  String codeForgottenBody(int seconds) {
    return 'Hold the button below for $seconds seconds. The code is then removed and settings open. Nothing else changes.';
  }

  @override
  String get codeHold => 'Hold to remove the code';

  @override
  String codeHoldLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: 'Keep holding. $seconds seconds left.',
      one: 'Keep holding. 1 second left.',
    );
    return '$_temp0';
  }

  @override
  String get settingsLook => 'Look, sound, and touch';

  @override
  String settingsValue(String name, String value) {
    return '$name: $value';
  }

  @override
  String get settingsStandard => 'Standard';

  @override
  String get settingsInLanguage => 'Show settings in English';

  @override
  String get lookTitle => 'Look';

  @override
  String get lookPreview =>
      'With the settings below, the board looks like this.';

  @override
  String get lookWordSize => 'Size of words';

  @override
  String get lookWordSizeHelp =>
      'The device’s own text size counts too. Words get smaller only where they would not fit.';

  @override
  String get lookPictureSize => 'Size of pictures';

  @override
  String get lookSizeSmall => 'Small';

  @override
  String get lookSizeStandard => 'Standard';

  @override
  String get lookSizeLarge => 'Large';

  @override
  String get lookSizeLargest => 'Largest';

  @override
  String get lookContent => 'What each choice shows';

  @override
  String get lookContentHelp =>
      'A choice without a picture always shows its words. Screen readers always read the words.';

  @override
  String get lookContentBoth => 'Pictures and words';

  @override
  String get lookContentPictures => 'Pictures only';

  @override
  String get lookContentWords => 'Words only';

  @override
  String get lookColors => 'Colors of choices';

  @override
  String get lookColorsHelp => 'Each choice has its own background color.';

  @override
  String get lookDark => 'Dark background';

  @override
  String get lookDarkHelp => 'The space around the choices is dark.';

  @override
  String get lookMessage => 'Show what was chosen';

  @override
  String get lookMessageHelp =>
      'A place on the board repeats the chosen picture and phrase. The choice itself is marked either way.';

  @override
  String get lookMotion => 'Less motion';

  @override
  String get lookMotionHelp =>
      'Changes appear at once, without moving. This is also used whenever the device asks for less motion.';

  @override
  String get touchTitle => 'Touch and timing';

  @override
  String get touchHold => 'Hold to choose';

  @override
  String get touchHoldHelp =>
      'Holding helps when a hand brushes the screen or rests on it for a moment. A touch shorter than the hold chooses nothing. The settings button takes one second longer than a choice. Only a finger has to hold. A screen reader, a keyboard, or an assistive switch still chooses at once.';

  @override
  String get touchHoldNone => 'Choose at once';

  @override
  String get touchHoldNoneHelp => 'The usual setting. A tap is enough.';

  @override
  String get touchHoldShort => 'Hold for 0.3 seconds';

  @override
  String get touchHoldMedium => 'Hold for 0.6 seconds';

  @override
  String get touchHoldLong => 'Hold for 1 second';

  @override
  String get touchHoldLongest => 'Hold for 2 seconds';

  @override
  String get touchRepeat => 'The same choice again';

  @override
  String get touchRepeatHelp =>
      'A choice made twice by accident can count only once. Another choice always works at once. Nothing is shown or said about a tap that does not count.';

  @override
  String get touchRepeatNone => 'Every tap counts';

  @override
  String get touchRepeatStandard => 'Counts after 0.6 seconds';

  @override
  String get touchRepeatStandardHelp =>
      'The usual setting. An accidental double tap counts once.';

  @override
  String get touchRepeatOne => 'Counts after 1 second';

  @override
  String get touchRepeatTwo => 'Counts after 2 seconds';

  @override
  String get touchRepeatFive => 'Counts after 5 seconds';

  @override
  String get soundTitle => 'Sound and vibration';

  @override
  String get soundSpeaks => 'Say phrases aloud';

  @override
  String get soundSpeaksHelp => 'The board shows what was chosen either way.';

  @override
  String get soundVolume => 'Volume';

  @override
  String get soundVolumeHelp =>
      'Full is as loud as the device is set. When the device’s own volume is all the way down, nothing is heard.';

  @override
  String soundSilentApple(String speaks) {
    return 'Phrases are heard even when this device is set to silent. To keep the board quiet, turn off “$speaks”.';
  }

  @override
  String get soundVolumeQuiet => 'Quiet';

  @override
  String get soundVolumeMedium => 'Medium';

  @override
  String get soundVolumeFull => 'Full';

  @override
  String get soundPace => 'Speaking speed';

  @override
  String get soundPaceHelp =>
      'A recording is always played at the speed it was recorded.';

  @override
  String get soundPaceSlower => 'Slower';

  @override
  String get soundPaceStandard => 'Standard';

  @override
  String get soundPaceFaster => 'Faster';

  @override
  String get soundTry => 'How it sounds';

  @override
  String soundTryHelp(String phrase) {
    return 'Says the first choice on the board: “$phrase”';
  }

  @override
  String get soundVibrates => 'Vibrate';

  @override
  String get soundVibratesHelp =>
      'One light buzz when something is chosen, if the device can vibrate and its own settings allow it.';

  @override
  String get languageTitle => 'Languages and voices';

  @override
  String get languageSettings => 'Settings language';

  @override
  String get languageSettingsHelp =>
      'Only for these pages. The board has its own languages.';

  @override
  String get languageDevice => 'Same as the device';

  @override
  String get languageShown => 'Shown on the board';

  @override
  String languageShownOn(String board) {
    return 'Shown on “$board”';
  }

  @override
  String get languageShownHelp =>
      'With two languages, the first one is larger.';

  @override
  String get languageSaid => 'Said aloud';

  @override
  String languageSaidOn(String board) {
    return 'Said aloud on “$board”';
  }

  @override
  String get languageSaidHelp =>
      'With two languages, a phrase is said in the first and then in the second.';

  @override
  String get languageOnlyEnglish => 'English';

  @override
  String get languageOnlyVietnamese => 'Vietnamese';

  @override
  String get languageEnglishFirst => 'English, then Vietnamese';

  @override
  String get languageVietnameseFirst => 'Vietnamese, then English';

  @override
  String get languageMissing => 'Choices with missing words';

  @override
  String get languageMissingHelp =>
      'A choice without words in one of these languages is shown and said in the language it has.';

  @override
  String get languageKnown =>
      'CareBridge can add words it already knows. The words that are there now do not change.';

  @override
  String languageAddKnown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add words for $count choices',
      one: 'Add words for 1 choice',
    );
    return '$_temp0';
  }

  @override
  String languageNotTranslated(int count, String editChoices) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count choices have words you wrote, which CareBridge does not translate. Add the missing ones under “$editChoices”.',
      one:
          '1 choice has words you wrote, which CareBridge does not translate. Add the missing ones under “$editChoices”.',
    );
    return '$_temp0';
  }

  @override
  String get languageSelf => 'The word for “I” in Vietnamese';

  @override
  String get languageSelfHelp =>
      'Vietnamese has many words for “I”. The right one depends on age and on who is listening, so CareBridge does not pick one. Without one, a phrase can sound blunt to older people. Only suggested phrases change. A phrase you wrote or recorded stays as it is.';

  @override
  String get languageSelfNone => 'Leave it out';

  @override
  String get voiceSection => 'Voices';

  @override
  String voiceFor(String language) {
    return 'Voice for $language';
  }

  @override
  String voiceHelp(String editChoices) {
    return 'The device does not say which regional accent a voice has, so choose one and listen to it. A recording of a familiar voice is another way. Add one under “$editChoices”.';
  }

  @override
  String get voiceUsual => 'The device’s usual voice';

  @override
  String get voiceReading => 'Looking for voices on this device.';

  @override
  String get voiceFailed =>
      'The voices on this device could not be read. Open this page again to try once more.';

  @override
  String voiceNone(String language) {
    return 'No $language voice was found on this device.';
  }

  @override
  String voiceAddAndroid(String language) {
    return 'To add one, open the device’s settings, search for “text-to-speech”, and add voice data for $language. Then come back here. The names differ a little between devices.';
  }

  @override
  String voiceAddApple(String language) {
    return 'To add one, open the device’s settings, then Accessibility, and look for the voices used to read aloud. Download one for $language, then come back here. The names differ a little between devices.';
  }

  @override
  String get voiceGone =>
      'Not on this device now. The usual voice is used instead.';

  @override
  String get voiceSample => 'Hello. This is how this voice sounds.';

  @override
  String choicesQuickFull(int count) {
    return 'There are $count quick answers, the most there can be. Move or delete one to make room.';
  }

  @override
  String choicesBoardFull(int count) {
    return 'This board holds at most $count choices in all. Delete one to make room.';
  }

  @override
  String get choicesAddReady => 'Add a ready-made choice';

  @override
  String choicesBoard(String name) {
    return 'Board: $name';
  }

  @override
  String get choicesNotInUse => 'This board is not in use now.';

  @override
  String choicesInFolder(String name) {
    return 'These choices open from “$name” on the board.';
  }

  @override
  String get choicesEmpty => 'There are no choices here yet.';

  @override
  String choicesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choices',
      one: '1 choice',
      zero: 'None yet',
    );
    return '$_temp0';
  }

  @override
  String choicesQuickHelp(int count) {
    return 'Up to $count choices, such as yes, no, stop, and help, that stay in the same place on every page.';
  }

  @override
  String choiceRowSilent(String label, String state, int position, int count) {
    return '$label. $state. Position $position of $count.';
  }

  @override
  String choiceHiddenInside(String name) {
    return 'Not on the board because “$name” is hidden';
  }

  @override
  String choicePlaceIn(String place, int position, int count, String state) {
    return '$place, position $position of $count. $state.';
  }

  @override
  String get choiceInside => 'Choices inside';

  @override
  String get choiceMovePlace => 'Move to another place';

  @override
  String get choiceFavorite => 'Favorite';

  @override
  String get choiceDelete => 'Delete';

  @override
  String choiceDeleteTitle(String name) {
    return 'Delete “$name”?';
  }

  @override
  String choiceDeleteInside(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The $count choices inside are deleted too.',
      one: 'The 1 choice inside is deleted too.',
    );
    return '$_temp0';
  }

  @override
  String get choiceDeleteBody =>
      'To keep it for later, hide it from the board instead. You can undo this.';

  @override
  String get choiceDeleteCancel => 'Keep it';

  @override
  String choiceDeleted(String name) {
    return '“$name” was deleted.';
  }

  @override
  String get choiceOnlyShown =>
      'This is the only choice shown on the main page, so it has to stay there.';

  @override
  String folderCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Folder with $count choices',
      one: 'Folder with 1 choice',
      zero: 'Empty folder',
    );
    return '$_temp0';
  }

  @override
  String get folderMissing => 'This folder is no longer on the board.';

  @override
  String get folderOpens => 'Folder: opens more choices';

  @override
  String get folderHelp => 'Choosing it opens a page with more choices.';

  @override
  String get folderNotEmpty =>
      'To turn this off, first move or delete the choices inside.';

  @override
  String get folderSpeaks => 'Also says its phrase';

  @override
  String folderSpeaksHelp(String phrase) {
    return 'When it opens, CareBridge also says: $phrase';
  }

  @override
  String get folderSilent => 'Says nothing when it opens.';

  @override
  String get favoritesTitle => 'Favorites';

  @override
  String get favoritesIntro =>
      'The favorites page shows these choices together, in this order. Where they are on the board does not change.';

  @override
  String get favoritePageOff =>
      'The favorites page is off. It can be turned on under Board layout in settings.';

  @override
  String get favoritesEmpty =>
      'There are no favorites yet. To add one, open a choice and turn on “Favorite”.';

  @override
  String get favoriteHelp =>
      'Also shown on the favorites page, unless it opens more choices.';

  @override
  String favoriteFull(int count) {
    return 'There are $count favorites, the most there can be.';
  }

  @override
  String get favoriteEarlier => 'Earlier';

  @override
  String get favoriteLater => 'Later';

  @override
  String favoriteMoveEarlier(String name) {
    return 'Move “$name” earlier';
  }

  @override
  String favoriteMoveLater(String name) {
    return 'Move “$name” later';
  }

  @override
  String favoriteMoved(String name, int position, int count) {
    return '“$name” is now number $position of $count.';
  }

  @override
  String get placeHome => 'Main page';

  @override
  String get placeQuickAnswers => 'Quick answers';

  @override
  String get placeOnFirst => 'On the main page';

  @override
  String get placeInQuick => 'In the quick answers';

  @override
  String placeInFolder(String name) {
    return 'In “$name”';
  }

  @override
  String placeIntro(String name) {
    return 'Choose where “$name” goes. It is added at the end there, and you can undo it.';
  }

  @override
  String get placeHint => 'move it here';

  @override
  String placeMoved(String where) {
    return 'Moved. $where.';
  }

  @override
  String get placeHere => 'It is here now';

  @override
  String placeFull(int count) {
    return 'Full: it holds at most $count choices.';
  }

  @override
  String get placeInsideItself => 'A folder cannot go inside itself.';

  @override
  String placeTooDeep(int count) {
    return 'There can be at most $count folders inside each other.';
  }

  @override
  String get placeNoFolders => 'A quick answer cannot open more choices.';

  @override
  String get readyTitle => 'Ready-made choices';

  @override
  String readyIntro(String place) {
    return 'Adding to: $place. Mark every choice you want, then add them all at once.';
  }

  @override
  String get readyTopics => 'Topics';

  @override
  String get readyBackToTopics => 'Back to topics';

  @override
  String get readyMarked => 'Marked';

  @override
  String get readyNotMarked => 'Not marked';

  @override
  String get readyMark => 'mark it';

  @override
  String get readyUnmark => 'take the mark off';

  @override
  String get readyAlreadyHere => 'Already on this board';

  @override
  String readyRoom(int count) {
    return 'There is room for $count.';
  }

  @override
  String readyTooMany(int extra, int room) {
    String _temp0 = intl.Intl.pluralLogic(
      room,
      locale: localeName,
      other: '$room fit',
      one: '1 fits',
    );
    return '$extra too many. Only $_temp0.';
  }

  @override
  String readyAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count choices',
      one: 'Add 1 choice',
      zero: 'Add choices',
    );
    return '$_temp0';
  }

  @override
  String readyAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choices were added at the end.',
      one: '1 choice was added at the end.',
    );
    return '$_temp0';
  }

  @override
  String get readyLeaveTitle => 'Leave without adding?';

  @override
  String readyLeaveBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count choices are marked but not added yet.',
      one: '1 choice is marked but not added yet.',
    );
    return '$_temp0';
  }

  @override
  String get readyLeaveCancel => 'Stay here';

  @override
  String get readyLeaveConfirm => 'Leave';

  @override
  String get readyAnswers => 'Answers and requests';

  @override
  String get readyNeeds => 'Everyday needs';

  @override
  String get readyFood => 'Food';

  @override
  String get readyDrinks => 'Drinks';

  @override
  String get readyActivities => 'Things to do';

  @override
  String get readyComfort => 'Comfort';

  @override
  String get readyFeelings => 'Feelings';

  @override
  String get readyPreferences => 'Likes and wishes';

  @override
  String get readyPeople => 'People';

  @override
  String get backupImportedWithoutChoices =>
      'Backup imported. High contrast is now as in the backup. Your choices stay the same.';

  @override
  String get backupUndoImport => 'Undo the import';

  @override
  String get backupImportUndone =>
      'Import undone. Your settings and choices are as they were before it.';

  @override
  String formUseSuggestion(String words) {
    return 'Use “$words”';
  }

  @override
  String get recordingStart => 'Record a familiar voice';

  @override
  String get recordingAgain => 'Record again';

  @override
  String get recordingHear => 'Hear the recording';

  @override
  String get recordingRemove => 'Use the device’s voice instead';

  @override
  String get recordingNeedsPhrase =>
      'First enter what CareBridge says. Then someone can record it.';

  @override
  String get recordingAbout =>
      'Someone familiar can say this, instead of the device’s voice.';

  @override
  String get recordingPrivate =>
      'Recordings are kept on this device, and in any backup you save.';

  @override
  String get recordingOpening => 'Getting the microphone ready.';

  @override
  String get recordingNow => 'Recording. Say the words now.';

  @override
  String get recordingKeeping => 'Keeping the recording.';

  @override
  String recordingTimeLeft(int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds left',
      one: '1 second left',
    );
    return '$_temp0';
  }

  @override
  String get recordingInUse =>
      'This recording is played instead of the device’s voice.';

  @override
  String get recordingMayNotMatch =>
      'The words have changed since this was recorded. It may no longer match them.';

  @override
  String get recordingWithoutWords =>
      'Without words, this recording is not kept.';

  @override
  String recordingReady(String button) {
    return 'The recording is ready. Press “$button” to keep it.';
  }

  @override
  String recordingReadyAtLimit(int seconds, String button) {
    return 'The $seconds seconds are over. Press “$button” to keep the recording.';
  }

  @override
  String get recordingInterrupted =>
      'Recording stopped early, so it was not kept.';

  @override
  String get recordingNotAllowed =>
      'Allow the microphone for CareBridge in this device’s settings.';

  @override
  String get recordingFailed => 'The microphone could not be used. Try again.';

  @override
  String get recordingEmpty => 'Nothing was recorded. Try again.';

  @override
  String get recordingNotStored =>
      'The recording could not be kept. Try again.';

  @override
  String get recordingRemoveTitle => 'Use the device’s voice?';

  @override
  String recordingRemoveBody(String phrase) {
    return 'The recording of “$phrase” is removed when this choice is saved.';
  }

  @override
  String get recordingRemoveCancel => 'Keep it';

  @override
  String get recordingRemoveConfirm => 'Remove it';

  @override
  String recordingRemoved(String button) {
    return 'The device’s voice is used again. Press “$button” to keep it so.';
  }

  @override
  String get pictureHelp => 'It is shown with the words.';

  @override
  String get pictureKindDrawn => 'Drawn picture';

  @override
  String get pictureKindPhoto => 'Photograph';

  @override
  String get pictureKindSymbol => 'Emoji or letter';

  @override
  String get pictureKindNone => 'No picture';

  @override
  String get pictureGoTo => 'Go to';

  @override
  String get pictureGroupFood => 'Food';

  @override
  String get pictureGroupHome => 'Home';

  @override
  String get pictureGroupOutside => 'Outside';

  @override
  String get pictureGroupPlay => 'Play';

  @override
  String get pictureGroupPeople => 'People';

  @override
  String get pictureGroupSigns => 'Signs';

  @override
  String get pictureSymbol => 'One emoji or one letter';

  @override
  String get pictureSymbolHelp =>
      'For example 🙂 or A. Another one replaces it.';

  @override
  String get pictureNoneHelp =>
      'The button shows only the words, and shows them larger.';

  @override
  String get photoTake => 'Take a photo';

  @override
  String get photoChoose => 'Choose a photo';

  @override
  String get photoPrivate =>
      'The photograph is kept on this device, and in any backup you save.';

  @override
  String get photoPreparing => 'Getting the photograph ready.';

  @override
  String get photoFills => 'Fill the space';

  @override
  String get photoWhole => 'Whole photo';

  @override
  String photoReady(String button) {
    return 'The photograph is ready. Press “$button” to keep it.';
  }

  @override
  String get photoNotReady =>
      'The photograph is not ready yet. Try again soon.';

  @override
  String get photoNotAllowed =>
      'Allow the camera for CareBridge in this device’s settings.';

  @override
  String get photoFailed =>
      'This photograph could not be used. Try another one.';

  @override
  String get photoNotStored => 'The photograph could not be kept. Try again.';

  @override
  String choicesRecovered(String page) {
    return 'The saved boards could not be read, so the newest earlier version is used. Others are under “$page”.';
  }

  @override
  String get importBoardsTitle => 'Replace boards and settings?';

  @override
  String get importBoardsBody =>
      'What is in CareBridge now will be replaced by what is in this backup.';

  @override
  String get editIdle => 'Changes are saved at once.';

  @override
  String get settingsNotSaved =>
      'A setting could not be saved. It will be lost when CareBridge closes. Try again.';

  @override
  String get boardFirstName => 'My choices';
}
