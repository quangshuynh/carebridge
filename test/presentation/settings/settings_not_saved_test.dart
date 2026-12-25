// Settings that this device cannot save. They are used at once all the same,
// so nothing else would show that they will be gone later.
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _note = Key('settings-not-saved');
const _words =
    'A setting could not be saved. It will be lost when CareBridge closes. '
    'Try again.';

/// Every page with settings of this kind: the links to it, its list, one
/// setting, and another one that changes it back.
const _pages = [
  (
    path: <String>[],
    list: settingsList,
    change: 'high-contrast-switch',
    back: 'high-contrast-switch',
  ),
  (
    path: ['settings-look'],
    list: Key('look-list'),
    change: 'word-size-large',
    back: 'word-size-standard',
  ),
  (
    path: ['settings-touch'],
    list: Key('touch-list'),
    change: 'hold-time-1000',
    back: 'hold-time-none',
  ),
  (
    path: ['settings-sound'],
    list: Key('sound-list'),
    change: 'speaks-switch',
    back: 'speaks-switch',
  ),
  (
    path: ['settings-languages'],
    list: Key('languages-list'),
    change: 'menu-language-en',
    back: 'menu-language-device',
  ),
  (
    path: ['settings-languages', 'languages-voice-en'],
    list: Key('voice-list'),
    change: 'voice-Samantha-en-US',
    back: 'voice-usual',
  ),
];

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;

  Future<void> open(
    WidgetTester tester,
    List<String> path, {
    Size size = const Size(800, 600),
    double textScale = 1,
    Preferences preferences = const Preferences(),
  }) async {
    store = FakePreferencesStore(preferences);
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      store: store,
      boardStore: FakeBoardLibraryStore(originalIn(both)),
      speech: FakeSpeechService()
        ..voices = const {
          BoardLanguage.english: [
            DeviceVoice(name: 'Samantha', localeTag: 'en-US'),
          ],
        },
    );
    await holdSettingsButton(tester);
    var list = settingsList;
    for (final link in path) {
      await tapIn(tester, list, Key(link));
      list = const Key('languages-list');
    }
  }

  for (final page in _pages) {
    final name = page.path.lastOrNull ?? 'the first page';
    testWidgets('$name says so until it is saved after all', (tester) async {
      await open(tester, page.path);
      expect(find.byKey(_note), findsNothing);
      store.saveError = StateError('No space left on device');
      await tapIn(tester, page.list, Key(page.change));
      expect(statusText(tester, _note), _words);

      store.saveError = null;
      await tapIn(tester, page.list, Key(page.back));
      expect(find.byKey(_note), findsNothing);
      expect(store.saved, const Preferences());
    });

    testWidgets('$name still has room for the page on a small phone with '
        'large text', (tester) async {
      await open(
        tester,
        page.path,
        size: const Size(320, 568),
        textScale: 2,
        preferences: const Preferences(menuLanguage: MenuLanguage.vietnamese),
      );
      store.saveError = StateError('No space left on device');
      await tapIn(tester, page.list, Key(page.change));
      expect(find.byKey(_note), findsOneWidget);
      expectWholeWords(tester);
      expect(tester.getSize(find.byKey(page.list)).height, greaterThan(200));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a setting that is not saved is said on the page of languages, '
      'also after a change to the boards', (tester) async {
    await open(tester, ['settings-languages']);
    await tapIn(tester, const Key('languages-list'), const Key('shown-vi'));
    expect(find.byKey(const Key('languages-status')), findsOneWidget);
    store.saveError = StateError('No space left on device');
    await tapIn(
      tester,
      const Key('languages-list'),
      const Key('menu-language-en'),
    );
    expect(find.byKey(const Key('languages-status')), findsNothing);
    expect(find.byKey(_note), findsOneWidget);
    expect(canPress(tester, const Key('edit-undo')), isTrue);
  });
}
