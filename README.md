<p align="center">
  <img src="docs/images/carebridge-logo.png" alt="CareBridge" width="256">
</p>

<p align="center">
  <a href="https://github.com/quangshuynh/carebridge/actions/workflows/ci.yml">
    <img src="https://github.com/quangshuynh/carebridge/actions/workflows/ci.yml/badge.svg" alt="CI">
  </a>
  <a href="https://github.com/quangshuynh/carebridge/actions/workflows/docs.yml">
    <img src="https://github.com/quangshuynh/carebridge/actions/workflows/docs.yml/badge.svg" alt="Docs">
  </a>
  <a href="https://flutter.dev/">
    <img src="https://img.shields.io/badge/Flutter-stable-02569B?logo=flutter&logoColor=white" alt="Flutter">
  </a>
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-Apache%202.0-green.svg" alt="Apache 2.0 License">
  </a>
</p>

# CareBridge

CareBridge is a local-first communication app. It helps nonverbal people say everyday things to the people around them, through large pictures, words, and spoken phrases in English and Vietnamese.

<p align="center">
  <img src="docs/images/screenshots/phone-portrait-selected.png" alt="CareBridge on a phone in portrait with Drink selected" height="420">
  &nbsp;
  <img src="docs/images/screenshots/everyday-tablet.png" alt="A larger board in English and Vietnamese on a tablet, with folders and the quick answers Yes, No, Stop, and Help. More is selected." height="420">
</p>

## What it does

- **Says a phrase at one tap.** The choice is marked, its picture and phrase are shown, and the phrase is spoken. The voice can be stopped, and another choice replaces the message at once.
- **Fits one person.** Caregivers set up boards with their own words, photographs, drawings, or emoji, in folders, with quick answers such as yes, no, stop, and help. Every choice can keep its place when others are added or hidden.
- **Speaks English and Vietnamese**, on the board and in settings, alone or together, with a voice of the device or a recording of someone familiar.
- **Adapts.** Text and picture size, high contrast, dark background, less motion, volume, speed, vibration, holding before a choice counts, and ignoring repeats are all settings.
- **Forgives mistakes.** Changes can be undone, earlier versions brought back, and everything saved to a backup file. Settings open only after a deliberate hold, with an optional code.
- **Works offline** with no account. CareBridge has no cloud service, analytics, or advertising. Photographs, recordings, and boards leave the device only in a backup that you save.

New installations start with six choices: Food, Drink, Drive, Help, Rest, and Finished. They are a starting point, not a recommendation for anyone in particular.

CareBridge is not a medical device, diagnostic tool, or treatment, and it does not replace professional AAC assessment. A selection communicates only its configured phrase.

## Status and platforms

CareBridge is prepared for real-world usability testing. It is not ready to be someone's only way to communicate. It targets **Android, iOS, and iPadOS**. CI builds all three, but testing on physical devices and a review of the Vietnamese by a fluent speaker are still outstanding. See [Status and next steps](https://quangshuynh.github.io/carebridge/roadmap/).

## Quick start

With the stable [Flutter SDK](https://docs.flutter.dev/get-started/install) installed:

```sh
flutter pub get
flutter run
flutter test
```

iPhone and iPad builds require macOS with Xcode. See [Getting started](https://quangshuynh.github.io/carebridge/getting-started/) for device setup, and for [updating the app on someone's device](https://quangshuynh.github.io/carebridge/getting-started/#put-it-on-someones-device) without losing their boards.

## Documentation

The full documentation is at **[quangshuynh.github.io/carebridge](https://quangshuynh.github.io/carebridge/)**:

- [Trying CareBridge at home](https://quangshuynh.github.io/carebridge/family-guide/), a guide for families, also in [Vietnamese](https://quangshuynh.github.io/carebridge/family-guide-vi/)
- [Communicator board](https://quangshuynh.github.io/carebridge/communicator-board/): exact interaction behavior
- [Customizing boards](https://quangshuynh.github.io/carebridge/customizing-choices/), [Settings](https://quangshuynh.github.io/carebridge/settings/), and [English and Vietnamese](https://quangshuynh.github.io/carebridge/languages/)
- [Backup and restore](https://quangshuynh.github.io/carebridge/backup/): what a backup contains and its file format
- [Accessibility](https://quangshuynh.github.io/carebridge/accessibility/) and [Privacy](https://quangshuynh.github.io/carebridge/privacy/)
- [Architecture](https://quangshuynh.github.io/carebridge/architecture/) and [Contributing](https://quangshuynh.github.io/carebridge/contributing/)
- [Device validation](https://quangshuynh.github.io/carebridge/device-validation/) checklist

The source for these pages is in [`docs/`](docs/).

## Contributing

Issues and focused pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

CareBridge is licensed under the [Apache License 2.0](LICENSE).
