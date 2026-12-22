// The optional code asked for before settings open: a guard against opening
// them by accident that never locks anyone out.
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_settings_code_store.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _codePage = Key('settings-code-list');
const _status = Key('settings-code-status');
const _words = Key('code-words');
const _dots = Key('code-dots');
const _hold = Key('code-hold');

void main() {
  setUpAll(loadSdkFonts);

  late FakeSettingsCodeStore store;

  setUp(() => store = FakeSettingsCodeStore('1234'));

  Future<void> start(WidgetTester tester) =>
      pumpCareBridge(tester, codeStore: store);

  /// Presses the settings button, which then asks for the code.
  Future<void> openPad(WidgetTester tester) async {
    await start(tester);
    await holdSettingsButton(tester);
  }

  Future<void> enter(WidgetTester tester, String digits) async {
    for (final digit in digits.split('')) {
      await tester.tap(find.byKey(Key('code-key-$digit')));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  String digitsHeard(WidgetTester tester) =>
      tester.getSemantics(find.byKey(_dots)).label;

  final pad = find.byKey(_dots);
  final settings = find.byKey(settingsList);
  final board = find.byKey(const Key('communication-grid'));

  testWidgets('settings open at once without a code, and also when it cannot '
      'be read', (tester) async {
    store.loadError = StateError('unreadable');
    await openPad(tester);
    expect(settings, findsOneWidget);
    expect(pad, findsNothing);
  });

  group('the page that asks for the code', () {
    testWidgets('opens settings with the right one; going back then leads to '
        'the board', (tester) async {
      await openPad(tester);
      expect(settings, findsNothing);
      expect(find.text('Enter the code to open settings.'), findsOneWidget);
      await enter(tester, '1234');
      expect(settings, findsOneWidget);
      expect(pad, findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(board, findsOneWidget);
      // It is asked for every time.
      await holdSettingsButton(tester);
      expect(pad, findsOneWidget);
    });

    testWidgets('says so calmly after a wrong one and starts again, however '
        'often', (tester) async {
      await openPad(tester);
      for (var attempt = 0; attempt < 12; attempt++) {
        await enter(tester, '4321');
        expect(find.text('That is not the code. Try again.'), findsOneWidget);
        expect(digitsHeard(tester), '0 of 4 digits entered');
      }
      // The words stay only until the next digit.
      await enter(tester, '1');
      expect(find.text('That is not the code. Try again.'), findsNothing);
      await enter(tester, '234');
      expect(settings, findsOneWidget);
    });

    testWidgets('has a way back to the board', (tester) async {
      await openPad(tester);
      await tester.tap(find.byKey(const Key('code-leave')));
      await tester.pumpAndSettle();
      expect(board, findsOneWidget);
    });

    testWidgets('deletes the last digit', (tester) async {
      await openPad(tester);
      await tester.tap(find.byKey(const Key('code-delete')));
      await enter(tester, '129');
      await tester.tap(find.byKey(const Key('code-delete')));
      await enter(tester, '34');
      expect(settings, findsOneWidget);
    });

    testWidgets('tells a screen reader how many digits there are, never '
        'which', (tester) async {
      final semantics = tester.ensureSemantics();
      await openPad(tester);
      await enter(tester, '12');
      expect(
        tester.getSemantics(pad),
        isSemantics(label: '2 of 4 digits entered', isLiveRegion: true),
      );
      expect(
        tester.getSemantics(
          find.descendant(
            of: find.byKey(const Key('code-delete')),
            matching: find.byType(OutlinedButton),
          ),
        ),
        isSemantics(label: 'Delete the last digit', isButton: true),
      );
      await enter(tester, '99');
      // Now the words are what is new.
      expect(
        tester.getSemantics(find.byKey(_words)),
        isSemantics(
          label: 'That is not the code. Try again.',
          isLiveRegion: true,
        ),
      );
      expect(tester.getSemantics(pad), isSemantics(isLiveRegion: false));
      semantics.dispose();
    });

    testWidgets('takes digits from a keyboard, each press once', (
      tester,
    ) async {
      await openPad(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.digit1);
      await tester.sendKeyEvent(LogicalKeyboardKey.digit9);
      await tester.pump();
      expect(digitsHeard(tester), '2 of 4 digits entered');
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      for (final key in [
        LogicalKeyboardKey.digit2,
        LogicalKeyboardKey.digit3,
        LogicalKeyboardKey.digit4,
      ]) {
        await tester.sendKeyEvent(key);
      }
      await tester.pumpAndSettle();
      expect(settings, findsOneWidget);
    });

    testWidgets('can be used with Tab and Enter, and digits still count '
        'then', (tester) async {
      await openPad(tester);
      await tabTo(tester, const Key('code-key-1'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(digitsHeard(tester), '1 of 4 digits entered');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit2);
      await tester.pump();
      expect(digitsHeard(tester), '2 of 4 digits entered');
    });

    testWidgets('keeps the digits when the device is turned', (tester) async {
      await openPad(tester);
      await enter(tester, '12');
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(digitsHeard(tester), '2 of 4 digits entered');
      await enter(tester, '34');
      expect(settings, findsOneWidget);
    });

    for (final (name, size, padding) in [
      (
        'a small phone between its bars',
        const Size(320, 568),
        const FakeViewPadding(top: 24, bottom: 48),
      ),
      (
        'a small phone held sideways',
        const Size(568, 320),
        FakeViewPadding.zero,
      ),
      (
        'a phone held sideways',
        const Size(844, 390),
        const FakeViewPadding(left: 47, right: 47, bottom: 21),
      ),
      ('a tablet', const Size(1024, 1366), const FakeViewPadding(top: 24)),
      ('a tablet held sideways', const Size(1366, 1024), FakeViewPadding.zero),
    ]) {
      for (final language in [MenuLanguage.english, MenuLanguage.vietnamese]) {
        testWidgets('has large keys that all fit and never move on $name with '
            'doubled text in ${language.name}', (tester) async {
          await pumpCareBridge(
            tester,
            size: size,
            textScale: 2,
            padding: padding,
            codeStore: store,
            store: FakePreferencesStore(Preferences(menuLanguage: language)),
          );
          await holdSettingsButton(tester);
          expect(find.byType(Scrollable), findsNothing);
          Map<String, Rect> places() => {
            for (final id in [
              for (var digit = 0; digit <= 9; digit++) 'key-$digit',
              'delete',
              'forgotten',
              'leave',
              'dots',
            ])
              id: tester.getRect(find.byKey(Key('code-$id'))),
          };
          final before = places();
          final area = Rect.fromLTRB(
            padding.left,
            padding.top,
            size.width - padding.right,
            size.height - padding.bottom,
          );
          for (final MapEntry(key: id, value: place) in before.entries) {
            expect(area.expandToInclude(place), area, reason: id);
            if (id == 'dots') continue;
            expect(
              place.shortestSide.round(),
              greaterThanOrEqualTo(id == 'leave' ? 64 : 72),
              reason: id,
            );
          }
          expectWholeWords(tester);
          await enter(tester, '12');
          expect(places(), before);
          await enter(tester, '99');
          expect(places(), before);
          expectWholeWords(tester);
          await enter(tester, '1234');
          expect(settings, findsOneWidget);
        });
      }
    }
  });

  group('a forgotten code', () {
    Future<void> openForgotten(WidgetTester tester) async {
      await openPad(tester);
      await tester.tap(find.byKey(const Key('code-forgotten')));
      await tester.pumpAndSettle();
    }

    Future<void> wait(WidgetTester tester, int seconds) async {
      for (var second = 0; second < seconds; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
    }

    testWidgets('is removed by holding a button for ten seconds, which then '
        'opens settings', (tester) async {
      await openForgotten(tester);
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(_hold)),
      );
      await wait(tester, 9);
      expect(find.text('Keep holding. 1 second left.'), findsOneWidget);
      expect(store.saved, isNotNull);
      await wait(tester, 1);
      await hold.up();
      await tester.pumpAndSettle();
      expect(store.saved, isNull);
      expect(settings, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(board, findsOneWidget);
    });

    testWidgets('stays when the button is let go or left too early; a second '
        'finger changes nothing', (tester) async {
      await openForgotten(tester);
      final button = tester.getRect(find.byKey(_hold));

      var hold = await tester.startGesture(button.center);
      await wait(tester, 6);
      final other = await tester.startGesture(button.topLeft.translate(40, 60));
      await other.up();
      await tester.pump();
      expect(find.text('Keep holding. 4 seconds left.'), findsOneWidget);
      await hold.up();
      await wait(tester, 5);
      expect(find.text('Hold to remove the code'), findsOneWidget);

      // Holding starts from the beginning again.
      hold = await tester.startGesture(button.center);
      await wait(tester, 6);
      await hold.moveTo(button.bottomCenter.translate(0, 20));
      await tester.pump();
      expect(find.text('Keep holding. 4 seconds left.'), findsOneWidget);
      await hold.moveTo(button.bottomCenter.translate(0, 80));
      await wait(tester, 5);
      expect(find.text('Hold to remove the code'), findsOneWidget);
      await hold.up();
      expect(store.saved, isNotNull);
      expect(settings, findsNothing);
    });

    testWidgets('is removed after a question instead for a screen reader', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await openForgotten(tester);
      final button = find.semantics.byLabel('Hold to remove the code');
      expect(
        tester.getSemantics(find.byKey(_hold)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      tester.semantics.tap(button);
      await tester.pumpAndSettle();
      await answer(tester, const Key('code-off-cancel'));
      expect(store.saved, isNotNull);

      tester.semantics.tap(button);
      await tester.pumpAndSettle();
      await answer(tester, const Key('code-off-confirm'));
      expect(store.saved, isNull);
      expect(settings, findsOneWidget);
      semantics.dispose();
    });

    testWidgets('is removed after a question instead with a keyboard', (
      tester,
    ) async {
      await openForgotten(tester);
      for (final key in [_hold, const Key('code-off-confirm')]) {
        await tabTo(tester, key);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }
      expect(store.saved, isNull);
      expect(settings, findsOneWidget);
    });

    testWidgets('that cannot be removed still never locks anyone out', (
      tester,
    ) async {
      store.eraseError = StateError('locked');
      await openForgotten(tester);
      final hold = await tester.startGesture(
        tester.getCenter(find.byKey(_hold)),
      );
      await wait(tester, 10);
      await hold.up();
      await tester.pumpAndSettle();
      expect(settings, findsOneWidget);
      // Settings say that it is still on.
      await tapIn(tester, settingsList, const Key('settings-code'));
      expect(find.text('On. A code is asked for.'), findsOneWidget);
    });
  });

  group('in settings, the code', () {
    /// Opens settings, with the code if there is one, and the code's page.
    Future<void> openCodePage(WidgetTester tester) async {
      await openPad(tester);
      if (store.saved != null) await enter(tester, '1234');
      await tapIn(tester, settingsList, const Key('settings-code'));
    }

    testWidgets('is turned on by entering it twice, and is asked for the next '
        'time', (tester) async {
      store = FakeSettingsCodeStore();
      await openCodePage(tester);
      expect(find.text('Off. No code is asked for.'), findsOneWidget);
      expect(find.byKey(const Key('settings-code-off')), findsNothing);
      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      expect(find.byKey(const Key('code-forgotten')), findsNothing);
      await enter(tester, '2580');
      expect(store.saved, isNull);
      expect(find.text('Enter the same code again.'), findsOneWidget);
      await enter(tester, '2580');
      expect(store.saved!.matches('2580'), isTrue);
      expect(find.text('On. A code is asked for.'), findsOneWidget);
      expect(statusOf(tester, _status), startsWith('The code is on.'));

      for (var page = 0; page < 2; page++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await holdSettingsButton(tester);
      await enter(tester, '2580');
      expect(settings, findsOneWidget);
    });

    testWidgets('is asked for from the beginning when the two differ', (
      tester,
    ) async {
      store = FakeSettingsCodeStore();
      await openCodePage(tester);
      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      await enter(tester, '2580');
      await enter(tester, '2589');
      expect(
        find.text(
          'The two codes were different. Enter a new code of four digits.',
        ),
        findsOneWidget,
      );
      await enter(tester, '1111');
      expect(store.saved, isNull);
      await enter(tester, '1111');
      expect(store.saved!.matches('1111'), isTrue);
    });

    testWidgets('that cannot be saved is not turned on', (tester) async {
      store = FakeSettingsCodeStore()..saveError = StateError('disk full');
      await openCodePage(tester);
      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      await enter(tester, '2580');
      await enter(tester, '2580');
      expect(find.textContaining('could not be saved'), findsOneWidget);
      store.saveError = null;
      await enter(tester, '2580');
      expect(store.saved!.matches('2580'), isTrue);
    });

    testWidgets('can be changed, or left as it is', (tester) async {
      await openCodePage(tester);
      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      await enter(tester, '2580');
      await tester.tap(find.byKey(const Key('code-leave')));
      await tester.pumpAndSettle();
      expect(store.saved!.matches('1234'), isTrue);
      expect(find.byKey(_status), findsNothing);

      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      await enter(tester, '2580');
      await enter(tester, '2580');
      expect(store.saved!.matches('2580'), isTrue);
      expect(statusOf(tester, _status), 'The code was changed.');
    });

    testWidgets('is turned off after a question', (tester) async {
      await openCodePage(tester);
      await tapIn(tester, _codePage, const Key('settings-code-off'));
      await answer(tester, const Key('code-off-cancel'));
      expect(store.saved, isNotNull);
      expect(find.byKey(_status), findsNothing);

      await tapIn(tester, _codePage, const Key('settings-code-off'));
      await answer(tester, const Key('code-off-confirm'));
      expect(store.saved, isNull);
      expect(find.text('Off. No code is asked for.'), findsOneWidget);
      expect(statusOf(tester, _status), startsWith('The code is off.'));
    });

    testWidgets('that cannot be turned off is still on, and says so', (
      tester,
    ) async {
      store.eraseError = StateError('locked');
      await openCodePage(tester);
      await tapIn(tester, _codePage, const Key('settings-code-off'));
      await answer(tester, const Key('code-off-confirm'));
      expect(statusOf(tester, _status), contains('could not be turned off'));
      expect(find.text('On. A code is asked for.'), findsOneWidget);
    });
  });

  for (final (name, size, textScale, preferences) in settingsPageSizes) {
    testWidgets('every page about the code fits $name', (tester) async {
      await pumpCareBridge(
        tester,
        size: size,
        textScale: textScale,
        codeStore: store,
        store: FakePreferencesStore(preferences),
      );
      await holdSettingsButton(tester);
      await tester.tap(find.byKey(const Key('code-forgotten')));
      await tester.pumpAndSettle();
      await expectPageFits(tester, const Key('code-forgotten-list'));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await enter(tester, '1234');

      await tapIn(tester, settingsList, const Key('settings-code'));
      await expectPageFits(tester, _codePage);
      await tapIn(tester, _codePage, const Key('settings-code-enter'));
      await enter(tester, '2580');
      expectWholeWords(tester);
      await enter(tester, '9999');
      expectWholeWords(tester);
      await enter(tester, '2580');
      await enter(tester, '2580');
      await expectPageFits(tester, _codePage);
      await tapIn(tester, _codePage, const Key('settings-code-off'));
      expectWholeWords(tester);
      await answer(tester, const Key('code-off-confirm'));
      expect(store.saved, isNull);
    });
  }
}
