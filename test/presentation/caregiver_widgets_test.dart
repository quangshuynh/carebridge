// The controls every settings page is made of.
import 'dart:async';
import 'dart:ui' show CheckedState, Tristate;

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/l10n/app_localizations.dart';
import 'package:carebridge/presentation/care_bridge_theme.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:carebridge/presentation/widgets/focus_ring.dart';
import 'package:carebridge/presentation/widgets/phrase_preview.dart';
import 'package:carebridge/services/speech_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_speech_service.dart';
import '../support/focus_rings.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool highContrast = false,
  String title = 'Test',
  Widget? status,
  List<Widget> below = const [],
}) => tester.pumpWidget(
  MaterialApp(
    theme: buildCareBridgeTheme(highContrast: highContrast),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: CaregiverScaffold(
      title: title,
      status: status,
      children: [child, ...below],
    ),
  ),
);

/// Text twice as large, on the smallest phone unless [size] says otherwise.
void _useLargeText(WidgetTester tester, {Size size = const Size(320, 568)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 2;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  setUpAll(loadSdkFonts);

  group('a page', () {
    testWidgets('lets a keyboard or switch go on past text longer than the '
        'screen', (tester) async {
      CaregiverSmallButton button(String name) => CaregiverSmallButton(
        key: Key(name),
        icon: Icons.star_rounded,
        label: name,
        onPressed: () {},
      );
      await _pump(
        tester,
        button('first'),
        below: [const SizedBox(height: 3000), button('last')],
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      expect(hasFocus(tester, const Key('first')), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(hasFocus(tester, const Key('last')), isTrue);
      expect(find.byKey(const Key('last')).hitTestable(), findsOneWidget);
    });

    testWidgets('that gets shorter stays where it is under the finger', (
      tester,
    ) async {
      var isLong = true;
      await _pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              const SizedBox(height: 2000),
              CaregiverSmallButton(
                key: const Key('shorten'),
                icon: Icons.star_rounded,
                label: 'Shorten',
                onPressed: () => setState(() => isLong = !isLong),
              ),
              if (isLong) const SizedBox(height: 300),
            ],
          ),
        ),
      );
      final shorten = find.byKey(const Key('shorten'));
      final page = tester.state<ScrollableState>(find.byType(Scrollable));
      page.position.jumpTo(page.position.maxScrollExtent);
      await tester.pump();
      final place = tester.getRect(shorten);
      for (var press = 0; press < 3; press++) {
        await tester.tapAt(place.center);
        await tester.pumpAndSettle();
        expect(tester.getRect(shorten), place);
      }
      expect(isLong, isFalse);
    });
  });

  testWidgets('the words of buttons and links below each other line up', (
    tester,
  ) async {
    await _pump(
      tester,
      CaregiverButton(
        icon: Icons.star_rounded,
        label: 'A button',
        onPressed: () {},
      ),
      below: [
        CaregiverLink(
          icon: Icons.star_rounded,
          title: 'A link',
          onPressed: () {},
        ),
      ],
    );
    expect(
      tester.getTopLeft(find.text('A button')).dx,
      tester.getTopLeft(find.text('A link')).dx,
    );
  });

  group('a question', () {
    late List<bool> answers;

    Future<void> ask(WidgetTester tester) async {
      answers = [];
      await _pump(
        tester,
        Builder(
          builder: (context) => CaregiverSmallButton(
            key: const Key('ask'),
            icon: Icons.star_rounded,
            label: 'Ask',
            onPressed: () async => answers.add(
              await confirmCaregiverAction(
                context,
                dialogKey: const Key('question'),
                title: 'Delete this board?',
                message: '“Grandmother’s house” is deleted. You can undo this.',
                cancelLabel: 'Keep this board',
                confirmLabel: 'Delete board',
                cancelKey: const Key('keep'),
                confirmKey: const Key('delete'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('ask')));
      await tester.pumpAndSettle();
    }

    testWidgets('shows which answer a keyboard or switch is on, the safe one '
        'first', (tester) async {
      _useLargeText(tester);
      for (final (presses, answer) in const [(1, 'keep'), (2, 'delete')]) {
        await ask(tester);
        expectWholeWords(tester);
        for (var press = 0; press < presses; press++) {
          await pressTab(tester);
        }
        expect(hasFocus(tester, Key(answer)), isTrue);
        expect(
          expectWholeRing(tester, answer).deflate(FocusRing.extent),
          tester.getRect(find.byKey(Key(answer))),
        );
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
        expect(answers, [answer == 'delete']);
      }
    });

    testWidgets('changes nothing when it is left without an answer', (
      tester,
    ) async {
      await ask(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('question')), findsNothing);
      expect(answers, [false]);
    });
  });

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
        matching: find.byKey(const Key('focus-ring')),
      );
      expect(ring, findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(ring, findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [WordSize.large]);
    });

    testWidgets('stay in place but cannot be picked while they are '
        'off', (tester) async {
      await _pump(
        tester,
        const CaregiverOptions(
          name: 'word-size',
          options: [
            CaregiverOption(WordSize.standard, 'Standard'),
            CaregiverOption(WordSize.large, 'Large'),
          ],
          selected: WordSize.standard,
          onSelect: null,
        ),
      );
      final large = find.byKey(const Key('word-size-large'));
      expect(
        tester.getSemantics(large),
        isSemantics(label: 'Large', isEnabled: false, hasTapAction: false),
      );
      final faded = find.ancestor(of: large, matching: find.byType(Opacity));
      expect(tester.widget<Opacity>(faded).opacity, lessThan(1));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(hasFocus(tester, const Key('word-size-standard')), isFalse);
    });
  });

  group('on a small phone with large text', () {
    testWidgets('a switch keeps its words whole, and pressing them changes it '
        'too', (tester) async {
      _useLargeText(tester);
      final changes = <bool>[];
      await _pump(
        tester,
        CaregiverSwitch(
          name: 'message',
          icon: Icons.chat_rounded,
          title: 'Hiện điều vừa chọn',
          help: 'Lựa chọn đó vẫn được đánh dấu.',
          value: false,
          onChanged: changes.add,
        ),
      );
      expectWholeWords(tester);
      expect(stateOf(tester, 'message'), 'Off');
      await tester.tap(find.text('Hiện điều vừa chọn'));
      await tester.tap(find.byKey(const Key('message-switch')));
      expect(changes, [true, true]);

      // One control for a screen reader and for a keyboard.
      final label = find.bySemanticsLabel(
        'Hiện điều vừa chọn\nLựa chọn đó vẫn được đánh dấu.',
      );
      expect(
        tester.getSemantics(label),
        isSemantics(isToggled: false, hasTapAction: true),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(changes, [true, true, true]);
    });

    testWidgets('a link keeps its words whole', (tester) async {
      _useLargeText(tester);
      var opened = 0;
      await _pump(
        tester,
        CaregiverLink(
          key: const Key('link'),
          icon: Icons.translate_rounded,
          title: 'Languages and voices',
          value: 'Vietnamese, English',
          onPressed: () => opened++,
        ),
      );
      expectWholeWords(tester);
      await tester.tap(find.byKey(const Key('link')));
      expect(opened, 1);
    });

    testWidgets('a long title is whole, on two lines', (tester) async {
      _useLargeText(tester);
      const title = 'Languages and voices of this board';
      await _pump(tester, const SizedBox(), title: title);
      expectWholeWords(tester);
      final place = tester.getRect(find.text(title));
      expect(place.top, greaterThanOrEqualTo(0));
      expect(place.bottom, lessThanOrEqualTo(72));
      expect(place.height, greaterThan(40));
    });

    testWidgets('a long message leaves room for the list above it', (
      tester,
    ) async {
      const status = CaregiverStatus(
        message:
            'This device has no voice for Vietnamese. You can add one in the '
            'device’s settings.',
        isProblem: true,
      );
      double textScale() =>
          MediaQuery.textScalerOf(tester.element(find.byType(CaregiverStatus)))
              .scale(1);

      _useLargeText(tester);
      await _pump(tester, const Text('Above'), status: status);
      expectWholeWords(tester);
      expect(tester.getSize(find.byType(ListView)).height, greaterThan(200));
      expect(textScale(), greaterThan(1.3));

      for (final roomy in const [Size(390, 844), Size(1024, 768)]) {
        _useLargeText(tester, size: roomy);
        await _pump(tester, const Text('Above'), status: status);
        expect(textScale(), 2, reason: '$roomy');
      }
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

    testWidgets('stays in place at the bottom of the screen, with what went '
        'wrong above it', (tester) async {
      speech.error = StateError('no speech engine');
      await _pump(
        tester,
        const SizedBox(),
        status: PhrasePreview(
          buttonKey: const Key('hear'),
          speech: speech,
          sound: const SoundPreferences(),
          phrases: const [SpokenPhrase('Hello.', BoardLanguage.english)],
          isAtBottom: true,
        ),
      );
      final button = find.byKey(const Key('hear'));
      final place = tester.getRect(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.getRect(button), place);
      final message = tester.getRect(find.byType(CaregiverStatus));
      expect(message.bottom, lessThanOrEqualTo(place.top));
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

    await undo(tester);
    expect(store.saved!.active.byId('food')!.isVisible, isTrue);
    expect(find.textContaining('Undone.'), findsOneWidget);
    expect(isEnabled(tester, const Key('edit-undo')), isFalse);
    // The bar stays as tall, so the list above does not move.
    expect(tester.getRect(find.byKey(detailList)), list);

    await redo(tester);
    expect(store.saved!.active.byId('food')!.isVisible, isFalse);
  });

  testWidgets('a double tap never reaches an Undo or Redo that has just come '
      'up under the finger', (tester) async {
    final store = FakeBoardLibraryStore();
    await pumpCareBridge(tester, boardStore: store);
    await openEditor(tester);
    await openChoice(tester, 'food');
    await tapIn(tester, detailList, const Key('choice-visibility'));
    bool isVisible() => store.saved!.active.byId('food')!.isVisible;
    Future<void> tapUndoAndRedo() async {
      for (final key in ['edit-undo', 'edit-redo']) {
        await tester.tap(find.byKey(Key(key)), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    final places = [
      for (final key in ['edit-undo', 'edit-redo'])
        tester.getRect(find.byKey(Key(key))),
    ];
    await tapUndoAndRedo();
    expect(isVisible(), isFalse);

    // Neither moves into the place of the other when it is used.
    await undo(tester);
    expect(isVisible(), isTrue);
    expect([
      for (final key in ['edit-undo', 'edit-redo'])
        tester.getRect(find.byKey(Key(key))),
    ], places);
    await tester.tapAt(places.first.center);
    await tester.pumpAndSettle();
    expect(isVisible(), isTrue);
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
