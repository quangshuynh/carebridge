import 'package:carebridge/app.dart';
import 'package:carebridge/application/board_controller.dart';
import 'package:carebridge/application/care_bridge.dart';
import 'package:carebridge/presentation/care_bridge_theme.dart';
import 'package:carebridge/presentation/communication_board_screen.dart';
import 'package:carebridge/presentation/widgets/settings_hold_button.dart';
import 'package:carebridge/services/backup_files.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:carebridge/services/care_bridge_services.dart';
import 'package:carebridge/services/media_store.dart';
import 'package:carebridge/services/photo_source.dart';
import 'package:carebridge/services/preferences_store.dart';
import 'package:carebridge/services/recent_choices_store.dart';
import 'package:carebridge/services/settings_code_store.dart';
import 'package:carebridge/services/voice_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_speech_service.dart';
import 'fake_tactile_feedback.dart';

/// Pumps the whole app at a phone size by default.
Future<void> pumpCareBridge(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeViewPadding padding = FakeViewPadding.zero,
  FakeSpeechService? speech,
  FakeTactileFeedback? haptics,
  PreferencesStore? store,
  SettingsCodeStore? codeStore,
  BackupFiles? backupFiles,
  BoardLibraryStore? boardStore,
  RecentChoicesStore? recentStore,
  MediaStore? media,
  PhotoSource? photos,
  VoiceRecorder? recorder,
  DateTime Function()? now,
  bool systemHighContrast = false,
  bool disableAnimations = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = padding;
  tester.view.viewPadding = padding;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(
        highContrast: systemHighContrast,
        disableAnimations: disableAnimations,
      );
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(
    CareBridgeApp(
      services: CareBridgeServices(
        speech: speech ?? FakeSpeechService(),
        tactileFeedback: haptics,
        preferences: store,
        settingsCode: codeStore,
        boards: boardStore,
        recentChoices: recentStore,
        media: media,
        photos: photos,
        recorder: recorder,
        backupFiles: backupFiles,
      ),
      now: now,
    ),
  );
  // Lets saved preferences and boards load, as they do just after launch.
  await tester.pump();
}

Finder choiceFinder(String id) => find.byKey(Key('choice-$id'));

/// The app behind the screens.
CareBridge careBridge(WidgetTester tester) => tester
    .widget<CommunicationBoardScreen>(
      find.byType(CommunicationBoardScreen, skipOffstage: false),
    )
    .app;

BoardController boardController(WidgetTester tester) =>
    careBridge(tester).board;

CareBridgePalette paletteOnBoard(WidgetTester tester) => CareBridgePalette.of(
  tester.element(find.byKey(const Key('communication-grid'))),
);

/// Holds the settings button for as long as it requires.
Future<void> holdSettingsButton(WidgetTester tester) async {
  final gesture = await tester.startGesture(
    tester.getCenter(find.byKey(const Key('settings-button'))),
  );
  await tester.pump(
    SettingsHoldButton.holdDuration +
        careBridge(tester).preferences.preferences.touch.hold.duration,
  );
  await gesture.up();
  await tester.pumpAndSettle();
}

Future<void> returnToBoard(WidgetTester tester) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
  await tester.tap(find.byKey(const Key('settings-done')));
  await tester.pumpAndSettle();
}
