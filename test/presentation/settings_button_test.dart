// The button that leaves the board for settings: easy for someone who means
// to, and not opened by a tap, a resting hand, or a key pressed in passing.
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/fake_preferences_store.dart';
import '../support/sdk_fonts.dart';

final _button = find.byKey(const Key('settings-button'));
final _settings = find.byKey(const Key('settings-list'));

double _progress(WidgetTester tester) => tester
    .widget<CircularProgressIndicator>(
      find.descendant(
        of: _button,
        matching: find.byType(CircularProgressIndicator),
      ),
    )
    .value!;

Future<void> _focusButton(WidgetTester tester) async {
  for (var i = 0; i < 7; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
  }
}

void main() {
  setUpAll(loadSdkFonts);

  testWidgets('shows how long to hold it', (tester) async {
    await pumpCareBridge(tester);
    expect(_progress(tester), 0);
    final gesture = await tester.startGesture(tester.getCenter(_button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_progress(tester), closeTo(0.5, 0.05));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(_progress(tester), 0);
    expect(_settings, findsNothing);
  });

  testWidgets('shows a still sign instead of a moving one with reduced '
      'motion', (tester) async {
    await pumpCareBridge(
      tester,
      store: FakePreferencesStore(
        const Preferences(display: DisplayPreferences(reducesMotion: true)),
      ),
    );
    final gesture = await tester.startGesture(tester.getCenter(_button));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_progress(tester), 1);
    await tester.pump(const Duration(milliseconds: 400));
    expect(_progress(tester), 1);
    expect(_settings, findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('always takes a second longer than a choice does', (
    tester,
  ) async {
    for (final hold in HoldTime.values) {
      await pumpCareBridge(
        tester,
        store: FakePreferencesStore(
          Preferences(touch: TouchPreferences(hold: hold)),
        ),
      );
      // The touch this communicator makes for every choice.
      final gesture = await tester.startGesture(tester.getCenter(_button));
      await tester.pump(hold.duration);
      await tester.pump(const Duration(milliseconds: 950));
      expect(_settings, findsNothing, reason: hold.name);
      await tester.pump(const Duration(milliseconds: 50));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_settings, findsOneWidget, reason: hold.name);
      await tester.pumpWidget(const SizedBox());
    }
  });

  for (final key in [LogicalKeyboardKey.enter, LogicalKeyboardKey.space]) {
    testWidgets('opens by holding ${key.keyLabel.trim()}, not by pressing '
        'it', (tester) async {
      await pumpCareBridge(tester);
      await _focusButton(tester);
      await tester.sendKeyEvent(key);
      await tester.pump(const Duration(seconds: 2));
      expect(_settings, findsNothing);

      await tester.sendKeyDownEvent(key);
      await tester.pump(const Duration(milliseconds: 900));
      expect(_settings, findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.sendKeyUpEvent(key);
      await tester.pumpAndSettle();
      expect(_settings, findsOneWidget);
    });
  }

  testWidgets('two keys that overlap open nothing once both are let go', (
    tester,
  ) async {
    await pumpCareBridge(tester);
    await _focusButton(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(_settings, findsNothing);
  });

  testWidgets('a key held while moving on opens nothing', (tester) async {
    await pumpCareBridge(tester);
    await _focusButton(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(milliseconds: 300));
    primaryFocus!.previousFocus();
    await tester.pump(const Duration(seconds: 2));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(_settings, findsNothing);
  });
}
