# Privacy

CareBridge is designed so that communication stays on the device and works without a network.

## Summary

| Question | Answer |
| --- | --- |
| Is an account required? | No. |
| Does CareBridge's own code make network requests? | No. |
| Is there analytics, tracking, remote monitoring, or advertising? | No. |
| Is anything sent to an AI or cloud service? | No. |
| Does CareBridge keep a history of what was chosen? | No. See [What was chosen](#what-was-chosen). |
| Where are boards, photographs, and recordings? | Only in CareBridge's private storage on the device. |
| How do they get to another device? | In a file the caregiver exports and imports, or when the device itself is moved to a new one. See [Backup and restore](backup.md). |
| Can everything be deleted? | Yes, under **Start over** in settings, or by removing the app. |

CareBridge has no authentication, cloud synchronization, analytics, advertising, or AI features. Adding any of these would require an explicit product decision.

## What is kept on the device

| What | Until |
| --- | --- |
| Boards: names, words, phrases, pictures, layout, and order | A caregiver changes or deletes them. |
| Up to 20 earlier versions of the boards | Newer ones replace them, or a caregiver erases everything. |
| Photographs and recordings added to choices | CareBridge starts and no board or earlier version uses them any more. |
| Settings for look, sound, touch, and language | A caregiver changes or resets them. |
| The settings code, if there is one | A caregiver turns it off. |
| The last 12 choices on a board, only if its **Recent** button is on | The button is turned off, the board is deleted, or newer ones replace them. |

Everything is stored in files and preferences only CareBridge can read, unless the device is unlocked in a way that bypasses the system's protection. CareBridge does not encrypt it separately.

## What was chosen

Each accepted choice becomes an event with the choice, its phrase, and the time. Events are only in memory while CareBridge runs. They are never written to storage, shown, or sent, and they are gone when the app closes. There is no count, score, or report.

The one exception is the optional **Recent** button. When a caregiver turns it on, the ids of the last 12 choices are kept on the device so the page is still there after a restart. No times are kept with them. Turning it off deletes them. They are never part of a backup file.

## Photographs and recordings

- A photograph is taken with the system's camera or picked in the system's photo picker, only when a caregiver asks for one. CareBridge gets that one picture.
- CareBridge keeps a small new copy made from the picture's pixels alone, at most 768 pixels on its longer side. Details such as the place, time, and camera are not carried over.
- A recording is made only after a caregiver presses **Record a familiar voice** on the page of a choice, for at most 15 seconds, and is played instead of the device's voice.
- The original in the photo library is never changed.

The microphone is used only while recording, and the device asks for permission the first time. Taking a photo may need permission for the camera, depending on the device.

A photograph or recording that is no longer used, or was tried and not saved, is deleted the next time CareBridge starts, once no earlier version uses it either. While saved boards are damaged, nothing is deleted.

## Settings code

The optional code guards settings against being opened by accident. Only a salted hash of it is kept on the device. It is still not a security feature: four digits are quickly tried out, and anyone can remove the code by holding a button for ten seconds. Do not reuse a code that protects something else.

## The device's own backups

CareBridge asks the system to leave its files out of cloud backups. What the system does differs:

- **Android.** Nothing goes into a cloud backup. On Android 9 and later, everything moves along when a new device is set up directly from the old one.
- **iPhone and iPad.** Boards, earlier versions, photographs, and recordings are left out of iCloud and computer backups. Settings for look, sound, and touch, and the settings code, are kept in the system's preferences, which are part of the device's own backup if the person has turned that on. So is the board of an earlier CareBridge version, if it was never erased.

Removing CareBridge from a device erases everything in it. To keep the boards safe, export a [backup file](backup.md).

## Network access

CareBridge's own code makes no network requests.

The release Android build requests no internet permission, and CI fails if that changes. Debug and profile builds include it only because Flutter's development tools need it to connect to the running app.

## Text-to-speech

CareBridge's speech package, [`flutter_tts`](https://pub.dev/packages/flutter_tts), passes each phrase to the operating system's text-to-speech engine. CareBridge leaves out voices the system marks as needing a network, and does not offer them in settings.

Whether the system's engine uses network services is decided by the device and its settings, not by CareBridge. It should not be assumed to be offline on every device.
