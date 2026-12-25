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
  /// **'Save your boards and settings to a file you keep, or replace them from a CareBridge backup file. The boards are never part of the device’s own cloud backup, so save a new file after bigger changes.'**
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
  /// **'What is in the backup could not be saved on this device. Nothing was changed. Try again.'**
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
  /// **'The settings in CareBridge will be replaced by the ones in this backup.'**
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
  /// **'Keep what is here now'**
  String get importCancel;

  /// No description provided for @importConfirm.
  ///
  /// In en, this message translates to:
  /// **'Use the backup'**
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
  /// **'This page already has the most choices it can hold ({count}). Nothing changed.'**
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
  /// **'Food, Drink, Drive, Help, Rest, and Finished come back with their original words, pictures, and order. {added, plural, =0{Changes} =1{The 1 added choice and changes} other{The {added} added choices and changes}} you made are removed, also in folders, quick answers, and favorites. You can undo this.'**
  String restoreBody(int added);

  /// No description provided for @restoreCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep the choices here now'**
  String get restoreCancel;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore original'**
  String get restoreConfirm;

  /// No description provided for @choicesIntro.
  ///
  /// In en, this message translates to:
  /// **'Tap a choice to change its words, picture, or place, or to hide or show it.'**
  String get choicesIntro;

  /// Shown when neither the saved boards nor an earlier version could be read.
  ///
  /// In en, this message translates to:
  /// **'The saved boards could not be read, so the original choices are shown. If you have a backup, you can import it in settings.'**
  String get choicesLoadProblem;

  /// No description provided for @choicesAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a choice'**
  String get choicesAdd;

  /// Under the buttons that add a choice to the first page or a folder, when they are off.
  ///
  /// In en, this message translates to:
  /// **'This page holds at most {count} choices, hidden ones included. Move or delete one to make room.'**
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
  /// **'Choose a picture, or “No picture”.'**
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
  /// **'Photographs: {photos}. Recordings: {recordings}.'**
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

  /// No description provided for @boardListTitle.
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get boardListTitle;

  /// The value of the link to the boards in settings.
  ///
  /// In en, this message translates to:
  /// **'In use: {name}. {count, plural, =1{1 board} other{{count} boards}}.'**
  String boardListValue(String name, int count);

  /// No description provided for @boardListIntro.
  ///
  /// In en, this message translates to:
  /// **'A board is a complete set of choices with its own languages and layout. You can keep several, for example one for home and one for school. Only one is in use, and you can change it only here.'**
  String get boardListIntro;

  /// No description provided for @boardChoiceCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No choices yet} =1{1 choice} other{{count} choices}}'**
  String boardChoiceCount(int count);

  /// Marks the one board the communicator sees.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get boardInUse;

  /// No description provided for @boardAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a board'**
  String get boardAdd;

  /// No description provided for @boardLimit.
  ///
  /// In en, this message translates to:
  /// **'CareBridge keeps at most {count} boards. Delete one to add another.'**
  String boardLimit(int count);

  /// No description provided for @boardAdded.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was added. It is not in use yet.'**
  String boardAdded(String name);

  /// No description provided for @boardDeleted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was deleted.'**
  String boardDeleted(String name);

  /// No description provided for @boardTitle.
  ///
  /// In en, this message translates to:
  /// **'Board'**
  String get boardTitle;

  /// No description provided for @boardUse.
  ///
  /// In en, this message translates to:
  /// **'Use this board'**
  String get boardUse;

  /// No description provided for @boardNotUsable.
  ///
  /// In en, this message translates to:
  /// **'This board cannot be used yet, because its main page has nothing to choose. Add or show a choice there first.'**
  String get boardNotUsable;

  /// No description provided for @boardNowInUse.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is in use now.'**
  String boardNowInUse(String name);

  /// No description provided for @boardRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get boardRename;

  /// No description provided for @boardCopy.
  ///
  /// In en, this message translates to:
  /// **'Make a copy'**
  String get boardCopy;

  /// The name of a copy of a board.
  ///
  /// In en, this message translates to:
  /// **'{name} (copy)'**
  String boardCopyName(String name);

  /// No description provided for @boardDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this board'**
  String get boardDelete;

  /// No description provided for @boardDeleteInUse.
  ///
  /// In en, this message translates to:
  /// **'The board in use cannot be deleted. Use another board first.'**
  String get boardDeleteInUse;

  /// No description provided for @boardDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this board?'**
  String get boardDeleteTitle;

  /// No description provided for @boardDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is deleted{count, plural, =0{. It has no choices} =1{ with its 1 choice} other{ with its {count} choices}}. Other boards stay as they are. You can undo this.'**
  String boardDeleteBody(String name, int count);

  /// No description provided for @boardDeleteCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep this board'**
  String get boardDeleteCancel;

  /// No description provided for @boardDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete board'**
  String get boardDeleteConfirm;

  /// No description provided for @boardGone.
  ///
  /// In en, this message translates to:
  /// **'This board is no longer here.'**
  String get boardGone;

  /// After a change to a board other than the one in use.
  ///
  /// In en, this message translates to:
  /// **'Saved. The change shows once this board is in use.'**
  String get boardSavedNotInUse;

  /// No description provided for @boardNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New board'**
  String get boardNewTitle;

  /// No description provided for @boardStartFrom.
  ///
  /// In en, this message translates to:
  /// **'Start from'**
  String get boardStartFrom;

  /// No description provided for @boardNewNote.
  ///
  /// In en, this message translates to:
  /// **'The new board has the same languages as the board in use. Adding it does not change which board is in use.'**
  String get boardNewNote;

  /// No description provided for @boardStartOriginal.
  ///
  /// In en, this message translates to:
  /// **'Original choices'**
  String get boardStartOriginal;

  /// No description provided for @boardStartOriginalHelp.
  ///
  /// In en, this message translates to:
  /// **'The six choices CareBridge starts with.'**
  String get boardStartOriginalHelp;

  /// No description provided for @boardStartEveryday.
  ///
  /// In en, this message translates to:
  /// **'Everyday'**
  String get boardStartEveryday;

  /// No description provided for @boardStartEverydayHelp.
  ///
  /// In en, this message translates to:
  /// **'Quick answers, words used often, and folders such as food, things to do, and feelings.'**
  String get boardStartEverydayHelp;

  /// No description provided for @boardStartFour.
  ///
  /// In en, this message translates to:
  /// **'Four large choices'**
  String get boardStartFour;

  /// No description provided for @boardStartFourHelp.
  ///
  /// In en, this message translates to:
  /// **'More, Finished, Help, and Stop.'**
  String get boardStartFourHelp;

  /// No description provided for @boardStartYesNo.
  ///
  /// In en, this message translates to:
  /// **'Yes and no'**
  String get boardStartYesNo;

  /// No description provided for @boardStartYesNoHelp.
  ///
  /// In en, this message translates to:
  /// **'Two choices, as large as the screen allows.'**
  String get boardStartYesNoHelp;

  /// No description provided for @boardStartEmpty.
  ///
  /// In en, this message translates to:
  /// **'Empty board'**
  String get boardStartEmpty;

  /// No description provided for @boardStartEmptyHelp.
  ///
  /// In en, this message translates to:
  /// **'No choices yet. Add some before using it.'**
  String get boardStartEmptyHelp;

  /// No description provided for @boardAddThis.
  ///
  /// In en, this message translates to:
  /// **'Add this board'**
  String get boardAddThis;

  /// No description provided for @boardName.
  ///
  /// In en, this message translates to:
  /// **'Name of the board'**
  String get boardName;

  /// No description provided for @boardNameHelp.
  ///
  /// In en, this message translates to:
  /// **'Only shown in settings, never on the board.'**
  String get boardNameHelp;

  /// No description provided for @boardNameBlank.
  ///
  /// In en, this message translates to:
  /// **'Enter a name for the board.'**
  String get boardNameBlank;

  /// No description provided for @boardRenamed.
  ///
  /// In en, this message translates to:
  /// **'This board is now called “{name}”.'**
  String boardRenamed(String name);

  /// No description provided for @layoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Board layout'**
  String get layoutTitle;

  /// At the top of the page when there are several boards.
  ///
  /// In en, this message translates to:
  /// **'Board: {name}'**
  String layoutOf(String name);

  /// No description provided for @layoutPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Choices on one page'**
  String get layoutPageTitle;

  /// No description provided for @layoutPageHelp.
  ///
  /// In en, this message translates to:
  /// **'“All at once” shows every choice, as large as they fit. With a number, each choice keeps its place when others are added after it. Either way, choices that do not fit go to the next pages.'**
  String get layoutPageHelp;

  /// No description provided for @layoutAllAtOnce.
  ///
  /// In en, this message translates to:
  /// **'All at once'**
  String get layoutAllAtOnce;

  /// The value of the link to the board layout.
  ///
  /// In en, this message translates to:
  /// **'{count} on one page'**
  String layoutOnOnePage(int count);

  /// No description provided for @layoutKeepPlaces.
  ///
  /// In en, this message translates to:
  /// **'Keep places'**
  String get layoutKeepPlaces;

  /// No description provided for @layoutKeepPlacesHelp.
  ///
  /// In en, this message translates to:
  /// **'A hidden choice leaves its place empty, so the others do not move.'**
  String get layoutKeepPlacesHelp;

  /// No description provided for @layoutButtonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Buttons on the board'**
  String get layoutButtonsTitle;

  /// No description provided for @layoutFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get layoutFavorites;

  /// No description provided for @layoutFavoritesHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens a page with the choices marked as favorites.'**
  String get layoutFavoritesHelp;

  /// No description provided for @layoutRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get layoutRecent;

  /// No description provided for @layoutRecentHelp.
  ///
  /// In en, this message translates to:
  /// **'Opens a page with the last choices made. They are kept only on this device, and turning this off forgets them.'**
  String get layoutRecentHelp;

  /// No description provided for @layoutClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get layoutClear;

  /// No description provided for @layoutClearHelp.
  ///
  /// In en, this message translates to:
  /// **'Takes the message back, so nothing stays chosen and speaking stops.'**
  String get layoutClearHelp;

  /// No description provided for @resetSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect and start over'**
  String get resetSectionTitle;

  /// No description provided for @resetSectionHelp.
  ///
  /// In en, this message translates to:
  /// **'Bring back earlier boards, ask for a code before settings open, or start over.'**
  String get resetSectionHelp;

  /// No description provided for @versionListTitle.
  ///
  /// In en, this message translates to:
  /// **'Earlier versions'**
  String get versionListTitle;

  /// No description provided for @versionIntro.
  ///
  /// In en, this message translates to:
  /// **'Each time settings are opened, CareBridge keeps the boards as they were before the first change. It also keeps them before a backup is imported, an earlier version is brought back, or the boards start over. The last {count} versions are kept.'**
  String versionIntro(int count);

  /// No description provided for @versionReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the earlier versions.'**
  String get versionReading;

  /// No description provided for @versionNone.
  ///
  /// In en, this message translates to:
  /// **'There is no earlier version yet.'**
  String get versionNone;

  /// No description provided for @versionReadFailed.
  ///
  /// In en, this message translates to:
  /// **'The earlier versions could not be read. The boards here now are not affected.'**
  String get versionReadFailed;

  /// No description provided for @versionTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get versionTryAgain;

  /// No description provided for @versionTime.
  ///
  /// In en, this message translates to:
  /// **'{date} at {time}'**
  String versionTime(String date, String time);

  /// Why an earlier version was kept.
  ///
  /// In en, this message translates to:
  /// **'Before changes in settings'**
  String get versionReasonChanges;

  /// No description provided for @versionReasonImport.
  ///
  /// In en, this message translates to:
  /// **'Before a backup was imported'**
  String get versionReasonImport;

  /// No description provided for @versionReasonRestore.
  ///
  /// In en, this message translates to:
  /// **'Before an earlier version was brought back'**
  String get versionReasonRestore;

  /// No description provided for @versionReasonReset.
  ///
  /// In en, this message translates to:
  /// **'Before starting over'**
  String get versionReasonReset;

  /// No description provided for @versionTitle.
  ///
  /// In en, this message translates to:
  /// **'Earlier version'**
  String get versionTitle;

  /// No description provided for @versionComesBack.
  ///
  /// In en, this message translates to:
  /// **'What comes back'**
  String get versionComesBack;

  /// No description provided for @versionReplaces.
  ///
  /// In en, this message translates to:
  /// **'What it replaces'**
  String get versionReplaces;

  /// No description provided for @versionOnlyBoards.
  ///
  /// In en, this message translates to:
  /// **'Only boards come back. All other settings stay as they are now.'**
  String get versionOnlyBoards;

  /// No description provided for @versionSame.
  ///
  /// In en, this message translates to:
  /// **'The boards here now are the same as this version, so there is nothing to bring back.'**
  String get versionSame;

  /// No description provided for @versionBringBack.
  ///
  /// In en, this message translates to:
  /// **'Bring this back'**
  String get versionBringBack;

  /// No description provided for @versionConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring this version back?'**
  String get versionConfirmTitle;

  /// No description provided for @versionConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It replaces the boards here now. They are kept as an earlier version, and you can undo this.'**
  String get versionConfirmBody;

  /// The safe answer before earlier or standard settings replace the present ones.
  ///
  /// In en, this message translates to:
  /// **'Keep as it is'**
  String get resetCancel;

  /// No description provided for @versionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Bring back'**
  String get versionConfirm;

  /// No description provided for @resetTitle.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get resetTitle;

  /// No description provided for @resetIntro.
  ///
  /// In en, this message translates to:
  /// **'There are three ways to start over. Each changes only what it says, and asks first.'**
  String get resetIntro;

  /// No description provided for @resetBoardsTitle.
  ///
  /// In en, this message translates to:
  /// **'Boards'**
  String get resetBoardsTitle;

  /// No description provided for @resetBoardsHelp.
  ///
  /// In en, this message translates to:
  /// **'Replaces every board with the one CareBridge starts with: the original six choices, in English. All other settings stay as they are. The boards here now are kept as an earlier version.'**
  String get resetBoardsHelp;

  /// No description provided for @resetBoards.
  ///
  /// In en, this message translates to:
  /// **'Bring back the original choices'**
  String get resetBoards;

  /// No description provided for @resetBoardsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring back the original choices?'**
  String get resetBoardsConfirmTitle;

  /// {boards} is a list of boards.
  ///
  /// In en, this message translates to:
  /// **'These boards are replaced: {boards}. They are kept as an earlier version, and you can undo this.'**
  String resetBoardsConfirmBody(String boards);

  /// No description provided for @resetBoardsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Replace the boards'**
  String get resetBoardsConfirm;

  /// No description provided for @resetPreferencesTitle.
  ///
  /// In en, this message translates to:
  /// **'Look, sound, and touch'**
  String get resetPreferencesTitle;

  /// No description provided for @resetPreferencesHelp.
  ///
  /// In en, this message translates to:
  /// **'Puts contrast, sizes, sound, the chosen voice, and touch timing back to standard. Boards, the settings language, and the code stay as they are.'**
  String get resetPreferencesHelp;

  /// No description provided for @resetPreferences.
  ///
  /// In en, this message translates to:
  /// **'Use standard settings'**
  String get resetPreferences;

  /// No description provided for @resetPreferencesConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Use standard settings?'**
  String get resetPreferencesConfirmTitle;

  /// No description provided for @resetPreferencesConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Everything set for look, sound, and touch goes back to standard. You can undo this while this page is open.'**
  String get resetPreferencesConfirmBody;

  /// No description provided for @resetPreferencesDone.
  ///
  /// In en, this message translates to:
  /// **'Look, sound, and touch are back to standard.'**
  String get resetPreferencesDone;

  /// No description provided for @resetPreferencesUndone.
  ///
  /// In en, this message translates to:
  /// **'Look, sound, and touch are as they were before.'**
  String get resetPreferencesUndone;

  /// No description provided for @resetEverythingTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything in CareBridge'**
  String get resetEverythingTitle;

  /// No description provided for @resetEverythingHelp.
  ///
  /// In en, this message translates to:
  /// **'Erases every board, earlier version, photograph, recording, recent choice, and setting, and the code. CareBridge is then as on its first day. This cannot be undone. To keep anything, export a board backup first, under Backup in settings. Backup files are not touched.'**
  String get resetEverythingHelp;

  /// No description provided for @resetEverything.
  ///
  /// In en, this message translates to:
  /// **'Erase everything'**
  String get resetEverything;

  /// No description provided for @resetEverythingConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase everything in CareBridge?'**
  String get resetEverythingConfirmTitle;

  /// {boards} is a list of boards.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone. Lost for good: {boards}, every earlier version, photograph, recording, and recent choice, all settings, and the code.'**
  String resetEverythingConfirmBody(String boards);

  /// No description provided for @resetEverythingCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep everything'**
  String get resetEverythingCancel;

  /// No description provided for @resetEverythingFailed.
  ///
  /// In en, this message translates to:
  /// **'Not everything could be erased. Something is still on this device. Try again.'**
  String get resetEverythingFailed;

  /// No description provided for @codeTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect settings'**
  String get codeTitle;

  /// No description provided for @codeOn.
  ///
  /// In en, this message translates to:
  /// **'On. A code is asked for.'**
  String get codeOn;

  /// No description provided for @codeOff.
  ///
  /// In en, this message translates to:
  /// **'Off. No code is asked for.'**
  String get codeOff;

  /// No description provided for @codeIntro.
  ///
  /// In en, this message translates to:
  /// **'Settings can ask for a code of four digits, so they are not opened by accident. It does not keep anyone out: anyone can remove it by holding a button for {seconds} seconds.'**
  String codeIntro(int seconds);

  /// No description provided for @codeKept.
  ///
  /// In en, this message translates to:
  /// **'CareBridge keeps the code on this device. It is never part of a board backup.'**
  String get codeKept;

  /// {forgotten} is the name of a button.
  ///
  /// In en, this message translates to:
  /// **'If it is forgotten, press “{forgotten}” where the code is asked for, then hold the button there for {seconds} seconds. Only the code is removed.'**
  String codeIfForgotten(String forgotten, int seconds);

  /// No description provided for @codeTurnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on a code'**
  String get codeTurnOn;

  /// No description provided for @codeChange.
  ///
  /// In en, this message translates to:
  /// **'Change the code'**
  String get codeChange;

  /// No description provided for @codeTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off the code'**
  String get codeTurnOff;

  /// No description provided for @codeTurnOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off the code?'**
  String get codeTurnOffTitle;

  /// No description provided for @codeTurnOffBody.
  ///
  /// In en, this message translates to:
  /// **'Settings then open without a code. A new one can be turned on at any time.'**
  String get codeTurnOffBody;

  /// No description provided for @codeTurnOffCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep the code'**
  String get codeTurnOffCancel;

  /// No description provided for @codeTurnedOn.
  ///
  /// In en, this message translates to:
  /// **'The code is on. It is asked for the next time settings are opened.'**
  String get codeTurnedOn;

  /// No description provided for @codeChanged.
  ///
  /// In en, this message translates to:
  /// **'The code was changed.'**
  String get codeChanged;

  /// No description provided for @codeTurnedOff.
  ///
  /// In en, this message translates to:
  /// **'The code is off. Settings open without one.'**
  String get codeTurnedOff;

  /// No description provided for @codeSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be saved. Nothing changed. Try again.'**
  String get codeSaveFailed;

  /// No description provided for @codeRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'The code could not be turned off. It is still asked for. Try again.'**
  String get codeRemoveFailed;

  /// No description provided for @codeNew.
  ///
  /// In en, this message translates to:
  /// **'Enter a new code of four digits.'**
  String get codeNew;

  /// No description provided for @codeRepeat.
  ///
  /// In en, this message translates to:
  /// **'Enter the same code again.'**
  String get codeRepeat;

  /// No description provided for @codeDifferent.
  ///
  /// In en, this message translates to:
  /// **'The two codes were different. Enter a new code of four digits.'**
  String get codeDifferent;

  /// No description provided for @codeEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the code to open settings.'**
  String get codeEnter;

  /// No description provided for @codeWrong.
  ///
  /// In en, this message translates to:
  /// **'That is not the code. Try again.'**
  String get codeWrong;

  /// Read by a screen reader, which is never told which digits.
  ///
  /// In en, this message translates to:
  /// **'{entered} of {total} digits entered'**
  String codeDigits(int entered, int total);

  /// No description provided for @codeDeleteDigit.
  ///
  /// In en, this message translates to:
  /// **'Delete the last digit'**
  String get codeDeleteDigit;

  /// No description provided for @codeForgotten.
  ///
  /// In en, this message translates to:
  /// **'Forgot the code?'**
  String get codeForgotten;

  /// No description provided for @codeForgottenBody.
  ///
  /// In en, this message translates to:
  /// **'Hold the button below for {seconds} seconds. The code is then removed and settings open. Nothing else changes.'**
  String codeForgottenBody(int seconds);

  /// No description provided for @codeHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to remove the code'**
  String get codeHold;

  /// No description provided for @codeHoldLeft.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{Keep holding. 1 second left.} other{Keep holding. {seconds} seconds left.}}'**
  String codeHoldLeft(int seconds);

  /// Heading of the links to the pages about how the board looks, sounds, and responds.
  ///
  /// In en, this message translates to:
  /// **'Look, sound, and touch'**
  String get settingsLook;

  /// How one setting is set now, such as "Size of words: Large".
  ///
  /// In en, this message translates to:
  /// **'{name}: {value}'**
  String settingsValue(String name, String value);

  /// Nothing on the page behind this link was changed.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get settingsStandard;

  /// Read by a screen reader for the button that shows settings in the other language, so it is always used in the language it names.
  ///
  /// In en, this message translates to:
  /// **'Show settings in English'**
  String get settingsInLanguage;

  /// No description provided for @lookTitle.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get lookTitle;

  /// No description provided for @lookPreview.
  ///
  /// In en, this message translates to:
  /// **'With the settings below, the board looks like this.'**
  String get lookPreview;

  /// No description provided for @lookWordSize.
  ///
  /// In en, this message translates to:
  /// **'Size of words'**
  String get lookWordSize;

  /// No description provided for @lookWordSizeHelp.
  ///
  /// In en, this message translates to:
  /// **'The device’s own text size counts too. Words get smaller only where they would not fit.'**
  String get lookWordSizeHelp;

  /// No description provided for @lookPictureSize.
  ///
  /// In en, this message translates to:
  /// **'Size of pictures'**
  String get lookPictureSize;

  /// No description provided for @lookSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get lookSizeSmall;

  /// No description provided for @lookSizeStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get lookSizeStandard;

  /// No description provided for @lookSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get lookSizeLarge;

  /// No description provided for @lookSizeLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get lookSizeLargest;

  /// No description provided for @lookContent.
  ///
  /// In en, this message translates to:
  /// **'What each choice shows'**
  String get lookContent;

  /// No description provided for @lookContentHelp.
  ///
  /// In en, this message translates to:
  /// **'A choice without a picture always shows its words. Screen readers always read the words.'**
  String get lookContentHelp;

  /// No description provided for @lookContentBoth.
  ///
  /// In en, this message translates to:
  /// **'Pictures and words'**
  String get lookContentBoth;

  /// No description provided for @lookContentPictures.
  ///
  /// In en, this message translates to:
  /// **'Pictures only'**
  String get lookContentPictures;

  /// No description provided for @lookContentWords.
  ///
  /// In en, this message translates to:
  /// **'Words only'**
  String get lookContentWords;

  /// No description provided for @lookColors.
  ///
  /// In en, this message translates to:
  /// **'Colors of choices'**
  String get lookColors;

  /// No description provided for @lookColorsHelp.
  ///
  /// In en, this message translates to:
  /// **'Each choice has its own background color.'**
  String get lookColorsHelp;

  /// No description provided for @lookDark.
  ///
  /// In en, this message translates to:
  /// **'Dark background'**
  String get lookDark;

  /// No description provided for @lookDarkHelp.
  ///
  /// In en, this message translates to:
  /// **'The space around the choices is dark.'**
  String get lookDarkHelp;

  /// No description provided for @lookMessage.
  ///
  /// In en, this message translates to:
  /// **'Show what was chosen'**
  String get lookMessage;

  /// No description provided for @lookMessageHelp.
  ///
  /// In en, this message translates to:
  /// **'A place on the board repeats the chosen picture and phrase. The choice itself is marked either way.'**
  String get lookMessageHelp;

  /// No description provided for @lookMotion.
  ///
  /// In en, this message translates to:
  /// **'Less motion'**
  String get lookMotion;

  /// No description provided for @lookMotionHelp.
  ///
  /// In en, this message translates to:
  /// **'Changes appear at once, without moving. This is also used whenever the device asks for less motion.'**
  String get lookMotionHelp;

  /// No description provided for @touchTitle.
  ///
  /// In en, this message translates to:
  /// **'Touch and timing'**
  String get touchTitle;

  /// No description provided for @touchHold.
  ///
  /// In en, this message translates to:
  /// **'Hold to choose'**
  String get touchHold;

  /// No description provided for @touchHoldHelp.
  ///
  /// In en, this message translates to:
  /// **'Holding helps when a hand brushes the screen or rests on it for a moment. A touch shorter than the hold chooses nothing. The settings button takes one second longer than a choice. Only a finger has to hold. A screen reader, a keyboard, or an assistive switch still chooses at once.'**
  String get touchHoldHelp;

  /// No description provided for @touchHoldNone.
  ///
  /// In en, this message translates to:
  /// **'Choose at once'**
  String get touchHoldNone;

  /// No description provided for @touchHoldNoneHelp.
  ///
  /// In en, this message translates to:
  /// **'The usual setting. A tap is enough.'**
  String get touchHoldNoneHelp;

  /// No description provided for @touchHoldShort.
  ///
  /// In en, this message translates to:
  /// **'Hold for 0.3 seconds'**
  String get touchHoldShort;

  /// No description provided for @touchHoldMedium.
  ///
  /// In en, this message translates to:
  /// **'Hold for 0.6 seconds'**
  String get touchHoldMedium;

  /// No description provided for @touchHoldLong.
  ///
  /// In en, this message translates to:
  /// **'Hold for 1 second'**
  String get touchHoldLong;

  /// No description provided for @touchHoldLongest.
  ///
  /// In en, this message translates to:
  /// **'Hold for 2 seconds'**
  String get touchHoldLongest;

  /// No description provided for @touchRepeat.
  ///
  /// In en, this message translates to:
  /// **'The same choice again'**
  String get touchRepeat;

  /// No description provided for @touchRepeatHelp.
  ///
  /// In en, this message translates to:
  /// **'A choice made twice by accident can count only once. Another choice always works at once. Nothing is shown or said about a tap that does not count.'**
  String get touchRepeatHelp;

  /// No description provided for @touchRepeatNone.
  ///
  /// In en, this message translates to:
  /// **'Every tap counts'**
  String get touchRepeatNone;

  /// No description provided for @touchRepeatStandard.
  ///
  /// In en, this message translates to:
  /// **'Counts after 0.6 seconds'**
  String get touchRepeatStandard;

  /// No description provided for @touchRepeatStandardHelp.
  ///
  /// In en, this message translates to:
  /// **'The usual setting. An accidental double tap counts once.'**
  String get touchRepeatStandardHelp;

  /// No description provided for @touchRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Counts after 1 second'**
  String get touchRepeatOne;

  /// No description provided for @touchRepeatTwo.
  ///
  /// In en, this message translates to:
  /// **'Counts after 2 seconds'**
  String get touchRepeatTwo;

  /// No description provided for @touchRepeatFive.
  ///
  /// In en, this message translates to:
  /// **'Counts after 5 seconds'**
  String get touchRepeatFive;

  /// No description provided for @soundTitle.
  ///
  /// In en, this message translates to:
  /// **'Sound and vibration'**
  String get soundTitle;

  /// No description provided for @soundSpeaks.
  ///
  /// In en, this message translates to:
  /// **'Say phrases aloud'**
  String get soundSpeaks;

  /// No description provided for @soundSpeaksHelp.
  ///
  /// In en, this message translates to:
  /// **'The board shows what was chosen either way.'**
  String get soundSpeaksHelp;

  /// No description provided for @soundVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get soundVolume;

  /// No description provided for @soundVolumeHelp.
  ///
  /// In en, this message translates to:
  /// **'Full is as loud as the device is set. When the device’s own volume is all the way down, nothing is heard.'**
  String get soundVolumeHelp;

  /// Shown on iPhone and iPad, where phrases are meant to be heard whatever the silent switch says. {speaks} is the name of the switch above.
  ///
  /// In en, this message translates to:
  /// **'Phrases are heard even when this device is set to silent. To keep the board quiet, turn off “{speaks}”.'**
  String soundSilentApple(String speaks);

  /// No description provided for @soundVolumeQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get soundVolumeQuiet;

  /// No description provided for @soundVolumeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get soundVolumeMedium;

  /// No description provided for @soundVolumeFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get soundVolumeFull;

  /// No description provided for @soundPace.
  ///
  /// In en, this message translates to:
  /// **'Speaking speed'**
  String get soundPace;

  /// No description provided for @soundPaceHelp.
  ///
  /// In en, this message translates to:
  /// **'A recording is always played at the speed it was recorded.'**
  String get soundPaceHelp;

  /// No description provided for @soundPaceSlower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get soundPaceSlower;

  /// No description provided for @soundPaceStandard.
  ///
  /// In en, this message translates to:
  /// **'Standard'**
  String get soundPaceStandard;

  /// No description provided for @soundPaceFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get soundPaceFaster;

  /// No description provided for @soundTry.
  ///
  /// In en, this message translates to:
  /// **'How it sounds'**
  String get soundTry;

  /// No description provided for @soundTryHelp.
  ///
  /// In en, this message translates to:
  /// **'Says the first choice on the board: “{phrase}”'**
  String soundTryHelp(String phrase);

  /// No description provided for @soundVibrates.
  ///
  /// In en, this message translates to:
  /// **'Vibrate'**
  String get soundVibrates;

  /// No description provided for @soundVibratesHelp.
  ///
  /// In en, this message translates to:
  /// **'One light buzz when something is chosen, if the device can vibrate and its own settings allow it.'**
  String get soundVibratesHelp;

  /// No description provided for @languageTitle.
  ///
  /// In en, this message translates to:
  /// **'Languages and voices'**
  String get languageTitle;

  /// No description provided for @languageSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings language'**
  String get languageSettings;

  /// No description provided for @languageSettingsHelp.
  ///
  /// In en, this message translates to:
  /// **'Only for these pages. The board has its own languages.'**
  String get languageSettingsHelp;

  /// No description provided for @languageDevice.
  ///
  /// In en, this message translates to:
  /// **'Same as the device'**
  String get languageDevice;

  /// No description provided for @languageShown.
  ///
  /// In en, this message translates to:
  /// **'Shown on the board'**
  String get languageShown;

  /// No description provided for @languageShownOn.
  ///
  /// In en, this message translates to:
  /// **'Shown on “{board}”'**
  String languageShownOn(String board);

  /// No description provided for @languageShownHelp.
  ///
  /// In en, this message translates to:
  /// **'With two languages, the first one is larger.'**
  String get languageShownHelp;

  /// No description provided for @languageSaid.
  ///
  /// In en, this message translates to:
  /// **'Said aloud'**
  String get languageSaid;

  /// No description provided for @languageSaidOn.
  ///
  /// In en, this message translates to:
  /// **'Said aloud on “{board}”'**
  String languageSaidOn(String board);

  /// No description provided for @languageSaidHelp.
  ///
  /// In en, this message translates to:
  /// **'With two languages, a phrase is said in the first and then in the second.'**
  String get languageSaidHelp;

  /// No description provided for @languageOnlyEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageOnlyEnglish;

  /// No description provided for @languageOnlyVietnamese.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese'**
  String get languageOnlyVietnamese;

  /// No description provided for @languageEnglishFirst.
  ///
  /// In en, this message translates to:
  /// **'English, then Vietnamese'**
  String get languageEnglishFirst;

  /// No description provided for @languageVietnameseFirst.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese, then English'**
  String get languageVietnameseFirst;

  /// No description provided for @languageMissing.
  ///
  /// In en, this message translates to:
  /// **'Choices with missing words'**
  String get languageMissing;

  /// No description provided for @languageMissingHelp.
  ///
  /// In en, this message translates to:
  /// **'A choice without words in one of these languages is shown and said in the language it has.'**
  String get languageMissingHelp;

  /// No description provided for @languageKnown.
  ///
  /// In en, this message translates to:
  /// **'CareBridge can add words it already knows. The words that are there now do not change.'**
  String get languageKnown;

  /// No description provided for @languageAddKnown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add words for 1 choice} other{Add words for {count} choices}}'**
  String languageAddKnown(int count);

  /// {editChoices} is the name of the button that opens the choices.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 choice has words you wrote, which CareBridge does not translate. Add the missing ones under “{editChoices}”.} other{{count} choices have words you wrote, which CareBridge does not translate. Add the missing ones under “{editChoices}”.}}'**
  String languageNotTranslated(int count, String editChoices);

  /// No description provided for @languageSelf.
  ///
  /// In en, this message translates to:
  /// **'The word for “I” in Vietnamese'**
  String get languageSelf;

  /// No description provided for @languageSelfHelp.
  ///
  /// In en, this message translates to:
  /// **'Vietnamese has many words for “I”. The right one depends on age and on who is listening, so CareBridge does not pick one. Without one, a phrase can sound blunt to older people. Only suggested phrases change. A phrase you wrote or recorded stays as it is.'**
  String get languageSelfHelp;

  /// No description provided for @languageSelfNone.
  ///
  /// In en, this message translates to:
  /// **'Leave it out'**
  String get languageSelfNone;

  /// No description provided for @voiceSection.
  ///
  /// In en, this message translates to:
  /// **'Voices'**
  String get voiceSection;

  /// No description provided for @voiceFor.
  ///
  /// In en, this message translates to:
  /// **'Voice for {language}'**
  String voiceFor(String language);

  /// {editChoices} is the name of the button that opens the choices.
  ///
  /// In en, this message translates to:
  /// **'The device does not say which regional accent a voice has, so choose one and listen to it. A recording of a familiar voice is another way. Add one under “{editChoices}”.'**
  String voiceHelp(String editChoices);

  /// No description provided for @voiceUsual.
  ///
  /// In en, this message translates to:
  /// **'The device’s usual voice'**
  String get voiceUsual;

  /// No description provided for @voiceReading.
  ///
  /// In en, this message translates to:
  /// **'Looking for voices on this device.'**
  String get voiceReading;

  /// No description provided for @voiceFailed.
  ///
  /// In en, this message translates to:
  /// **'The voices on this device could not be read. Open this page again to try once more.'**
  String get voiceFailed;

  /// No description provided for @voiceNone.
  ///
  /// In en, this message translates to:
  /// **'No {language} voice was found on this device.'**
  String voiceNone(String language);

  /// In Vietnamese, the words to search for are the part that the names on different devices share.
  ///
  /// In en, this message translates to:
  /// **'To add one, open the device’s settings, search for “text-to-speech”, and add voice data for {language}. Then come back here. The names differ a little between devices.'**
  String voiceAddAndroid(String language);

  /// No description provided for @voiceAddApple.
  ///
  /// In en, this message translates to:
  /// **'To add one, open the device’s settings, then Accessibility, and look for the voices used to read aloud. Download one for {language}, then come back here. The names differ a little between devices.'**
  String voiceAddApple(String language);

  /// No description provided for @voiceGone.
  ///
  /// In en, this message translates to:
  /// **'Not on this device now. The usual voice is used instead.'**
  String get voiceGone;

  /// Said aloud so a caregiver can hear a voice. Always used in the language of that voice.
  ///
  /// In en, this message translates to:
  /// **'Hello. This is how this voice sounds.'**
  String get voiceSample;

  /// No description provided for @choicesQuickFull.
  ///
  /// In en, this message translates to:
  /// **'There are {count} quick answers, the most there can be. Move or delete one to make room.'**
  String choicesQuickFull(int count);

  /// No description provided for @choicesBoardFull.
  ///
  /// In en, this message translates to:
  /// **'This board holds at most {count} choices in all. Delete one to make room.'**
  String choicesBoardFull(int count);

  /// No description provided for @choicesAddReady.
  ///
  /// In en, this message translates to:
  /// **'Add a ready-made choice'**
  String get choicesAddReady;

  /// Which board the page is about, shown when there is more than one.
  ///
  /// In en, this message translates to:
  /// **'Board: {name}'**
  String choicesBoard(String name);

  /// No description provided for @choicesNotInUse.
  ///
  /// In en, this message translates to:
  /// **'This board is not in use now.'**
  String get choicesNotInUse;

  /// On the page of the choices in a folder. {name} is what its button shows.
  ///
  /// In en, this message translates to:
  /// **'These choices open from “{name}” on the board.'**
  String choicesInFolder(String name);

  /// No description provided for @choicesEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no choices here yet.'**
  String get choicesEmpty;

  /// The value of a link to a list of choices.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None yet} =1{1 choice} other{{count} choices}}'**
  String choicesCount(int count);

  /// No description provided for @choicesQuickHelp.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} choices, such as yes, no, stop, and help, that stay in the same place on every page.'**
  String choicesQuickHelp(int count);

  /// Read by screen readers for a folder that opens without saying anything.
  ///
  /// In en, this message translates to:
  /// **'{label}. {state}. Position {position} of {count}.'**
  String choiceRowSilent(String label, String state, int position, int count);

  /// A choice in a folder that is hidden. No full stop.
  ///
  /// In en, this message translates to:
  /// **'Not on the board because “{name}” is hidden'**
  String choiceHiddenInside(String name);

  /// {place} is placeOnFirst, placeInQuick, or placeInFolder; {state} is choiceShown or choiceHidden.
  ///
  /// In en, this message translates to:
  /// **'{place}, position {position} of {count}. {state}.'**
  String choicePlaceIn(String place, int position, int count, String state);

  /// A link to the choices in a folder.
  ///
  /// In en, this message translates to:
  /// **'Choices inside'**
  String get choiceInside;

  /// No description provided for @choiceMovePlace.
  ///
  /// In en, this message translates to:
  /// **'Move to another place'**
  String get choiceMovePlace;

  /// No description provided for @choiceFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get choiceFavorite;

  /// No description provided for @choiceDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get choiceDelete;

  /// No description provided for @choiceDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{name}”?'**
  String choiceDeleteTitle(String name);

  /// No description provided for @choiceDeleteInside.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The 1 choice inside is deleted too.} other{The {count} choices inside are deleted too.}}'**
  String choiceDeleteInside(int count);

  /// No description provided for @choiceDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'To keep it for later, hide it from the board instead. You can undo this.'**
  String get choiceDeleteBody;

  /// No description provided for @choiceDeleteCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get choiceDeleteCancel;

  /// No description provided for @choiceDeleted.
  ///
  /// In en, this message translates to:
  /// **'“{name}” was deleted.'**
  String choiceDeleted(String name);

  /// Why the last choice shown on the first page cannot be moved or deleted.
  ///
  /// In en, this message translates to:
  /// **'This is the only choice shown on the main page, so it has to stay there.'**
  String get choiceOnlyShown;

  /// No description provided for @folderCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Empty folder} =1{Folder with 1 choice} other{Folder with {count} choices}}'**
  String folderCount(int count);

  /// No description provided for @folderMissing.
  ///
  /// In en, this message translates to:
  /// **'This folder is no longer on the board.'**
  String get folderMissing;

  /// A switch that makes a choice a folder.
  ///
  /// In en, this message translates to:
  /// **'Folder: opens more choices'**
  String get folderOpens;

  /// No description provided for @folderHelp.
  ///
  /// In en, this message translates to:
  /// **'Choosing it opens a page with more choices.'**
  String get folderHelp;

  /// No description provided for @folderNotEmpty.
  ///
  /// In en, this message translates to:
  /// **'To turn this off, first move or delete the choices inside.'**
  String get folderNotEmpty;

  /// A switch below folderOpens.
  ///
  /// In en, this message translates to:
  /// **'Also says its phrase'**
  String get folderSpeaks;

  /// No description provided for @folderSpeaksHelp.
  ///
  /// In en, this message translates to:
  /// **'When it opens, CareBridge also says: {phrase}'**
  String folderSpeaksHelp(String phrase);

  /// In place of "Says: ..." for a folder that says nothing.
  ///
  /// In en, this message translates to:
  /// **'Says nothing when it opens.'**
  String get folderSilent;

  /// No description provided for @favoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favoritesTitle;

  /// No description provided for @favoritesIntro.
  ///
  /// In en, this message translates to:
  /// **'The favorites page shows these choices together, in this order. Where they are on the board does not change.'**
  String get favoritesIntro;

  /// No description provided for @favoritePageOff.
  ///
  /// In en, this message translates to:
  /// **'The favorites page is off. It can be turned on under Board layout in settings.'**
  String get favoritePageOff;

  /// No description provided for @favoritesEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no favorites yet. To add one, open a choice and turn on “Favorite”.'**
  String get favoritesEmpty;

  /// No description provided for @favoriteHelp.
  ///
  /// In en, this message translates to:
  /// **'Also shown on the favorites page, unless it opens more choices.'**
  String get favoriteHelp;

  /// No description provided for @favoriteFull.
  ///
  /// In en, this message translates to:
  /// **'There are {count} favorites, the most there can be.'**
  String favoriteFull(int count);

  /// A small button beside one favorite.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get favoriteEarlier;

  /// No description provided for @favoriteLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get favoriteLater;

  /// favoriteEarlier for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Move “{name}” earlier'**
  String favoriteMoveEarlier(String name);

  /// No description provided for @favoriteMoveLater.
  ///
  /// In en, this message translates to:
  /// **'Move “{name}” later'**
  String favoriteMoveLater(String name);

  /// No description provided for @favoriteMoved.
  ///
  /// In en, this message translates to:
  /// **'“{name}” is now number {position} of {count}.'**
  String favoriteMoved(String name, int position, int count);

  /// No description provided for @placeHome.
  ///
  /// In en, this message translates to:
  /// **'Main page'**
  String get placeHome;

  /// No description provided for @placeQuickAnswers.
  ///
  /// In en, this message translates to:
  /// **'Quick answers'**
  String get placeQuickAnswers;

  /// Where a choice is. No full stop.
  ///
  /// In en, this message translates to:
  /// **'On the main page'**
  String get placeOnFirst;

  /// No description provided for @placeInQuick.
  ///
  /// In en, this message translates to:
  /// **'In the quick answers'**
  String get placeInQuick;

  /// No description provided for @placeInFolder.
  ///
  /// In en, this message translates to:
  /// **'In “{name}”'**
  String placeInFolder(String name);

  /// No description provided for @placeIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose where “{name}” goes. It is added at the end there, and you can undo it.'**
  String placeIntro(String name);

  /// After "double tap to", for screen readers.
  ///
  /// In en, this message translates to:
  /// **'move it here'**
  String get placeHint;

  /// After a choice was moved. {where} is placeOnFirst, placeInQuick, or placeInFolder.
  ///
  /// In en, this message translates to:
  /// **'Moved. {where}.'**
  String placeMoved(String where);

  /// No description provided for @placeHere.
  ///
  /// In en, this message translates to:
  /// **'It is here now'**
  String get placeHere;

  /// No description provided for @placeFull.
  ///
  /// In en, this message translates to:
  /// **'Full: it holds at most {count} choices.'**
  String placeFull(int count);

  /// No description provided for @placeInsideItself.
  ///
  /// In en, this message translates to:
  /// **'A folder cannot go inside itself.'**
  String get placeInsideItself;

  /// No description provided for @placeTooDeep.
  ///
  /// In en, this message translates to:
  /// **'There can be at most {count} folders inside each other.'**
  String placeTooDeep(int count);

  /// No description provided for @placeNoFolders.
  ///
  /// In en, this message translates to:
  /// **'A quick answer cannot open more choices.'**
  String get placeNoFolders;

  /// No description provided for @readyTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready-made choices'**
  String get readyTitle;

  /// {place} is placeHome, placeQuickAnswers, or a folder's label.
  ///
  /// In en, this message translates to:
  /// **'Adding to: {place}. Mark every choice you want, then add them all at once.'**
  String readyIntro(String place);

  /// No description provided for @readyTopics.
  ///
  /// In en, this message translates to:
  /// **'Topics'**
  String get readyTopics;

  /// No description provided for @readyBackToTopics.
  ///
  /// In en, this message translates to:
  /// **'Back to topics'**
  String get readyBackToTopics;

  /// No description provided for @readyMarked.
  ///
  /// In en, this message translates to:
  /// **'Marked'**
  String get readyMarked;

  /// No description provided for @readyNotMarked.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get readyNotMarked;

  /// After "double tap to", for screen readers.
  ///
  /// In en, this message translates to:
  /// **'mark it'**
  String get readyMark;

  /// No description provided for @readyUnmark.
  ///
  /// In en, this message translates to:
  /// **'take the mark off'**
  String get readyUnmark;

  /// No description provided for @readyAlreadyHere.
  ///
  /// In en, this message translates to:
  /// **'Already on this board'**
  String get readyAlreadyHere;

  /// How many choices can still be added. Shown on one line above readyAdd, so keep it short.
  ///
  /// In en, this message translates to:
  /// **'There is room for {count}.'**
  String readyRoom(int count);

  /// In place of readyRoom when {extra} more are marked than fit. Keep it as short.
  ///
  /// In en, this message translates to:
  /// **'{extra} too many. Only {room, plural, =1{1 fits} other{{room} fit}}.'**
  String readyTooMany(int extra, int room);

  /// No description provided for @readyAdd.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add choices} =1{Add 1 choice} other{Add {count} choices}}'**
  String readyAdd(int count);

  /// No description provided for @readyAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 choice was added at the end.} other{{count} choices were added at the end.}}'**
  String readyAdded(int count);

  /// No description provided for @readyLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave without adding?'**
  String get readyLeaveTitle;

  /// No description provided for @readyLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 choice is marked but not added yet.} other{{count} choices are marked but not added yet.}}'**
  String readyLeaveBody(int count);

  /// No description provided for @readyLeaveCancel.
  ///
  /// In en, this message translates to:
  /// **'Stay here'**
  String get readyLeaveCancel;

  /// No description provided for @readyLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get readyLeaveConfirm;

  /// The names of the topics of ready-made choices.
  ///
  /// In en, this message translates to:
  /// **'Answers and requests'**
  String get readyAnswers;

  /// No description provided for @readyNeeds.
  ///
  /// In en, this message translates to:
  /// **'Everyday needs'**
  String get readyNeeds;

  /// No description provided for @readyFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get readyFood;

  /// No description provided for @readyDrinks.
  ///
  /// In en, this message translates to:
  /// **'Drinks'**
  String get readyDrinks;

  /// No description provided for @readyActivities.
  ///
  /// In en, this message translates to:
  /// **'Things to do'**
  String get readyActivities;

  /// No description provided for @readyComfort.
  ///
  /// In en, this message translates to:
  /// **'Comfort'**
  String get readyComfort;

  /// No description provided for @readyFeelings.
  ///
  /// In en, this message translates to:
  /// **'Feelings'**
  String get readyFeelings;

  /// No description provided for @readyPreferences.
  ///
  /// In en, this message translates to:
  /// **'Likes and wishes'**
  String get readyPreferences;

  /// No description provided for @readyPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get readyPeople;

  /// No description provided for @backupImportedWithoutChoices.
  ///
  /// In en, this message translates to:
  /// **'Backup imported. High contrast is now as in the backup. Your choices stay the same.'**
  String get backupImportedWithoutChoices;

  /// No description provided for @backupUndoImport.
  ///
  /// In en, this message translates to:
  /// **'Undo the import'**
  String get backupUndoImport;

  /// No description provided for @backupImportUndone.
  ///
  /// In en, this message translates to:
  /// **'Import undone. Your settings and choices are as they were before it.'**
  String get backupImportUndone;

  /// Fills in the words CareBridge knows in the other language.
  ///
  /// In en, this message translates to:
  /// **'Use “{words}”'**
  String formUseSuggestion(String words);

  /// No description provided for @recordingStart.
  ///
  /// In en, this message translates to:
  /// **'Record a familiar voice'**
  String get recordingStart;

  /// No description provided for @recordingAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordingAgain;

  /// No description provided for @recordingHear.
  ///
  /// In en, this message translates to:
  /// **'Hear the recording'**
  String get recordingHear;

  /// No description provided for @recordingRemove.
  ///
  /// In en, this message translates to:
  /// **'Use the device’s voice instead'**
  String get recordingRemove;

  /// No description provided for @recordingNeedsPhrase.
  ///
  /// In en, this message translates to:
  /// **'First enter what CareBridge says. Then someone can record it.'**
  String get recordingNeedsPhrase;

  /// No description provided for @recordingAbout.
  ///
  /// In en, this message translates to:
  /// **'Someone familiar can say this, instead of the device’s voice.'**
  String get recordingAbout;

  /// No description provided for @recordingPrivate.
  ///
  /// In en, this message translates to:
  /// **'Recordings are kept on this device, and in any backup you save.'**
  String get recordingPrivate;

  /// No description provided for @recordingOpening.
  ///
  /// In en, this message translates to:
  /// **'Getting the microphone ready.'**
  String get recordingOpening;

  /// No description provided for @recordingNow.
  ///
  /// In en, this message translates to:
  /// **'Recording. Say the words now.'**
  String get recordingNow;

  /// No description provided for @recordingKeeping.
  ///
  /// In en, this message translates to:
  /// **'Keeping the recording.'**
  String get recordingKeeping;

  /// No description provided for @recordingTimeLeft.
  ///
  /// In en, this message translates to:
  /// **'{seconds, plural, =1{1 second left} other{{seconds} seconds left}}'**
  String recordingTimeLeft(int seconds);

  /// No description provided for @recordingInUse.
  ///
  /// In en, this message translates to:
  /// **'This recording is played instead of the device’s voice.'**
  String get recordingInUse;

  /// No description provided for @recordingMayNotMatch.
  ///
  /// In en, this message translates to:
  /// **'The words have changed since this was recorded. It may no longer match them.'**
  String get recordingMayNotMatch;

  /// No description provided for @recordingWithoutWords.
  ///
  /// In en, this message translates to:
  /// **'Without words, this recording is not kept.'**
  String get recordingWithoutWords;

  /// In the form, after recording. The button saves the choice.
  ///
  /// In en, this message translates to:
  /// **'The recording is ready. Press “{button}” to keep it.'**
  String recordingReady(String button);

  /// In the form, when a recording reached the longest time. The button saves the choice.
  ///
  /// In en, this message translates to:
  /// **'The {seconds} seconds are over. Press “{button}” to keep the recording.'**
  String recordingReadyAtLimit(int seconds, String button);

  /// No description provided for @recordingInterrupted.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped early, so it was not kept.'**
  String get recordingInterrupted;

  /// No description provided for @recordingNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone for CareBridge in this device’s settings.'**
  String get recordingNotAllowed;

  /// No description provided for @recordingFailed.
  ///
  /// In en, this message translates to:
  /// **'The microphone could not be used. Try again.'**
  String get recordingFailed;

  /// No description provided for @recordingEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing was recorded. Try again.'**
  String get recordingEmpty;

  /// No description provided for @recordingNotStored.
  ///
  /// In en, this message translates to:
  /// **'The recording could not be kept. Try again.'**
  String get recordingNotStored;

  /// No description provided for @recordingRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the device’s voice?'**
  String get recordingRemoveTitle;

  /// No description provided for @recordingRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The recording of “{phrase}” is removed when this choice is saved.'**
  String recordingRemoveBody(String phrase);

  /// No description provided for @recordingRemoveCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get recordingRemoveCancel;

  /// No description provided for @recordingRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove it'**
  String get recordingRemoveConfirm;

  /// In the form, after a recording was removed from the phrase. The button saves the choice.
  ///
  /// In en, this message translates to:
  /// **'The device’s voice is used again. Press “{button}” to keep it so.'**
  String recordingRemoved(String button);

  /// No description provided for @pictureHelp.
  ///
  /// In en, this message translates to:
  /// **'It is shown with the words.'**
  String get pictureHelp;

  /// No description provided for @pictureKindDrawn.
  ///
  /// In en, this message translates to:
  /// **'Drawn picture'**
  String get pictureKindDrawn;

  /// No description provided for @pictureKindPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photograph'**
  String get pictureKindPhoto;

  /// No description provided for @pictureKindSymbol.
  ///
  /// In en, this message translates to:
  /// **'Emoji or letter'**
  String get pictureKindSymbol;

  /// No description provided for @pictureKindNone.
  ///
  /// In en, this message translates to:
  /// **'No picture'**
  String get pictureKindNone;

  /// Above buttons named after groups of pictures. Each scrolls to its group.
  ///
  /// In en, this message translates to:
  /// **'Go to'**
  String get pictureGoTo;

  /// No description provided for @pictureGroupFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get pictureGroupFood;

  /// No description provided for @pictureGroupHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get pictureGroupHome;

  /// No description provided for @pictureGroupOutside.
  ///
  /// In en, this message translates to:
  /// **'Outside'**
  String get pictureGroupOutside;

  /// No description provided for @pictureGroupPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get pictureGroupPlay;

  /// No description provided for @pictureGroupPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get pictureGroupPeople;

  /// No description provided for @pictureGroupSigns.
  ///
  /// In en, this message translates to:
  /// **'Signs'**
  String get pictureGroupSigns;

  /// No description provided for @pictureSymbol.
  ///
  /// In en, this message translates to:
  /// **'One emoji or one letter'**
  String get pictureSymbol;

  /// No description provided for @pictureSymbolHelp.
  ///
  /// In en, this message translates to:
  /// **'For example 🙂 or A. Another one replaces it.'**
  String get pictureSymbolHelp;

  /// No description provided for @pictureNoneHelp.
  ///
  /// In en, this message translates to:
  /// **'The button shows only the words, and shows them larger.'**
  String get pictureNoneHelp;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoTake;

  /// No description provided for @photoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get photoChoose;

  /// No description provided for @photoPrivate.
  ///
  /// In en, this message translates to:
  /// **'The photograph is kept on this device, and in any backup you save.'**
  String get photoPrivate;

  /// No description provided for @photoPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting the photograph ready.'**
  String get photoPreparing;

  /// No description provided for @photoFills.
  ///
  /// In en, this message translates to:
  /// **'Fill the space'**
  String get photoFills;

  /// No description provided for @photoWhole.
  ///
  /// In en, this message translates to:
  /// **'Whole photo'**
  String get photoWhole;

  /// In the form, after a photograph was taken or chosen. The button saves the choice.
  ///
  /// In en, this message translates to:
  /// **'The photograph is ready. Press “{button}” to keep it.'**
  String photoReady(String button);

  /// No description provided for @photoNotReady.
  ///
  /// In en, this message translates to:
  /// **'The photograph is not ready yet. Try again soon.'**
  String get photoNotReady;

  /// No description provided for @photoNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Allow the camera for CareBridge in this device’s settings.'**
  String get photoNotAllowed;

  /// No description provided for @photoFailed.
  ///
  /// In en, this message translates to:
  /// **'This photograph could not be used. Try another one.'**
  String get photoFailed;

  /// No description provided for @photoNotStored.
  ///
  /// In en, this message translates to:
  /// **'The photograph could not be kept. Try again.'**
  String get photoNotStored;

  /// Shown when the saved boards were damaged. The page is "Earlier versions".
  ///
  /// In en, this message translates to:
  /// **'The saved boards could not be read, so the newest earlier version is used. Others are under “{page}”.'**
  String choicesRecovered(String page);

  /// Title of the question before a backup with boards replaces the ones here.
  ///
  /// In en, this message translates to:
  /// **'Replace boards and settings?'**
  String get importBoardsTitle;

  /// What replaces what, in the question before a backup with boards is imported. The boards are named below it.
  ///
  /// In en, this message translates to:
  /// **'What is in CareBridge now will be replaced by what is in this backup.'**
  String get importBoardsBody;

  /// At the bottom of the pages that change boards, beside Undo and Redo, while there is nothing to say about a change.
  ///
  /// In en, this message translates to:
  /// **'Changes are saved at once.'**
  String get editIdle;

  /// At the bottom of a page of settings. Unlike a change to a board, a change to a setting is used at once, whether or not it could be saved.
  ///
  /// In en, this message translates to:
  /// **'A setting could not be saved. It will be lost when CareBridge closes. Try again.'**
  String get settingsNotSaved;

  /// The name of the board CareBridge starts with, until someone names it. It is stored as "My choices" and shown in the language of settings.
  ///
  /// In en, this message translates to:
  /// **'My choices'**
  String get boardFirstName;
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
