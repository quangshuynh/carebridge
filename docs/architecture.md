# Architecture

CareBridge is a small Flutter app with four layers. It has no backend and no cloud components. This page describes the code as it exists today.

```mermaid
flowchart TD
    Board["Board screen"] -- "choose, stop, go back" --> BoardC["BoardController"]
    Settings["Settings pages"] -- "edit, undo, restore" --> LibraryC["BoardLibraryController"]
    Settings --> OtherC["PreferencesController<br/>BoardBackupController"]
    LibraryC -- "board in use" --> BoardC
    BoardC --> Services["Services<br/>(interfaces)"]
    LibraryC --> Services
    OtherC --> Services
    Device["Infrastructure<br/>files, voices, camera"] -. "implements" .-> Services
```

Every controller works on the plain data of the domain layer, which depends on nothing else.

| Folder | Role |
| --- | --- |
| `lib/domain/` | Plain data and rules: boards, choices, preferences, ready-made words, and the backup format. No storage, no plugins, no widgets. |
| `lib/application/` | Controllers that own what changes, and `CareBridge`, which connects them. |
| `lib/presentation/` | Widgets, layout, and theme. |
| `lib/services/` | Interfaces for everything the device provides. |
| `lib/infrastructure/` | The implementations of those interfaces. Files and plugins are used only here. |
| `lib/l10n/` | Every text of the app in English and Vietnamese. |

## Domain data

Everything the board shows is data, not widget state. All of it is immutable.

- `BoardLibrary` holds the caregiver's boards and which one is in use.
- `Board` has a name, languages, layout options, quick answers, favorites, and choices.
- `BoardChoice` has a permanent id, words, a picture, a color, whether it is shown, and possibly a folder with more choices.
- `ChoiceWords` are a label, a phrase, and possibly a recording, for one `BoardLanguage`.
- `ChoicePicture` is a built-in icon, a symbol, a photograph, or none.
- `BoardPage` is a page the communicator can open: home, a folder, favorites, or recent.
- `Preferences` are how a board looks, sounds, and responds, and the settings language.

Every operation on a `Board` (`withInserted`, `withMoved`, `withFolder`, `withRemoved`, and so on) returns a new board. `validate` checks all rules in one place, and a `BoardException` names the rule that was broken as a `BoardProblem`. The form, storage, and import all use the same rules, so nothing can be saved that could not be read again.

`ReadyMadeChoices` and `ReadyMadeBoards` are the words CareBridge comes with. `ReadyMadeBoards.originalLibrary()` is what a new installation starts with, and a test keeps its six choices exactly as they always were.

### Ids

A choice keeps its id for as long as it exists. Editing, moving, and hiding never change it, and the order of a list is the order of the choices. Favorites, recent choices, and the selection refer to ids.

### Photographs and recordings

A board never holds a file, only a `MediaRef`: a name made from the content's hash. The same file therefore always has the same name, a file is never overwritten by a different one, damage is noticed, and a name from a backup can never point outside CareBridge's own folder.

## Controllers

`CareBridge` creates the controllers from the `CareBridgeServices` it is given and connects them. Nothing else knows more than one of them.

### BoardController

The communicator's side: the message, the open page, and whether something is being said. When a choice is activated it:

1. ignores hidden choices, repeats of the same choice within the pause the caregiver set, and anything on a page that opened less than 0.4 seconds ago,
2. updates the message and the page, records an event, and notifies listeners, so the visual confirmation renders,
3. starts the haptic acknowledgment without waiting for it,
4. asks the speech service to say the phrases.

Failures in speech, haptics, and storage are caught here, so they cannot undo or delay the visual confirmation. Preferences are read at each choice. The clock can be injected, which keeps tests deterministic.

When the caregiver changes a board, `showBoard` keeps the message only while its choice is still exactly what was communicated, and closes pages that no longer exist.

`PressDetector` decides what a finger presses on the board. Flutter's own tap gives up on a finger that slides by 8 points on Android, and follows only the first of several fingers on a button. This one asks only whether a finger is lifted from the button it came down on, or has rested there for long enough, and follows every finger. The ink of a button shows a touch but decides nothing about it, except for keys.

Whether a touch may count at all is decided the moment the finger comes down. `TouchGate` lets none through that begins while the page is still new, so nobody chooses what they could not have seen yet. `TouchGuard`, which is around every page in `lib/app.dart`, does the same for 0.6 seconds after any page or question comes up or closes.

### BoardLibraryController

The caregiver's side: the boards, undo, redo, and earlier versions. It shows the original board at once, reads the saved boards in the background, and refuses changes until that is done, so an early edit can never overwrite saved boards.

Every change is saved first and shown only once saved. What the board shows is therefore always what will be there after a restart. The first change of a visit to settings, and everything that replaces all boards at once, also keeps the boards as they were as an earlier version.

An import replaces boards and preferences together. `import` saves both or neither, and makes them one step for undo.

### PreferencesController

Look, sound, touch, and settings language. Unlike a change to a board, a change here applies at once and is then saved, because someone who needs high contrast needs it now. A change made while saved preferences are still being read wins over them. When saving fails, the change still holds until CareBridge closes, and `isSaved` tells the settings pages to say so.

### BoardBackupController

Runs export and import through the `BackupFiles` service. `BackupFormat` (domain) checks a whole file before anything is applied. An import then stores the new media and hands boards and preferences to `BoardLibraryController.import`. See [Backup and restore](backup.md).

## Presentation

