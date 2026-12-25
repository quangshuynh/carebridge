// How touch is read: how long to hold, and when the same choice counts again.
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _list = Key('touch-list');

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;
  late FakeSpeechService speech;
  late DateTime time;
  setUp(() {
    store = FakePreferencesStore();
    speech = FakeSpeechService();
    time = DateTime.utc(2026, 9, 20);
  });

  Future<void> openTouch(
    WidgetTester tester, {
    MenuLanguage menuLanguage = MenuLanguage.english,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    store.saved ??= Preferences(menuLanguage: menuLanguage);
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      store: store,
      speech: speech,
      now: () => time,
    );
    await openFromSettings(tester, const Key('settings-touch'));
  }

  testWidgets('what is picked can be tried at the end of the page', (
    tester,
  ) async {
    await openTouch(tester);
    await tapIn(tester, _list, const Key('hold-time-1000'));
    final count = find.byKey(const Key('touch-tried'));
    await reveal(tester, _list, count);
    Future<void> hold(Duration duration) async {
      final finger = await tester.startGesture(
        tester.getCenter(inList(_list, choiceFinder('food'))),
      );
      await tester.pump(duration);
      await finger.up();
      await tester.pumpAndSettle();
    }

    await hold(const Duration(milliseconds: 700));
    expect(tester.widget<Text>(count).data, 'Not chosen yet');
    await hold(const Duration(milliseconds: 1100));
    expect(tester.widget<Text>(count).data, 'Chosen once');
    expect(speech.requests, isEmpty);
  });

  for (final (key, hold, name) in const [
    ('hold-time-none', HoldTime.none, 'Choose at once'),
    ('hold-time-300', HoldTime.short, 'Hold for 0.3 seconds'),
    ('hold-time-600', HoldTime.medium, 'Hold for 0.6 seconds'),
    ('hold-time-1000', HoldTime.long, 'Hold for 1 second'),
    ('hold-time-2000', HoldTime.longest, 'Hold for 2 seconds'),
  ]) {
    testWidgets('"$name" is saved, named on the first page, and still chosen '
        'after a restart', (tester) async {
      // Each starts from another one, so that picking it changes something.
      store.saved = Preferences(
        touch: TouchPreferences(
          hold: hold == HoldTime.none ? HoldTime.longest : HoldTime.none,
        ),
      );
      await openTouch(tester);
      expect(isChosen(tester, key), isFalse);
      expect(textIn(key, name), findsOneWidget);
      await tapIn(tester, _list, Key(key));
      expect(isChosen(tester, key), isTrue);
      expect(store.saved!.touch, TouchPreferences(hold: hold));

      await tester.pumpWidget(const SizedBox());
      await openTouch(tester);
      expect(isChosen(tester, key), isTrue);
      await goBack(tester);
      expect(textIn('settings-touch', name), findsOneWidget);
    });
  }

  for (final (key, pause, name) in const [
    ('repeat-pause-none', RepeatPause.none, 'Every tap counts'),
    ('repeat-pause-600', RepeatPause.standard, 'Counts after 0.6 seconds'),
    ('repeat-pause-1000', RepeatPause.one, 'Counts after 1 second'),
    ('repeat-pause-2000', RepeatPause.two, 'Counts after 2 seconds'),
    ('repeat-pause-5000', RepeatPause.five, 'Counts after 5 seconds'),
  ]) {
    testWidgets('"$name" is saved, used on the board at once, and still '
        'chosen after a restart', (tester) async {
      store.saved = Preferences(
        touch: TouchPreferences(
          repeatPause: pause == RepeatPause.none
              ? RepeatPause.five
              : RepeatPause.none,
        ),
      );
      await openTouch(tester);
      await reveal(tester, _list, find.byKey(Key(key)));
      expect(isChosen(tester, key), isFalse);
      expect(textIn(key, name), findsOneWidget);
      await tapIn(tester, _list, Key(key));
      expect(isChosen(tester, key), isTrue);
      expect(store.saved!.touch, TouchPreferences(repeatPause: pause));

      await leaveSettings(tester);
      Future<int> timesSaidAfter(Duration wait) async {
        time = time.add(wait);
        await tester.tap(choiceFinder('food'));
        await tester.pump();
        return speech.requests.length;
      }

      expect(await timesSaidAfter(Duration.zero), 1);
      if (pause != RepeatPause.none) {
        const almost = Duration(milliseconds: 1);
        expect(await timesSaidAfter(pause.duration - almost), 1);
      }
      expect(await timesSaidAfter(pause.duration), 2);

      await tester.pumpWidget(const SizedBox());
      await openTouch(tester);
      await reveal(tester, _list, find.byKey(Key(key)));
      expect(isChosen(tester, key), isTrue);
    });
  }

  testWidgets('the usual options say so and are the ones chosen at first', (
    tester,
  ) async {
    await openTouch(tester);
    for (final key in ['hold-time-none', 'repeat-pause-600']) {
      await reveal(tester, _list, find.byKey(Key(key)));
      expect(isChosen(tester, key), isTrue, reason: key);
      expect(
        tester.getSemantics(find.byKey(Key(key))).label,
        contains('The usual setting.'),
      );
    }
    expect(store.saveCount, 0);
  });

  testWidgets('seconds are written the way each language writes them', (
    tester,
  ) async {
    await openTouch(tester, menuLanguage: MenuLanguage.vietnamese);
    expect(textIn('hold-time-300', 'Giữ 0,3 giây'), findsOneWidget);
    await reveal(tester, _list, find.byKey(const Key('repeat-pause-600')));
    expect(textIn('repeat-pause-600', 'Sau 0,6 giây mới tính'), findsOneWidget);
  });

  testWidgets('a setting that cannot be saved is used until CareBridge is '
      'closed', (tester) async {
    store.saveError = StateError('disk full');
    await openTouch(tester);
    await tapIn(tester, _list, const Key('hold-time-1000'));
    expect(isChosen(tester, 'hold-time-1000'), isTrue);
    await goBack(tester);
    expect(textIn('settings-touch', 'Hold for 1 second'), findsOneWidget);
    expect(
      careBridge(tester).preferences.preferences.touch.hold,
      HoldTime.long,
    );
    expect(store.saved!.touch, const TouchPreferences());
  });

  testWidgets('everything can be set with a keyboard', (tester) async {
    await openTouch(tester);
    Future<void> press(LogicalKeyboardKey key, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }
    }

    // The arrow back, then the holding times in order.
    await press(LogicalKeyboardKey.tab, times: 3);
    expect(hasFocus(tester, const Key('hold-time-300')), isTrue);
    await press(LogicalKeyboardKey.enter);
    expect(store.saved!.touch.hold, HoldTime.short);
    await press(LogicalKeyboardKey.tab, times: 4);
    expect(hasFocus(tester, const Key('repeat-pause-none')), isTrue);
    await press(LogicalKeyboardKey.space);
    expect(store.saved!.touch.repeatPause, RepeatPause.none);
  });

  group('layout', () => testEveryLayout(_list, open: openTouch));
}
