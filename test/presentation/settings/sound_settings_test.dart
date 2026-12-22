// What is heard and felt: speech, its volume and pace, hearing how that
// sounds, and vibration.
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_speech_service.dart';
import '../../support/fake_tactile_feedback.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _list = Key('sound-list');
const _hear = Key('sound-hear');

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;
  late FakeSpeechService speech;
  late FakeTactileFeedback haptics;
  setUp(() {
    store = FakePreferencesStore();
    speech = FakeSpeechService();
    haptics = FakeTactileFeedback();
  });

  Future<void> openSound(
    WidgetTester tester, {
    BoardLibrary? library,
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
      haptics: haptics,
      boardStore: FakeBoardLibraryStore(library ?? originalIn(both)),
    );
    await openFromSettings(tester, const Key('settings-sound'));
  }

  Future<void> choose(WidgetTester tester, String id) async {
    await tester.tap(choiceFinder(id));
    await tester.pump();
  }

  testWidgets('volume, pace, and vibration are saved, used on the board at '
      'once, and still set after a restart', (tester) async {
    const changed = SoundPreferences(
      volume: SpeechVolume.quiet,
      pace: SpeechPace.slower,
      vibrates: false,
    );
    await openSound(tester);
    for (final key in ['volume-quiet', 'pace-slower', 'vibrates-switch']) {
      await tapIn(tester, _list, Key(key));
    }
    expect(store.saved!.sound, changed);
    await leaveSettings(tester);
    await choose(tester, 'food');
    expect(speech.sounds, [changed]);
    expect(haptics.acknowledgements, 0);

    await tester.pumpWidget(const SizedBox());
    await openSound(tester);
    for (final key in ['volume-quiet', 'pace-slower']) {
      await reveal(tester, _list, find.byKey(Key(key)));
      expect(isChosen(tester, key), isTrue, reason: key);
    }
    await reveal(tester, _list, find.byKey(const Key('vibrates-switch')));
    expect(stateOf(tester, 'vibrates'), 'Off');
    await goBack(tester);
    expect(
      textIn('settings-sound', 'Say phrases aloud: On\nVibrate: Off'),
      findsOneWidget,
    );
  });

  testWidgets('without speech the board still shows what was chosen, and '
      'stays quiet after a restart', (tester) async {
    await openSound(tester);
    await tapIn(tester, _list, const Key('speaks-switch'));
    expect(store.saved!.sound, const SoundPreferences(speaks: false));
    await leaveSettings(tester);
    await choose(tester, 'food');
    expect(find.text('I would like something to eat.'), findsOneWidget);
    expect(haptics.acknowledgements, 1);

    await tester.pumpWidget(const SizedBox());
    await openSound(tester);
    expect(stateOf(tester, 'speaks'), 'Off');
    await leaveSettings(tester);
    await choose(tester, 'drink');
    expect(find.text('I would like a drink.'), findsOneWidget);
    expect(speech.requests, isEmpty);
  });

  testWidgets('without speech, volume, pace, and hearing it stay in place '
      'but cannot be used', (tester) async {
    // Tall enough to show the whole page.
    await openSound(tester, size: const Size(390, 1200));
    final controls = [
      find.byKey(const Key('volume-quiet')),
      find.byKey(const Key('pace-faster')),
      find.bySemanticsLabel('Hear it'),
    ];
    final places = controls.map(tester.getRect).toList();
    await tester.tap(find.byKey(const Key('speaks-switch')));
    await tester.pumpAndSettle();
    expect(controls.map(tester.getRect), places);
    for (final control in controls) {
      expect(
        tester.getSemantics(control),
        isSemantics(isEnabled: false, hasTapAction: false),
      );
      await tester.tap(control);
      await tester.pumpAndSettle();
    }
    expect(store.saved!.sound, const SoundPreferences(speaks: false));
    expect(speech.requests, isEmpty);

    await tapIn(tester, _list, const Key('speaks-switch'));
    await tapIn(tester, _list, const Key('volume-quiet'));
    expect(store.saved!.sound.volume, SpeechVolume.quiet);
  });

  testWidgets('a setting that cannot be saved is used until CareBridge is '
      'closed', (tester) async {
    store.saveError = StateError('disk full');
    await openSound(tester);
    await tapIn(tester, _list, const Key('volume-medium'));
    expect(isChosen(tester, 'volume-medium'), isTrue);
    await leaveSettings(tester);
    await choose(tester, 'food');
    expect(speech.sounds.single.volume, SpeechVolume.medium);
    expect(store.saved!.sound, const SoundPreferences());
  });

  testWidgets('everything can be set with a keyboard', (tester) async {
    await openSound(tester);
    Future<void> press(LogicalKeyboardKey key, {int times = 1}) async {
      for (var i = 0; i < times; i++) {
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
      }
    }

    // The arrow back, the switch, three volumes, three paces, "Hear it".
    await press(LogicalKeyboardKey.tab, times: 3);
    expect(hasFocus(tester, const Key('volume-quiet')), isTrue);
    await press(LogicalKeyboardKey.enter);
    await press(LogicalKeyboardKey.tab, times: 6);
    expect(hasFocus(tester, const Key('sound-hear')), isTrue);
    await press(LogicalKeyboardKey.enter);
    expect(speech.sounds.single.volume, SpeechVolume.quiet);
    await press(LogicalKeyboardKey.tab);
    await press(LogicalKeyboardKey.space);
    expect(store.saved!.sound.vibrates, isFalse);
  });

  group('hearing how it sounds', () {
    testWidgets('says the first choice in view exactly as the board does, '
        'and only when asked', (tester) async {
      const voice = DeviceVoice(name: 'Linh', localeTag: 'vi-VN');
      store.saved = const Preferences(
        sound: SoundPreferences(voices: {BoardLanguage.vietnamese: voice}),
      );
      await openSound(
        tester,
        library: originalIn(both, (board) {
          final drink = board.byId('drink')!;
          final words = drink.words[BoardLanguage.vietnamese]!;
          return board
              .withVisibility('food', visible: false)
              .withEvery(
                (choice) => choice.id != 'drink'
                    ? choice
                    : choice.copyWith(
                        words: {
                          ...choice.words,
                          BoardLanguage.vietnamese: words.withRecording(
                            sampleRecording,
                          ),
                        },
                      ),
              );
        }),
      );
      await tapIn(tester, _list, const Key('volume-medium'));
      await tapIn(tester, _list, const Key('pace-faster'));
      expect(speech.requests, isEmpty);

      await tapIn(tester, _list, _hear);
      expect(speech.requests.single, [
        const SpokenPhrase('I would like a drink.', BoardLanguage.english),
        SpokenPhrase(
          'Muốn uống gì đó.',
          BoardLanguage.vietnamese,
          recording: sampleRecording,
        ),
      ]);
      expect(
        speech.sounds.single,
        const SoundPreferences(
          volume: SpeechVolume.medium,
          pace: SpeechPace.faster,
          voices: {BoardLanguage.vietnamese: voice},
        ),
      );

      await leaveSettings(tester);
      await choose(tester, 'drink');
      expect(speech.requests.last, speech.requests.first);
      expect(speech.sounds.last, speech.sounds.first);
    });

    testWidgets('shows the phrase it says', (tester) async {
      await openSound(tester);
      await reveal(tester, _list, find.byKey(_hear));
      expect(
        find.text(
          'Says the first choice on the board: '
          '“I would like something to eat. Muốn ăn.”',
        ),
        findsOneWidget,
      );
    });

    testWidgets('is not offered while nothing on the board is said', (
      tester,
    ) async {
      final board = boardOf([
        englishChoice('outside', inside: [englishChoice('park')]),
      ]).withFolderSpeech('outside', saysPhrase: false);
      await openSound(
        tester,
        library: BoardLibrary(boards: [board], activeId: board.id),
      );
      await reveal(tester, _list, find.byKey(const Key('vibrates-switch')));
      expect(find.byKey(_hear), findsNothing);
    });
  });

  group('a silenced device', () {
    final aboutSilent = find.textContaining('set to silent');

    testWidgets('is explained on an iPhone or iPad, where phrases are heard '
        'anyway', (tester) async {
      await openSound(tester);
      expect(aboutSilent, findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('is not mentioned on Android', (tester) async {
      await openSound(tester);
      expect(aboutSilent, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));
  });

  group('layout', () => testEveryLayout(_list, open: openSound));
}
