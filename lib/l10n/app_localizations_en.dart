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
      'Save these settings and the choices on the board to a file you keep, or replace them from a CareBridge backup file.';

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
      'The backup could not be applied. Your previous settings are kept.';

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
      'The settings on this device will be replaced by the ones in this backup.';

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
  String get importCancel => 'Keep current settings';

  @override
  String get importConfirm => 'Replace settings';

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
    return 'The board already has the most choices it can hold ($count). Nothing changed.';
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
    return 'Food, Drink, Drive, Help, Rest, and Finished come back with their original words, pictures, and order. $_temp0 you made are removed. Export a backup first to keep them.';
  }

  @override
  String get restoreCancel => 'Keep my choices';

  @override
  String get restoreConfirm => 'Restore original';

  @override
  String get choicesIntro =>
      'Choose a choice to change its words, picture, place, or whether it is shown. Changes are saved at once.';

  @override
  String get choicesLoadProblem =>
      'Saved choices could not be read, so the original choices are shown. Changing a choice replaces what was saved.';

  @override
  String get choicesAdd => 'Add a choice';

  @override
  String choicesFull(int count) {
    return 'The board holds at most $count choices. Hide a choice or restore the original six to make room.';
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
  String get formNoPicture => 'Choose a picture.';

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
  String get importAllSettings =>
      'The look, touch, sound, and language settings are replaced too.';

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
    return 'Photographs in this backup: $photos. Recordings: $recordings.';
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
  String get boardMainPage => 'Main page';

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
}
