# Getting started

This page covers running CareBridge from source on an emulator, simulator, or physical device. There is no download in an app store yet.

!!! note "Deployment is not validation"
    These steps install a development build. Following them does not mean the current build has passed physical-device testing. Use the [device validation checklist](device-validation.md) when testing on real hardware.

## Prerequisites

- The current stable [Flutter SDK](https://docs.flutter.dev/get-started/install). The project requires Dart 3.13.4 or later, which recent stable Flutter releases include.
- Git.
- For Android: Android Studio or the Android command-line tools, and a JDK. CI builds with Temurin 17.
- For iPhone and iPad: a Mac with Xcode. See [Apple devices](#apple-devices).

Run `flutter doctor` and resolve anything it reports for the platforms you plan to use.

## Clone and run

```sh
git clone https://github.com/quangshuynh/carebridge.git
cd carebridge
flutter pub get
flutter run
```

`flutter run` picks a connected device or asks you to choose one. List devices with `flutter devices` and pass one explicitly with `-d <device-id>`.

## Run the tests

```sh
flutter test
```

The full set of checks that CI runs is listed in [Contributing](contributing.md#development-checks).

## Android devices

1. Enable developer options and USB debugging on the device.
2. Connect it by USB and accept the debugging prompt if one appears.
3. Confirm the device is listed, then run the app:

```sh
flutter devices
flutter run -d <android-device-id>
```

You can build and deploy Android from Windows, macOS, or Linux.

## Apple devices

iOS and iPadOS builds require macOS with Xcode. They cannot be built or deployed from Windows or Linux.

1. On a Mac, install Flutter and Xcode.
2. Open `ios/Runner.xcworkspace` in Xcode, select the **Runner** target, and choose a development team under **Signing & Capabilities**.
3. Connect the iPhone or iPad and trust the computer. Apple may also require you to enable Developer Mode on the device.
4. Confirm the device is listed, then run the app:

```sh
flutter devices
flutter run -d <apple-device-id>
```

The project targets iOS 15.0 and later.

## Put it on someone's device

`flutter run` is for development. It installs a debug build, which is slower, and which an iPhone or iPad does not open from its home screen. Someone who uses CareBridge needs a release build.

!!! danger "Updating can erase everything"
    Removing CareBridge from a device erases all its boards, photographs, and recordings. `flutter install` always removes the old app first. `flutter run` does so on Android if the app there was built on another computer. Neither asks.

    [Save a backup](backup.md) before every update, keep it somewhere other than the device, and install only as described here.

**Android**

```sh
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

`adb` comes with the Android SDK Platform-Tools. With `-r` it replaces the app and keeps what is stored in it.

The project has no signing key of its own yet, so a build is signed with the debug key of the computer that made it, and Android accepts an update only with the same key. If the app was built on another computer, `adb` refuses and changes nothing. Then save a backup, remove the app, install the new one, and import the backup.

**iPhone and iPad**

```sh
flutter run --release -d <apple-device-id>
```

The app then opens from the home screen without the Mac. With a free Apple account it stops opening after seven days and has to be installed again from the Mac. With a paid developer account that takes about a year. Write the date down, so that the board does not stop opening when someone needs it.

## Platform limitations

- Only Android, iOS, and iPadOS are supported. The repository contains no web or desktop platform projects.
- CI compiles debug and release builds for Android and iOS, the ones for iOS unsigned. These are build checks only. They do not install or run the app on a device.
- Emulators and simulators often have no Vietnamese voice, camera, or microphone. Use a physical device to try those.
- Speech uses the device's own text-to-speech engine. Voice quality, available voices, and offline behavior vary by device and settings. See [Privacy](privacy.md#text-to-speech).