- `BoardView` draws one board from a `BoardController`: message, sign of the open folder, choices, quick answers, and buttons. The communicator's screen and the caregiver's preview are the same widget.
- `BoardPlan` decides where each of those parts goes on a given screen, how many choices a page shows, and whether pages can be turned. `BoardGridLayout` finds the columns that make the choices largest. Both are plain calculations with their own tests. Their results depend on the screen and the board, never on what is selected.
- `CommunicationChoiceCard` draws one choice with its semantics, and `CommunicationConfirmation` the message.
- `PreferencesScope` hands the preferences to the widgets that need them.
- `FittedLines` finds one size at which every line of a card fits without splitting words.
- `FocusRing` marks what a keyboard or switch is on, outside its edge, and scrolls to it. A board that scrolls, in a very small window, is clipped with `RingClip`, which leaves room for the ring.
- `CareBridgePalette` is a theme extension with the colors and strokes of the board in light and dark, each in standard and high contrast. The high-contrast themes are also given to `MaterialApp`, so the device's own contrast request applies them too.
- Material widgets come from [`material_ui`](https://pub.dev/packages/material_ui), which the Flutter team publishes apart from the SDK. Import it instead of `package:flutter/material.dart`, whose classes have the same names but are not the same classes.
- `caregiver_widgets.dart` has the few controls all settings pages are made of. `CaregiverScaffold` gives each page the same frame, and `BoardEditBar` those that change boards the same place for results, undo, and redo.

### Text

`lib/l10n/app_en.arb` and `app_vi.arb` hold every text, and `flutter gen-l10n` turns them into code that is committed. Settings use the language of the settings. The board's own buttons and announcements use the board's first shown language instead, through `boardMessages`, because the communicator and the caregiver may read different languages.

`lib/app.dart` lists the localization delegates itself. The list that Flutter versions before 3.50.4 generate does not fit `material_ui`, and with it the texts of Flutter's own widgets would be missing in Vietnamese.

Words on choices are not messages. They are the caregiver's data, in `ChoiceWords`.

## Services

| Interface | Implementation | |
| --- | --- | --- |
| `SpeechService` | `DeviceSpeechService` | Plays a recording with [`audioplayers`](https://pub.dev/packages/audioplayers) or says a phrase with [`flutter_tts`](https://pub.dev/packages/flutter_tts), one after another. A newer request supersedes an older one, so nothing is said late. Both plugins can leave out a report, so every step has a limit. |
| `TactileFeedback` | `PlatformTactileFeedback` | One light impact through Flutter's `HapticFeedback`. |
| `BoardLibraryStore` | `FileBoardLibraryStore` | One JSON file, replaced whole at each save, and one file for each earlier version. |
| `PreferencesStore` | `SharedPreferencesPreferencesStore` | One JSON value. One unreadable setting falls back to its default and never takes the others with it. |
| `SettingsCodeStore` | `SharedPreferencesSettingsCodeStore` | The optional settings code, as a salted hash. |
| `RecentChoicesStore` | `FileRecentChoicesStore` | The ids of the last choices of a board that shows them. |
| `MediaStore` | `FileMediaStore` | Photographs and recordings, named after their content. |
| `PhotoSource` | `ImagePickerPhotoSource` | The system's camera and photo picker through [`image_picker`](https://pub.dev/packages/image_picker). `encodePhoto` makes the small copy that is kept. |
| `VoiceRecorder` | `MicrophoneVoiceRecorder` | The microphone through [`record`](https://pub.dev/packages/record), for at most 15 seconds. |
| `BackupFiles` | `FilePickerBackupFiles` | The system's document dialogs through [`file_picker`](https://pub.dev/packages/file_picker). |

All but `SpeechService` can be left out of `CareBridgeServices`. What a device lacks is then not offered, and what cannot be stored is kept in memory.

## Storage

Boards, earlier versions, recent choices, photographs, and recordings are files in a `carebridge` folder in the app's private support directory. Each file is written completely beside the old one and then renamed over it, so an interrupted save leaves the old one intact.

The name of an earlier version starts with a number that only grows. The order therefore never depends on the device's clock.

Saved boards that cannot be read are not lost. CareBridge opens the newest earlier version it can read instead, says so in settings, and copies the damaged file aside before the next save replaces it.

Photographs and recordings that no board, earlier version, or damaged file names are deleted at startup, never while CareBridge is in use, because undo may still need them.

Boards saved by CareBridge before this format, as one value in shared preferences, are read until the first change is saved. The old value is left as it was.

## Lifecycle

`CareBridgeApp` keeps the system's launch screen up until saved boards and preferences are read, so nobody sees, or touches, other choices than their own first. On a very slow device it waits at most 2 seconds, shows the original choices, and replaces them once the saved boards arrive. Touches on the launch screen choose nothing. Voices are set up on the first selection.

`CareBridgeApp` registers an `AppLifecycleListener`. When the app is hidden, it calls `stopSpeech()`, which stops the voice and ends the pause for repeats without changing the selection.

## Tests

Tests live in `test/` and mirror these layers. Fakes for every service are in `test/support/`. They cover:

- the rules of boards, folders, favorites, and text, and that every operation keeps order, ids, and visibility,
- the ready-made words in both languages,
- storage with real temporary files: damaged files, failed and interrupted saves, earlier boards, and earlier versions,
- backups against fixed files of every version, and import that changes everything or nothing,
- each settings page as a caregiver would use it, including what happens when saving fails,
- activation by touch, hold, keyboard, and screen reader, with a fake clock,
- the fullest boards in windows from a narrow phone to a full desktop screen, also with text twice as large, and the original board with text three times as large, and
- every page of settings on phones, tablets, and in large windows in both languages: whole words, room for a finger, contrast in all four looks, reach by keyboard, and semantics.
