// The controls every settings page is made of.
import 'dart:async';
import 'dart:ui' show CheckedState, Tristate;

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/l10n/app_localizations.dart';
import 'package:carebridge/presentation/care_bridge_theme.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:carebridge/presentation/widgets/phrase_preview.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_speech_service.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool highContrast = false,
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildCareBridgeTheme(highContrast: highContrast),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: CaregiverScaffold(title: 'Test', children: [child]),
  ),
);

void main() {
  setUpAll(loadSdkFonts);

  group('options', () {
    Future<List<WordSize>> pumpOptions(
      WidgetTester tester, {
      WordSize selected = WordSize.standard,
    }) async {
      final picked = <WordSize>[];
      await _pump(
        tester,
        CaregiverOptions(
          name: 'word-size',
          options: const [
            CaregiverOption(WordSize.standard, 'Standard'),
            CaregiverOption(WordSize.large, 'Large'),
            CaregiverOption(WordSize.largest, 'Largest'),
          ],
          selected: selected,
          onSelect: picked.add,
        ),
      );
      return picked;
    }

    testWidgets('are large, and none moves when another is picked', (
      tester,
    ) async {
      List<Rect> places() => [
        for (final size in WordSize.values)
          tester.getRect(find.byKey(Key('word-size-${size.id}'))),
      ];
      final picked = await pumpOptions(tester);
      final before = places();
      for (final place in before) {
        expect(place.height, greaterThanOrEqualTo(64));
      }
      await tester.tap(find.byKey(const Key('word-size-large')));
      expect(picked, [WordSize.large]);
      await pumpOptions(tester, selected: WordSize.large);
      expect(places(), before);
    });

    testWidgets('tell a screen reader which one is picked', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpOptions(tester, selected: WordSize.large);
      expect(
        tester.getSemantics(find.byKey(const Key('word-size-large'))),
        isSemantics(
          label: 'Large',
          isButton: true,
          isSelected: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('can be picked with a keyboard, which shows where it '
        'is', (tester) async {
      final picked = await pumpOptions(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      // The first control outside the app bar is the first option.
      final ring = find.descendant(
        of: find.byKey(const Key('word-size-standard')),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.position == DecorationPosition.foreground &&
              (widget.decoration as BoxDecoration).border != null,
        ),
      );
      expect(ring, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ring, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [WordSize.large]);
    });
  });

  group('hearing a phrase', () {
    late FakeSpeechService speech;
    setUp(() => speech = FakeSpeechService());

    Future<void> pumpPreview(
      WidgetTester tester, {
      List<SpokenPhrase> phrases = const [
        SpokenPhrase('Con đói bụng.', BoardLanguage.vietnamese),
      ],
    }) => _pump(
      tester,
      PhrasePreview(
        speech: speech,
        sound: const SoundPreferences(volume: SpeechVolume.quiet),
        phrases: phrases,
      ),
    );

    testWidgets('happens only when asked, with the chosen volume', (
      tester,
    ) async {
      await pumpPreview(tester);
      expect(speech.requests, isEmpty);
      await tester.tap(find.text('Hear it'));
      await tester.pump();
      expect(speech.spokenPhrases, ['Con đói bụng.']);
      expect(speech.sounds.single.volume, SpeechVolume.quiet);
    });

    testWidgets('can be stopped, and stops when its page is left', (
      tester,
    ) async {
      speech.pendingSpeech = Completer();
      await pumpPreview(tester);
      await tester.tap(find.text('Hear it'));
      await tester.pump();
      await tester.tap(find.text('Stop'));
      await tester.pump();
      expect(speech.stopCount, 1);
      expect(find.text('Hear it'), findsOneWidget);

      await tester.tap(find.text('Hear it'));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      expect(speech.stopCount, 2);
    });

    testWidgets('is off while there is nothing to say', (tester) async {
      await pumpPreview(tester, phrases: const []);
      await tester.tap(find.text('Hear it'));
      await tester.pump();
      expect(speech.requests, isEmpty);
    });

    testWidgets('explains a missing voice until the words change', (
      tester,
    ) async {
      speech.result = const SpeechResult(
        SpeechOutcome.finished,
        withoutVoice: {BoardLanguage.vietnamese},
      );
      await pumpPreview(tester);
      await tester.tap(find.text('Hear it'));
      await tester.pump();
      expect(find.textContaining('no voice for Vietnamese'), findsOneWidget);
      await pumpPreview(
        tester,
        phrases: const [SpokenPhrase('Hello.', BoardLanguage.english)],
      );
      expect(find.byType(CaregiverStatus), findsNothing);
    });

    testWidgets('says so when the device cannot', (tester) async {
      speech.error = StateError('no speech engine');
      await pumpPreview(tester);
      await tester.tap(find.text('Hear it'));
      await tester.pump();
      expect(
        find.text('This device could not say it. Try again.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('a change to the choices can be undone and made again from the '
      'same place', (tester) async {
    final store = FakeBoardLibraryStore();
    await pumpCareBridge(tester, boardStore: store);
    await openEditor(tester);
    await openChoice(tester, 'food');
    await tapIn(tester, detailList, const Key('choice-visibility'));
    expect(store.saved!.active.byId('food')!.isVisible, isFalse);
    final list = tester.getRect(find.byKey(detailList));

    await tester.tap(find.byKey(const Key('edit-undo')));
    await tester.pumpAndSettle();
    expect(store.saved!.active.byId('food')!.isVisible, isTrue);
    expect(find.textContaining('Undone.'), findsOneWidget);
    expect(find.byKey(const Key('edit-undo')), findsNothing);
    // The bar stays as tall, so the list above does not move.
    expect(tester.getRect(find.byKey(detailList)), list);

    await tester.tap(find.byKey(const Key('edit-redo')));
    await tester.pumpAndSettle();
    expect(store.saved!.active.byId('food')!.isVisible, isFalse);
  });

  testWidgets('large text on a small phone keeps its words whole, and a '
      'status leaves half the screen to the page', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const sentence = 'Everything that was changed is saved on this device. ';
    await tester.pumpWidget(
      MaterialApp(
        theme: buildCareBridgeTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CaregiverScaffold(
          title: 'Communication preferences',
          status: const CaregiverStatus(
            message: '$sentence$sentence$sentence',
            isProblem: false,
          ),
          children: [
            CaregiverButton(
              icon: Icons.add_rounded,
              label: 'Add a photograph',
              onPressed: () {},
            ),
            CaregiverSwitch(
              name: 'favorites',
              icon: Icons.star_rounded,
              title: 'Communication favorites',
              value: true,
              onChanged: (_) {},
            ),
          ],
        ),
      ),
    );
    expectWholeWords(tester);
    expect(
      tester.getSize(find.byType(CaregiverStatus)).height,
      lessThanOrEqualTo(568 / 2),
    );
  });

  testWidgets('a switch says its state in words and to a screen '
      'reader', (tester) async {
    final semantics = tester.ensureSemantics();
    bool? changed;
    await _pump(
      tester,
      CaregiverSwitch(
        name: 'speaks',
        icon: Icons.volume_up_rounded,
        title: 'Say phrases aloud',
        help: 'The message is always shown.',
        value: true,
        onChanged: (value) => changed = value,
      ),
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('speaks-state'))).data,
      'On',
    );
    final data = tester
        .getSemantics(find.byKey(const Key('speaks-switch')))
        .getSemanticsData();
    expect(data.label, 'Say phrases aloud\nThe message is always shown.');
    expect(data.flagsCollection.isToggled, Tristate.isTrue);
    expect(data.flagsCollection.isChecked, CheckedState.none);
    await tester.tap(find.byKey(const Key('speaks-switch')));
    expect(changed, isFalse);
    semantics.dispose();
  });
}
