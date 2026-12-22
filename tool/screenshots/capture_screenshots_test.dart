// Regenerates the documentation screenshots in docs/images/screenshots/.
//
// Run from the repository root:
//   flutter test tool/screenshots/capture_screenshots_test.dart
//
// The real app is rendered by Flutter's test renderer with the Roboto and
// Material Icons fonts bundled in the Flutter SDK, so text and icons are
// real. There is no device status bar, navigation bar, or notch; safe-area
// insets are zero. Emoji belong to the device and are missing here, so no
// picture shows any.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:carebridge/app.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/board_harness.dart';
import '../../test/support/editor_harness.dart';
import '../../test/support/fake_board_library_store.dart';
import '../../test/support/fake_media_store.dart';
import '../../test/support/fake_photo_source.dart';
import '../../test/support/fake_preferences_store.dart';
import '../../test/support/fake_voice_recorder.dart';
import '../../test/support/sdk_fonts.dart';
import '../../test/support/settings_harness.dart';

const _outputDirectory = 'docs/images/screenshots';
const _phone = Size(390, 844);
const _phoneSideways = Size(844, 390);
const _tablet = Size(820, 1180);
const _tabletSideways = Size(1180, 820);

const _englishFirst = [BoardLanguage.english, BoardLanguage.vietnamese];
const _vietnameseFirst = [BoardLanguage.vietnamese, BoardLanguage.english];

void main() {
  setUpAll(loadSdkFonts);

  // The six choices CareBridge starts with.
  for (final (name, size, choice, display) in const [
    ('phone-portrait-initial', _phone, null, DisplayPreferences()),
    ('phone-portrait-selected', _phone, 'drink', DisplayPreferences()),
    (
      'phone-portrait-high-contrast',
      _phone,
      'drink',
      DisplayPreferences(highContrast: true),
    ),
    ('phone-landscape-selected', _phoneSideways, 'help', DisplayPreferences()),
    ('tablet-portrait-selected', _tablet, 'rest', DisplayPreferences()),
    (
      'tablet-landscape-selected',
      _tabletSideways,
      'food',
      DisplayPreferences(),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await pumpCareBridge(
        tester,
        size: size,
        store: FakePreferencesStore(Preferences(display: display)),
      );
      await _capture(tester, name, choices: [?choice]);
    });
  }

  // The larger ready-made board.
  for (final (name, size, languages, choices, display) in const [
    (
      'everyday-tablet',
      _tabletSideways,
      _englishFirst,
      ['more'],
      DisplayPreferences(),
    ),
    (
      'everyday-tablet-dark',
      _tabletSideways,
      _englishFirst,
      ['break'],
      DisplayPreferences(darkBackground: true),
    ),
    (
      'everyday-phone-vietnamese',
      _phone,
      _vietnameseFirst,
      ['no'],
      DisplayPreferences(),
    ),
    (
      'everyday-phone-folder',
      _phone,
      _englishFirst,
      ['activities', 'music'],
      DisplayPreferences(),
    ),
  ]) {
    testWidgets(name, (tester) async {
      await _pumpEverydayBoard(tester, size, languages, display);
      await _capture(tester, name, choices: choices);
    });
  }

  for (final (name, open) in [
    ('settings', holdSettingsButton),
    (
      'settings-look',
      (WidgetTester tester) =>
          openFromSettings(tester, const Key('settings-look')),
    ),
    (
      'settings-choice',
      (WidgetTester tester) async {
        await openEditor(tester);
        await openChoice(tester, 'food');
        await tapIn(tester, detailList, const Key('choice-edit'));
      },
    ),
  ]) {
    testWidgets(name, (tester) async {
      await _pumpEverydayBoard(
        tester,
        _phone,
        _englishFirst,
        const DisplayPreferences(),
      );
      await open(tester);
      await _capture(tester, name);
    });
  }
}

Future<void> _pumpEverydayBoard(
  WidgetTester tester,
  Size size,
  List<BoardLanguage> languages,
  DisplayPreferences display,
) {
  final board = ReadyMadeBoards.build(
    ReadyMadeBoard.everyday,
    name: 'Home',
    languages: BoardLanguages(shown: languages, spoken: languages),
    self: VietnameseSelf.con,
  );
  final library = ReadyMadeBoards.originalLibrary().withAdded(board);
  var time = DateTime.utc(2026);
  return pumpCareBridge(
    tester,
    size: size,
    store: FakePreferencesStore(Preferences(display: display)),
    boardStore: FakeBoardLibraryStore(
      library.withActive(library.boards.last.id),
    ),
    media: FakeMediaStore(),
    photos: FakePhotoSource(),
    recorder: FakeVoiceRecorder(),
    // A page that has just opened gives time to look before a choice counts.
    now: () => time = time.add(const Duration(seconds: 1)),
  );
}

/// Makes each of [choices] and saves a picture of the screen.
Future<void> _capture(
  WidgetTester tester,
  String name, {
  List<String> choices = const [],
}) async {
  for (final choice in choices) {
    await tester.tap(choiceFinder(choice));
    await tester.pumpAndSettle();
  }
  var screen = tester.renderObject(find.byType(CareBridgeApp));
  while (!screen.isRepaintBoundary) {
    screen = screen.parent!;
  }
  final layer = screen.debugLayer! as OffsetLayer;
  final area = screen.paintBounds;
  await tester.runAsync(() async {
    final image = await layer.toImage(area, pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File('$_outputDirectory/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}
