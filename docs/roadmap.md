# Status and next steps

What CareBridge has, what has not been checked, and what could come next. Priorities follow what families observe, not a fixed plan.

## What has been checked

Checked by automated tests on every change: the rules of boards and storage, backups, speech and touch behavior with stand-ins for the device, screen-reader labels, contrast, and layouts for phones and tablets in both languages. CI also makes debug and release builds for Android and iOS.

## What has not been checked

These are open, and nobody should assume that they work:

- **Physical devices.** No part of the [device validation checklist](device-validation.md) has been completed. That includes speech, recording, the camera, haptics, screen readers, switches, and backups between devices.
- **The Vietnamese.** The words on boards and in settings, the [Vietnamese family guide](family-guide-vi.md){ lang="vi" hreflang="vi" }, and the permission texts need to be read by fluent speakers, Southern ones first.
- **Use by communicators.** CareBridge has not been validated with anyone. It makes no claim about what it can do for a person.

## Known limits

- CareBridge does not know which regional accent a voice has. The systems do not say.
- Words that a caregiver wrote are not translated.
- Choices are only moved with buttons, not by dragging.
- One device is one set of boards. To use a board on another device, export and import a backup.
- A photograph taken with the camera is lost if Android closes CareBridge while the camera is open. Everything already saved stays.
- An import replaces all boards. It cannot add one board to those that are there.
- There is no message made of several choices.
- There is no published app and no signing key. On Android, an update has to be built on the same computer as the app it replaces. See [Put it on someone's device](getting-started.md#put-it-on-someones-device).
- Android builds warn that a later version of Flutter will refuse the way [`flutter_tts`](https://pub.dev/packages/flutter_tts) 4.2.5, the newest version, is built. Look for a newer one before moving to a new Flutter version.

## Next: real devices and real words

The recommended next interval is validation, not features.

**Goal.** Know that what exists works on the devices a family has, with words a family would use.

**Done when:**

1. The [device validation checklist](device-validation.md) has been gone through on at least one Android phone, one Android tablet, and one iPhone or iPad, and every result is written down, including the ones that failed.
2. Every failure that keeps someone from communicating, stopping the voice, or refusing is fixed, with a test where one is possible.
3. At least two fluent speakers, at least one of them from a Southern Vietnamese family, have read all Vietnamese words, and their corrections are in. The note on [English and Vietnamese](languages.md) says who reviewed it only if they agree.
4. A backup with photographs and recordings has moved from Android to iPhone or iPad and back without a difference.
5. TalkBack, VoiceOver, and one switch have each been used to choose, stop, open a folder, and go back.
6. A family has used the [guide](family-guide.md) at least once, and what they found unclear in it is corrected.
7. Android release builds are signed with a key of the project's own, kept outside the repository, so that updates do not depend on one computer.

## Later, if families ask for it

- Adding a single board from a backup to those that are there
- Printing a board on paper, for when a device is empty, broken, or not wanted
- Saying several choices one after another
- Recovering a photograph after Android closed the app

Accounts, cloud sync, analytics, advertising, and AI features are not planned. Each would need an explicit product decision.
