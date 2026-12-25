# Backup and restore

Caregivers can save everything CareBridge is set up with to one file, and bring it back on this or another device. There is no account and no cloud service: the caregiver chooses where the file goes and how it is moved.

## Using it

Open **Settings** (hold the settings button until its ring is full), then scroll to **Backup**, the last section.

- **Export board backup** opens the device's save dialog. Choose a place such as Files, Downloads, or a USB drive. The suggested name is `carebridge-backup-YYYY-MM-DD.zip`. Exporting never changes anything.
- **Import board backup** opens the device's file picker. It shows every kind of file, because devices do not agree on what kind a backup is. CareBridge checks the whole file first. If it is valid, a confirmation names the boards in the file, how many photographs and recordings it has, and the boards they would replace. **Use the backup** applies it; **Keep what is here now** changes nothing.

A message under the buttons reports every result: saved, cancelled, could not be saved, imported, not a backup, from a newer version, damaged, too large, or could not be applied. Every failure leaves everything as it was.

An import can be taken back. **Undo the import**, in the same section, brings back boards and settings together, as long as CareBridge stays open and no board is changed. The boards that were replaced are also kept as an [earlier version](customizing-choices.md#going-back). That brings back only boards, not settings.

Save a backup once a board is set up, after larger changes, and always before CareBridge is [updated](getting-started.md#put-it-on-someones-device) or removed. Removing the app erases everything in it. Keep the file somewhere other than the device.

!!! warning "A backup is private"
    It holds your photographs, the recorded voices, and every word on your boards. It is not encrypted. Keep it where you would keep family photographs, and never attach it to a public bug report.

## What a backup contains

| Included | Not included |
| --- | --- |
| Every board: its name, languages, layout, quick answers, choices, folders, and favorites, in order, and which board is in use. | What was chosen. CareBridge keeps no history of it, and the recent choices of a board stay on the device. |
| Every choice: its words and phrases in each language, picture, color, and whether it is shown. | Earlier versions of the boards. |
| The photographs and recordings the boards use. | The [settings code](settings.md#protect-settings). |
| The settings for look, sound, touch, and the settings language, including the chosen voices. | Names, accounts, device or user identifiers, or file paths. |
| | The voices themselves. They belong to the device. |

A photograph or recording whose file is missing from the device cannot be exported. The export then goes ahead without it and says so.

On a device that lacks the chosen voice, CareBridge uses the device's usual one and says so under **Languages and voices**.

## File format

A version 3 backup is a ZIP file. The first entry, `backup.json`, holds the settings and boards. After it comes every photograph and recording the boards use.

```text
carebridge-backup-2026-01-31.zip
├── backup.json
└── media/
    ├── 9f64a747e1b97f131fabb6b447296c9b.jpg
    └── 5e1f4b2c0a7d43f6b8c91e2d3a4f5061.m4a
```

```json
{
  "format": "carebridge.board-backup",
  "schemaVersion": 3,
  "settings": {
    "display": {
      "highContrast": false,
      "darkBackground": false,
      "cardColors": true,
      "wordSize": "standard",
      "pictureSize": "standard",
      "cardContent": "both",
      "message": true,
      "reduceMotion": false
    },
    "sound": {
      "speech": true,
      "volume": "full",
      "pace": "standard",
      "vibration": true,
      "voices": {}
    },
    "touch": {
      "hold": "none",
      "repeatPause": "600"
    },
    "menuLanguage": "device"
  },
  "library": {
    "active": "board-1",
    "boards": [
      {
        "id": "board-1",
        "name": "My choices",
        "languages": {
          "shown": ["vi", "en"],
          "spoken": ["vi"],
          "vietnameseSelf": "none"
        },
        "layout": {
          "perPage": 12,
          "keepPlaces": true,
          "favorites": false,
          "recent": false,
          "clear": true
        },
        "favorites": [],
        "quickAnswers": [],
        "choices": [
          {
            "id": "water",
            "words": {
              "en": {"label": "Water", "phrase": "I want water."},
              "vi": {"label": "Nước", "phrase": "Muốn uống nước."}
            },
            "picture": {"symbol": "💧"},
            "color": "blue",
            "visible": true
          }
        ]
      }
    ]
  }
}
```

Every field is required unless noted, and no other field is allowed.

| Field | Rule |
| --- | --- |
| `format` | Exactly `"carebridge.board-backup"`. |
| `schemaVersion` | A whole number. `1`, `2`, and `3` are supported. A higher number is refused as a backup from a newer CareBridge. |
| `library.boards` | 1 to 12 boards with different ids. `active` is the id of one of them that has something to choose on its main page. |
| `name` | 1 to 40 characters. Only shown in settings. |
| `languages.shown`, `languages.spoken` | `"en"`, `"vi"`, or both, in order. |
| `layout.perPage` | `"all"`, or 1, 2, 3, 4, 6, 8, 9, 12, 16, 20, or 24. |
| `quickAnswers` | At most 4 choices. They cannot be folders. |
| `choices` | At most 24 in one place and 200 on one board. Their order is their order in the list. |
| `id` | Lowercase letters, digits, and hyphens, at most 40 characters, and only once on a board. |
| `words` | At least one of `en` and `vi`, each with a `label` of up to 24 and a `phrase` of up to 150 characters, trimmed, on one line, without control characters. `recording` is optional and names a file in `media/`. |
| `picture` | One of `{"icon": …}` (a built-in picture), `{"symbol": …}` (one emoji or letter), `{"photo": …, "whole": …}` (a file in `media/`, and whether all of it is shown), or `{}` for none. |
| `color` | A built-in color name. |
| `folder` | Optional: `says` (whether opening it also says the phrase) and `choices`. Folders can be 3 deep. |

Photographs and recordings are named after the first 128 bits of the SHA-256 hash of their content, so a damaged or exchanged file is noticed. Nothing in the ZIP is compressed. The same boards and settings always make exactly the same file.

### Earlier backups

Backups made by earlier versions of CareBridge were a JSON file alone, and still import.

- **Version 2** has high contrast and one board of up to 24 choices. The board replaces the boards on the device. Only high contrast changes among the settings.
- **Version 1** has only high contrast. The boards stay exactly as they are, and the confirmation says so.

## Import checks

Import reads the file as data only. Nothing in it is run, opened, or followed. The file is refused, and nothing changes, if it:

- is larger than 64 MiB, or its `backup.json` is larger than 8 MiB,
- is neither a ZIP that starts with `backup.json` nor a JSON file with the `format` value,
- has a `schemaVersion` that is missing, not a whole number, or not supported,
- has a missing, unknown, repeated, or wrongly typed field, or any value that breaks a rule above,
- lacks a photograph or recording a board uses, has one that no board uses, or has one whose content does not match its name, or
- differs in any byte from the ZIP CareBridge itself would write with these files. A backup that was unpacked and zipped again by another program is refused for this reason.

Only what comes after the end of the ZIP is not looked at. Some devices leave the end of a longer file there when a backup is saved over it.

## All or nothing

Import replaces the boards and settings; it never merges. The new photographs and recordings are stored first, then the present boards are kept as an earlier version. The new boards are written beside the present ones and take their place only once the settings are saved too. Nothing on screen changes before that. If a step fails, the boards and settings stay as they were. Import is refused while saved boards are still loading at startup.

Boards and settings are saved in two places. If the device turns off in the instant between the two, the new settings are there with the present boards. Nothing is lost, and importing the backup again completes it.

Export hands the complete file to the platform in one call. Whether an interrupted write can leave a partial file depends on the destination app; CareBridge never writes the file in pieces.

## Platform notes

Files are saved and opened through the system's document dialogs (the Storage Access Framework on Android, the document picker on iOS and iPadOS) using [`file_picker`](https://pub.dev/packages/file_picker). No storage or network permission is requested. If a cloud folder is chosen in those dialogs, that transfer is the caregiver's choice and is handled by the device, not CareBridge.

Moving to a new device without a backup file is possible on some devices. See [Privacy](privacy.md#the-devices-own-backups).
