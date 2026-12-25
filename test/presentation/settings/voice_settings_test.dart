// Which of the device's voices says each language, and hearing it first.
import 'dart:async';

import 'package:carebridge/domain/board/board_language.dart';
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
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _list = Key('voice-list');
const _hear = Key('voice-hear');
const _english = BoardLanguage.english;
const _vietnamese = BoardLanguage.vietnamese;
const _linh = DeviceVoice(name: 'Linh', localeTag: 'vi-VN');

/// Named the way Android names voices.
const _local = DeviceVoice(name: 'vi-vn-x-vif-local', localeTag: 'vi-VN');
const _linhOption = 'voice-Linh-vi-VN';
const _localOption = 'voice-vi-vn-x-vif-local-vi-VN';

class _SlowVoices extends FakeSpeechService {
  final reading = Completer<void>();

  @override
  Future<List<DeviceVoice>> voicesFor(BoardLanguage language) async {
    await reading.future;
    return super.voicesFor(language);
  }
}

void main() {
  setUpAll(loadSdkFonts);

  late FakePreferencesStore store;
  late FakeSpeechService speech;
  setUp(() {
    store = FakePreferencesStore();
    speech = FakeSpeechService()
      ..voices = {
        _english: const [DeviceVoice(name: 'Samantha', localeTag: 'en-US')],
        _vietnamese: const [_linh, _local],
      };
  });

  Future<void> openLanguages(
    WidgetTester tester, {
    BoardLanguages languages = both,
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
      boardStore: FakeBoardLibraryStore(originalIn(languages)),
    );
    await openFromSettings(tester, const Key('settings-languages'));
  }

  /// Opens the voices for Vietnamese, or for [language].
  Future<void> openVoices(
    WidgetTester tester, {
    BoardLanguage language = _vietnamese,
    MenuLanguage menuLanguage = MenuLanguage.english,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    await openLanguages(
      tester,
      menuLanguage: menuLanguage,
      size: size,
      textScale: textScale,
    );
    await tapIn(
      tester,
      const Key('languages-list'),
      Key('languages-voice-${language.code}'),
    );
  }

  Future<void> hear(WidgetTester tester) async {
    await tester.tap(find.byKey(_hear));
    await tester.pumpAndSettle();
  }

  /// Leaves CareBridge for the device's settings and comes back once
  /// [meanwhile] has happened there.
  Future<void> visitDeviceSettings(
    WidgetTester tester, {
    required VoidCallback meanwhile,
  }) async {
    const leaving = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    leaving.forEach(tester.binding.handleAppLifecycleStateChanged);
    meanwhile();
    const comingBack = [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];
    comingBack.forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
  }

  Map<BoardLanguage, DeviceVoice> savedVoices() => store.saved!.sound.voices;

  testWidgets('there is a link for each language the board says, and for no '
      'other', (tester) async {
    await openLanguages(
      tester,
      languages: const BoardLanguages(
        shown: [_english, _vietnamese],
        spoken: [_vietnamese],
      ),
    );
    await reveal(
      tester,
      const Key('languages-list'),
      find.byKey(const Key('languages-voice-vi')),
    );
    expect(
      textIn('languages-voice-vi', 'Voice for Vietnamese'),
      findsOneWidget,
    );
    expect(
      textIn('languages-voice-vi', 'The device’s usual voice'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('languages-voice-en')), findsNothing);
  });

  testWidgets('voices are listed as the device names them, and the chosen one '
      'is saved, used on the board at once, and kept after a restart', (
    tester,
  ) async {
    await openVoices(tester);
    expect(isChosen(tester, 'voice-usual'), isTrue);
    expect(textIn(_linhOption, 'Linh'), findsOneWidget);
    expect(textIn(_localOption, 'vi-vn-x-vif-local'), findsOneWidget);
    expect(textIn(_localOption, 'vi-VN'), findsOneWidget);
    expect(find.text('Samantha'), findsNothing);

    await tapIn(tester, _list, const Key(_localOption));
    expect(isChosen(tester, _localOption), isTrue);
    expect(savedVoices(), {_vietnamese: _local});
    expect(speech.requests, isEmpty, reason: 'choosing says nothing');
    await goBack(tester);
    expect(textIn('languages-voice-vi', 'vi-vn-x-vif-local'), findsOneWidget);
    await leaveSettings(tester);
    await tester.tap(choiceFinder('food'));
    await tester.pump();
    expect(speech.sounds.single.voices, {_vietnamese: _local});

    await tester.pumpWidget(const SizedBox());
    await openVoices(tester);
    expect(isChosen(tester, _localOption), isTrue);
    await tapIn(tester, _list, const Key('voice-usual'));
    expect(isChosen(tester, 'voice-usual'), isTrue);
    expect(savedVoices(), isEmpty);
  });

  testWidgets('each language has its own voice', (tester) async {
    await openVoices(tester);
    await tapIn(tester, _list, const Key(_linhOption));
    await goBack(tester);
    await tapIn(
      tester,
      const Key('languages-list'),
      const Key('languages-voice-en'),
    );
    expect(find.byKey(const Key(_linhOption)), findsNothing);
    await tapIn(tester, _list, const Key('voice-Samantha-en-US'));
    expect(savedVoices().keys, {_english, _vietnamese});
    expect(savedVoices()[_vietnamese], _linh);
  });

  testWidgets('a voice that cannot be saved is used until CareBridge is '
      'closed', (tester) async {
    store.saveError = StateError('disk full');
    await openVoices(tester);
    await tapIn(tester, _list, const Key(_linhOption));
    expect(isChosen(tester, _linhOption), isTrue);
    await hear(tester);
    expect(speech.sounds.single.voices, {_vietnamese: _linh});
    expect(savedVoices(), isEmpty);
  });

  group('hearing a voice', () {
    testWidgets('happens only when asked, in its own language, with the '
        'volume and pace in use', (tester) async {
      store.saved = const Preferences(
        sound: SoundPreferences(
          volume: SpeechVolume.medium,
          pace: SpeechPace.slower,
        ),
      );
      await openVoices(tester);
      await tapIn(tester, _list, const Key(_linhOption));
      expect(speech.requests, isEmpty);
      await hear(tester);
      expect(speech.requests.single, const [
        SpokenPhrase('Xin chào. Giọng đọc này nghe như vầy.', _vietnamese),
      ]);
      expect(
        speech.sounds.single,
        const SoundPreferences(
          volume: SpeechVolume.medium,
          pace: SpeechPace.slower,
          voices: {_vietnamese: _linh},
        ),
      );
    });

    testWidgets('says English to an English voice whatever language settings '
        'are in', (tester) async {
      await openVoices(
        tester,
        language: _english,
        menuLanguage: MenuLanguage.vietnamese,
      );
      await hear(tester);
      expect(speech.requests.single, const [
        SpokenPhrase('Hello. This is how this voice sounds.', _english),
      ]);
    });

    testWidgets('explains a missing voice above the button, which stays in '
        'place', (tester) async {
      speech
        ..voices = {}
        ..result = const SpeechResult(
          SpeechOutcome.failed,
          withoutVoice: {_vietnamese},
        );
      await openVoices(tester);
      final place = tester.getRect(find.byKey(_hear));
      await hear(tester);
      final message = find.text(
        'This device has no voice for Vietnamese. You can add one in the '
        'device’s settings.',
      );
      expect(tester.getRect(message).bottom, lessThanOrEqualTo(place.top));
      expect(tester.getRect(find.byKey(_hear)), place);
    });

    testWidgets('works with a keyboard, as does choosing', (tester) async {
      await openVoices(tester);
      Future<void> press(LogicalKeyboardKey key, {int times = 1}) async {
        for (var i = 0; i < times; i++) {
          await tester.sendKeyEvent(key);
          await tester.pumpAndSettle();
        }
      }

      // The arrow back, the usual voice, two others, then "Hear it".
      await press(LogicalKeyboardKey.tab, times: 3);
      expect(hasFocus(tester, const Key(_linhOption)), isTrue);
      await press(LogicalKeyboardKey.enter);
      await press(LogicalKeyboardKey.tab, times: 2);
      expect(hasFocus(tester, const Key('voice-hear')), isTrue);
      await press(LogicalKeyboardKey.enter);
      expect(speech.sounds.single.voices, {_vietnamese: _linh});
    });
  });

  group('when', () {
    testWidgets('the voices are still being read, it says so', (tester) async {
      final slow = _SlowVoices();
      speech = slow;
      await openVoices(tester);
      expect(find.text('Looking for voices on this device.'), findsOneWidget);
      slow.reading.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('voice-reading')), findsNothing);
      expect(find.byKey(const Key('voice-usual')), findsOneWidget);
    });

    for (final (platform, words) in const [
      (TargetPlatform.android, 'text-to-speech'),
      (TargetPlatform.iOS, 'Accessibility'),
    ]) {
      testWidgets('there is no voice, it says how to add one on '
          '${platform.name}', (tester) async {
        speech.voices = {};
        await openLanguages(tester);
        const none = 'No Vietnamese voice was found on this device.';
        await reveal(
          tester,
          const Key('languages-list'),
          find.byKey(const Key('languages-voice-vi')),
        );
        expect(textIn('languages-voice-vi', none), findsOneWidget);
        await tester.tap(find.byKey(const Key('languages-voice-vi')));
        await tester.pumpAndSettle();
        expect(textIn('voice-none', none), findsOneWidget);
        final help = find.textContaining('To add one,');
        expect(help, findsOneWidget);
        expect(tester.widget<Text>(help).data, contains(words));
        expect(find.byKey(const Key('voice-usual')), findsOneWidget);
      }, variant: TargetPlatformVariant.only(platform));
    }

    testWidgets('a voice was just added, it is listed on coming back', (
      tester,
    ) async {
      speech.voices = {};
      await openVoices(tester);
      expect(find.byKey(const Key('voice-none')), findsOneWidget);
      await visitDeviceSettings(
        tester,
        meanwhile: () => speech.voices = {
          _vietnamese: const [_linh],
        },
      );
      expect(find.byKey(const Key('voice-none')), findsNothing);
      expect(find.byKey(const Key(_linhOption)), findsOneWidget);
      await goBack(tester);
      expect(
        textIn('languages-voice-vi', 'The device’s usual voice'),
        findsOneWidget,
      );
    });

    testWidgets('the voices cannot be read, it says so and keeps the chosen '
        'one', (tester) async {
      store.saved = const Preferences(
        sound: SoundPreferences(voices: {_vietnamese: _linh}),
      );
      speech.error = StateError('no speech engine');
      await openVoices(tester);
      expect(find.byKey(const Key('voice-failed')), findsOneWidget);
      expect(isChosen(tester, _linhOption), isTrue);
      expect(find.textContaining('Not on this device'), findsNothing);
      expect(savedVoices(), {_vietnamese: _linh});
    });

    testWidgets('they cannot be read again on coming back, it says so', (
      tester,
    ) async {
      await openVoices(tester);
      await visitDeviceSettings(
        tester,
        meanwhile: () => speech.error = StateError('no speech engine'),
      );
      expect(find.byKey(const Key('voice-failed')), findsOneWidget);
      expect(find.byKey(const Key('voice-usual')), findsOneWidget);
    });

    testWidgets('the chosen voice was removed, it is still marked as chosen, '
        'last, and says what is used instead', (tester) async {
      store.saved = const Preferences(
        sound: SoundPreferences(voices: {_vietnamese: _local}),
      );
      speech.voices = {
        _vietnamese: const [_linh],
      };
      await openLanguages(tester);
      const gone = 'Not on this device now. The usual voice is used instead.';
      await tapIn(
        tester,
        const Key('languages-list'),
        const Key('languages-voice-vi'),
      );
      expect(isChosen(tester, _localOption), isTrue);
      expect(textIn(_localOption, 'vi-VN. $gone'), findsOneWidget);
      final linh = tester.getRect(find.byKey(const Key(_linhOption)));
      expect(
        tester.getRect(find.byKey(const Key(_localOption))).top,
        greaterThan(linh.bottom),
      );
      expect(savedVoices(), {_vietnamese: _local}, reason: 'it may come back');
      await goBack(tester);
      expect(
        textIn('languages-voice-vi', 'vi-vn-x-vif-local: $gone'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('languages-voice-vi')));
      await tester.pumpAndSettle();
      await tapIn(tester, _list, const Key(_linhOption));
      expect(savedVoices(), {_vietnamese: _linh});
      expect(tester.getRect(find.byKey(const Key(_linhOption))), linh);
      expect(find.byKey(const Key(_localOption)), findsNothing);
    });
  });

  testWidgets('nothing says which accent a voice has, only that the device '
      'does not tell', (tester) async {
    final accents = RegExp(
      r'northern|southern|central|hanoi|saigon|dialect|\bmiền\b|\bbắc\b|'
      r'\btrung\b|\bnam\b|hà nội|sài gòn|huế|phương ngữ',
      caseSensitive: false,
    );
    Future<void> expectNone(Key list) async {
      final position = positionOf(tester, list)..jumpTo(0);
      while (true) {
        await tester.pump();
        for (final text in tester.widgetList<Text>(find.byType(Text))) {
          expect(text.data, isNot(matches(accents)));
        }
        if (position.extentAfter == 0) return;
        position.jumpTo(
          (position.pixels + 400).clamp(0, position.maxScrollExtent),
        );
      }
    }

    for (final (menuLanguage, help) in const [
      (MenuLanguage.english, 'does not say which regional accent'),
      (MenuLanguage.vietnamese, 'không cho biết giọng đọc nói giọng vùng nào'),
    ]) {
      for (final voices in [
        const [_linh, _local],
        const <DeviceVoice>[],
      ]) {
        store.saved = null;
        speech.voices = {_vietnamese: voices};
        await openLanguages(tester, menuLanguage: menuLanguage);
        await expectNone(const Key('languages-list'));
        await tapIn(
          tester,
          const Key('languages-list'),
          const Key('languages-voice-vi'),
        );
        expect(find.textContaining(help), findsOneWidget);
        await expectNone(_list);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  group('layout', () {
    testEveryLayout(_list, open: openVoices);

    group('without a voice', () {
      testEveryLayout(
        _list,
        open:
            (
              tester, {
              required menuLanguage,
              required size,
              required textScale,
            }) async {
              speech
                ..voices = {}
                ..result = const SpeechResult(
                  SpeechOutcome.failed,
                  withoutVoice: {_vietnamese},
                );
              await openVoices(
                tester,
                menuLanguage: menuLanguage,
                size: size,
                textScale: textScale,
              );
              await hear(tester);
            },
      );
    });
  });
}
