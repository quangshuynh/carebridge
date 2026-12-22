// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('vi'),
  ];

  /// On the board before anything is chosen. Shown in the board's language.
  ///
  /// In en, this message translates to:
  /// **'Choose what you want to say'**
  String get boardIdle;

  /// Read by a screen reader after a choice's label. In the board's language.
  ///
  /// In en, this message translates to:
  /// **'Says: {phrase}'**
  String boardSays(String phrase);

  /// Read by a screen reader when something is chosen. In the board's language.
  ///
  /// In en, this message translates to:
  /// **'Selected. {phrase}'**
  String boardSelected(String phrase);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Completes "double tap and hold to ...".
  ///
  /// In en, this message translates to:
  /// **'open settings'**
  String get settingsOpenHint;

  /// No description provided for @backToBoard.
  ///
  /// In en, this message translates to:
  /// **'Back to board'**
  String get backToBoard;

  /// No description provided for @highContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get highContrast;

  /// No description provided for @stateOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get stateOn;

  /// No description provided for @stateOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get stateOff;

  /// No description provided for @systemHighContrastNote.
  ///
  /// In en, this message translates to:
  /// **'High contrast is also on while the device asks for more contrast.'**
  String get systemHighContrastNote;

  /// No description provided for @choicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choices'**
  String get choicesTitle;

  /// No description provided for @settingsChoicesBody.
  ///
  /// In en, this message translates to:
  /// **'Add choices, change their words, pictures, and order, or hide them from the board.'**
  String get settingsChoicesBody;

  /// No description provided for @editChoices.
  ///
  /// In en, this message translates to:
  /// **'Edit choices'**
  String get editChoices;

  /// No description provided for @backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// No description provided for @backupBody.
  ///
  /// In en, this message translates to:
  /// **'Save these settings and the choices on the board to a file you keep, or replace them from a CareBridge backup file.'**
  String get backupBody;

  /// No description provided for @backupExport.
  ///
  /// In en, this message translates to:
  /// **'Export board backup'**
  String get backupExport;

  /// No description provided for @backupImport.
  ///
  /// In en, this message translates to:
  /// **'Import board backup'**
  String get backupImport;

  /// No description provided for @backupExported.
  ///
  /// In en, this message translates to:
  /// **'Backup saved. Your settings are unchanged.'**
  String get backupExported;

  /// No description provided for @backupExportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Export cancelled. No file was saved.'**
  String get backupExportCancelled;

  /// No description provided for @backupExportFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be saved there. Try another place. Your settings are unchanged.'**
  String get backupExportFailed;

  /// No description provided for @backupImported.
  ///
  /// In en, this message translates to:
  /// **'Backup imported. Your settings and choices were replaced.'**
  String get backupImported;

  /// No description provided for @backupImportCancelled.
  ///
  /// In en, this message translates to:
  /// **'Import cancelled. Nothing was changed.'**
  String get backupImportCancelled;

  /// No description provided for @backupImportUnreadable.
  ///
  /// In en, this message translates to:
  /// **'That file could not be opened. Nothing was changed.'**
  String get backupImportUnreadable;

  /// No description provided for @backupImportFailed.
  ///
  /// In en, this message translates to:
  /// **'The backup could not be applied. Your previous settings are kept.'**
  String get backupImportFailed;

  /// No description provided for @backupTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is too large to be a CareBridge backup. Nothing was changed.'**
  String get backupTooLarge;

  /// No description provided for @backupNewerVersion.
  ///
  /// In en, this message translates to:
  /// **'That backup is from a newer version of CareBridge. Update CareBridge, then try again. Nothing was changed.'**
  String get backupNewerVersion;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'That backup is damaged or has settings CareBridge does not support. Nothing was changed.'**
  String get backupDamaged;

  /// No description provided for @backupNotBackup.
  ///
  /// In en, this message translates to:
  /// **'That file is not a CareBridge backup. Nothing was changed.'**
  String get backupNotBackup;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace current settings?'**
  String get importTitle;

  /// No description provided for @importBody.
  ///
  /// In en, this message translates to:
  /// **'The settings on this device will be replaced by the ones in this backup.'**
  String get importBody;

  /// {now} and {after} are "On" or "Off".
  ///
  /// In en, this message translates to:
  /// **'High contrast: {now} now, {after} after import.'**
  String importHighContrast(String now, String after);

  /// No description provided for @importChoicesAfter.
  ///
  /// In en, this message translates to:
  /// **'Choices after import: {choices}.'**
  String importChoicesAfter(String choices);

  /// No description provided for @importChoicesNow.
  ///
  /// In en, this message translates to:
  /// **'They replace the choices on the board now: {choices}.'**
  String importChoicesNow(String choices);

  /// No description provided for @importNoChoices.
  ///
  /// In en, this message translates to:
  /// **'This older backup has no choices, so the choices on the board stay the same.'**
  String get importNoChoices;

  /// After a list of choices that are shown.
  ///
  /// In en, this message translates to:
  /// **'({count} hidden)'**
  String importHidden(int count);

  /// No description provided for @importCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep current settings'**
  String get importCancel;

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace settings'**
  String get importConfirm;

  /// No description provided for @editSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. The board shows this change.'**
  String get editSaved;

  /// No description provided for @editSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'This change could not be saved. Nothing changed. Try again.'**
  String get editSaveFailed;

  /// No description provided for @editNoneVisible.
  ///
  /// In en, this message translates to:
  /// **'At least one choice must stay on the board. Nothing changed.'**
  String get editNoneVisible;

  /// No description provided for @editTooMany.
  ///
  /// In en, this message translates to:
  /// **'The board already has the most choices it can hold ({count}). Nothing changed.'**
  String editTooMany(int count);

  /// No description provided for @editUnknownChoice.
  ///
  /// In en, this message translates to:
  /// **'That choice is no longer on the board. Nothing changed.'**
  String get editUnknownChoice;

  /// No description provided for @editNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'That change is not allowed. Nothing changed.'**
  String get editNotAllowed;

  /// No description provided for @restoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore the original six choices?'**
  String get restoreTitle;

  /// No description provided for @restoreBody.
  ///
  /// In en, this message translates to:
  /// **'Food, Drink, Drive, Help, Rest, and Finished come back with their original words, pictures, and order. {added, plural, =0{Changes} =1{The 1 added choice and changes} other{The {added} added choices and changes}} you made are removed. Export a backup first to keep them.'**
  String restoreBody(int added);

  /// No description provided for @restoreCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep my choices'**
  String get restoreCancel;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore original'**
  String get restoreConfirm;

  /// No description provided for @choicesIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose a choice to change its words, picture, place, or whether it is shown. Changes are saved at once.'**
  String get choicesIntro;

  /// No description provided for @choicesLoadProblem.
  ///
  /// In en, this message translates to:
  /// **'Saved choices could not be read, so the original choices are shown. Changing a choice replaces what was saved.'**
  String get choicesLoadProblem;

  /// No description provided for @choicesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get choicesAdd;

  /// No description provided for @choicesFull.
  ///
  /// In en, this message translates to:
  /// **'The board holds at most {count} choices. Hide a choice or restore the original six to make room.'**
  String choicesFull(int count);

  /// No description provided for @choicesRestoreOriginal.
  ///
  /// In en, this message translates to:
  /// **'Restore original six choices'**
  String get choicesRestoreOriginal;

  /// Read by a screen reader for one choice in the list. {phrase} ends its own sentence.
  ///
  /// In en, this message translates to:
  /// **'{label}. Says: {phrase} {state}. Position {position} of {count}.'**
  String choiceRow(
    String label,
    String phrase,
    String state,
    int position,
    int count,
  );

  /// Completes "double tap to ...".
  ///
  /// In en, this message translates to:
  /// **'change this choice'**
  String get choiceRowHint;

  /// No description provided for @choiceShown.
  ///
  /// In en, this message translates to:
  /// **'On the board'**
  String get choiceShown;

  /// No description provided for @choiceHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden from the board'**
  String get choiceHidden;

  /// No description provided for @choiceHiddenBadge.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get choiceHiddenBadge;

  /// No description provided for @choiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Choice'**
  String get choiceTitle;

  /// No description provided for @choiceMissing.
  ///
  /// In en, this message translates to:
  /// **'This choice is no longer on the board.'**
  String get choiceMissing;

  /// No description provided for @choicePlace.
  ///
  /// In en, this message translates to:
  /// **'Position {position} of {count}. {state}.'**
  String choicePlace(int position, int count, String state);

  /// {state} says where the choice is now.
  ///
  /// In en, this message translates to:
  /// **'Saved. {state}'**
  String editSavedAs(String state);

  /// No description provided for @choiceSays.
  ///
  /// In en, this message translates to:
  /// **'Says: {phrase}'**
  String choiceSays(String phrase);

  /// No description provided for @choiceEdit.
  ///
  /// In en, this message translates to:
  /// **'Change words or picture'**
  String get choiceEdit;

  /// No description provided for @choiceMoveEarlier.
  ///
  /// In en, this message translates to:
  /// **'Move earlier'**
  String get choiceMoveEarlier;

  /// No description provided for @choiceMoveLater.
  ///
  /// In en, this message translates to:
  /// **'Move later'**
  String get choiceMoveLater;

  /// No description provided for @choiceHide.
  ///
  /// In en, this message translates to:
  /// **'Hide from board'**
  String get choiceHide;

  /// No description provided for @choiceShow.
  ///
  /// In en, this message translates to:
  /// **'Show on board'**
  String get choiceShow;

  /// No description provided for @formNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New choice'**
  String get formNewTitle;

  /// No description provided for @formEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Change choice'**
  String get formEditTitle;

  /// No description provided for @formLabel.
  ///
  /// In en, this message translates to:
  /// **'Words on the button'**
  String get formLabel;

  /// No description provided for @formPhrase.
  ///
  /// In en, this message translates to:
  /// **'What CareBridge says'**
  String get formPhrase;

  /// No description provided for @formPhraseHelp.
  ///
  /// In en, this message translates to:
  /// **'Spoken exactly as written.'**
  String get formPhraseHelp;

  /// No description provided for @formPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture'**
  String get formPicture;

  /// No description provided for @formColor.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get formColor;

  /// No description provided for @formPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture below'**
  String get formPreviewEmpty;

  /// No description provided for @formAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to board'**
  String get formAdd;

  /// No description provided for @formSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get formSave;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @formBlankLabel.
  ///
  /// In en, this message translates to:
  /// **'Enter the words for the button.'**
  String get formBlankLabel;

  /// No description provided for @formBlankPhrase.
  ///
  /// In en, this message translates to:
  /// **'Enter what CareBridge should say.'**
  String get formBlankPhrase;

  /// No description provided for @formTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use {count} characters or fewer.'**
  String formTooLong(int count);

  /// No description provided for @formInvalidText.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers, and punctuation only.'**
  String get formInvalidText;

  /// No description provided for @formNoPicture.
  ///
  /// In en, this message translates to:
  /// **'Choose a picture.'**
  String get formNoPicture;

  /// No description provided for @formAttention.
  ///
  /// In en, this message translates to:
  /// **'Some details need attention. See the messages above.'**
  String get formAttention;

  /// No description provided for @formStillSaving.
  ///
  /// In en, this message translates to:
  /// **'Another change is still saving. Try again.'**
  String get formStillSaving;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'The changes on this page will be lost.'**
  String get discardBody;

  /// No description provided for @discardCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get discardCancel;

  /// No description provided for @discardConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave without saving'**
  String get discardConfirm;

  /// No description provided for @backupExportTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The photographs and recordings are too large for one backup. Remove some, then try again. Your settings are unchanged.'**
  String get backupExportTooLarge;

  /// Added after "Backup saved. Your settings are unchanged."
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 photograph or recording is no longer on this device, so it is not in the backup.} other{{count} photographs or recordings are no longer on this device, so they are not in the backup.}}'**
  String backupLeftOut(int count);

  /// No description provided for @importAllSettings.
  ///
  /// In en, this message translates to:
  /// **'The look, touch, sound, and language settings are replaced too.'**
  String get importAllSettings;

  /// No description provided for @importBoardsAfter.
  ///
  /// In en, this message translates to:
  /// **'Boards after import: {boards}.'**
  String importBoardsAfter(String boards);

  /// No description provided for @importBoardsNow.
  ///
  /// In en, this message translates to:
  /// **'They replace the boards here now: {boards}.'**
  String importBoardsNow(String boards);

  /// One board in a list, with how many choices it has.
  ///
  /// In en, this message translates to:
  /// **'{name} ({count, plural, =1{1 choice} other{{count} choices}})'**
  String importBoard(String name, int count);

  /// No description provided for @importMedia.
  ///
  /// In en, this message translates to:
  /// **'Photographs in this backup: {photos}. Recordings: {recordings}.'**
  String importMedia(int photos, int recordings);

  /// No description provided for @editUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get editUndo;

  /// No description provided for @editRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get editRedo;

  /// No description provided for @editUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone. The last change was taken back.'**
  String get editUndone;

  /// No description provided for @editRedone.
  ///
  /// In en, this message translates to:
  /// **'The change was made again.'**
  String get editRedone;

  /// No description provided for @editRestored.
  ///
  /// In en, this message translates to:
  /// **'The earlier version is back. You can still undo this.'**
  String get editRestored;

  /// No description provided for @editStartedOver.
  ///
  /// In en, this message translates to:
  /// **'The board is back to the original choices. You can still undo this.'**
  String get editStartedOver;

  /// A button that says a phrase aloud so the caregiver can check it.
  ///
  /// In en, this message translates to:
  /// **'Hear it'**
  String get previewHear;

  /// No description provided for @previewStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get previewStop;

  /// No description provided for @previewNoVoice.
  ///
  /// In en, this message translates to:
  /// **'This device has no voice for {language}. You can add one in the device’s settings.'**
  String previewNoVoice(String language);

  /// No description provided for @previewFailed.
  ///
  /// In en, this message translates to:
  /// **'This device could not say it. Try again.'**
  String get previewFailed;

  /// The name of a language inside a sentence.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get languageVietnamese;

  /// Read by a screen reader after the label of a folder. In the board's language.
  ///
  /// In en, this message translates to:
  /// **'Opens more choices.'**
  String get boardOpensMore;

  /// Goes to the page before. In the board's language, like all of these.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get boardBack;

  /// The name of the board's first page.
  ///
  /// In en, this message translates to:
  /// **'Main page'**
  String get boardMainPage;

  /// No description provided for @boardFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get boardFavorites;

  /// No description provided for @boardRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get boardRecent;

  /// Takes back what was chosen, so that nothing is chosen.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get boardClear;

  /// Turns to the choices before these.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get boardPrevious;

  /// Turns to more choices.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get boardNext;

  /// Read by a screen reader when a page has more choices than fit at once.
  ///
  /// In en, this message translates to:
  /// **'Page {number} of {count}'**
  String boardPart(int number, int count);

  /// Stops the voice saying a phrase.
  ///
  /// In en, this message translates to:
  /// **'Stop speaking'**
  String get boardStop;

  /// On a page without any choices.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get boardNothingHere;

  /// No description provided for @boardNoFavorites.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get boardNoFavorites;

  /// No description provided for @boardNoRecent.
  ///
  /// In en, this message translates to:
  /// **'Nothing chosen yet'**
  String get boardNoRecent;

  /// Opens a board as the communicator sees it, to try it out.
  ///
  /// In en, this message translates to:
  /// **'Try the board'**
  String get previewTry;

  /// Read by a screen reader when the board opens to try it out.
  ///
  /// In en, this message translates to:
  /// **'Trying the board. Nothing chosen here is remembered.'**
  String get previewTitle;

  /// No description provided for @previewClose.
  ///
  /// In en, this message translates to:
  /// **'Back to settings'**
  String get previewClose;

  /// Read by a screen reader for a small picture of the board.
  ///
  /// In en, this message translates to:
  /// **'How the board looks on this device'**
  String get previewPicture;

  /// No description provided for @touchTry.
  ///
  /// In en, this message translates to:
  /// **'Try it here'**
  String get touchTry;

  /// Below the heading "Try it here", above one choice that can be tapped.
  ///
  /// In en, this message translates to:
  /// **'This choice follows the settings above. It says nothing, and nothing is remembered.'**
  String get touchTryHelp;

  /// How often the choice above was chosen while trying it out.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Not chosen yet} =1{Chosen once} other{Chosen {count} times}}'**
  String touchTried(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
