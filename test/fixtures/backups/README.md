# Backup fixtures

One backup file for each version of the format, as that version writes it.
The tests in `test/domain/backup/` open them to make sure that a backup a
caregiver saved long ago can still be imported.

All content is made up. Nothing here is about a real person or device, and the
photograph and the recording are only four bytes each.

| File | What it holds |
| --- | --- |
| `version-1.json` | Settings only: high contrast is on. |
| `version-2.json` | High contrast, and one board with an edited, a moved, a hidden, and two added choices. |
| `version-3.zip` | Every setting changed from its default, and two boards that use everything a board can hold, with a photograph and a recording. |

Do not change these files to make a test pass. When a test about them fails,
backups that people already have can no longer be imported. A new version of
the format gets a file of its own.
