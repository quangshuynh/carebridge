import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_speech_service.dart';
import '../support/fake_tactile_feedback.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';

const _choiceIds = ['food', 'drink', 'drive', 'help', 'rest', 'finished'];

/// Realistic longer content a caregiver might configure.
final _longContent = libraryOf([
  englishChoice(
    'television',
    label: 'Watch television',
    phrase: 'I would like to watch television now, please.',
    picture: const IconPicture('tv'),
  ),
  englishChoice(
    'headphones',
    label: 'Headphones',
    phrase: 'Can you help me find my headphones, please?',
    picture: const IconPicture('headphones'),
  ),
  englishChoice(
    'bathroom',
    label: 'Bathroom',
    phrase: 'I need to use the bathroom.',
    picture: const IconPicture('toilet'),
  ),
  englishChoice(
    'outside',
    label: 'Go outside',
    phrase: 'I want to go outside for a walk.',
    picture: const IconPicture('tree'),
  ),
]);

Future<void> _pumpBoard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  FakeViewPadding padding = FakeViewPadding.zero,
  BoardLibrary? library,
  FakeSpeechService? speech,
  FakeTactileFeedback? haptics,
}) => pumpCareBridge(
  tester,
  size: size,
  textScale: textScale,
  padding: padding,
  boardStore: library == null ? null : FakeBoardLibraryStore(library),
  speech: speech,
  haptics: haptics,
);

Finder _choice(String id) => find.byKey(Key('choice-$id'));

RenderParagraph _paragraphIn(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(of: finder, matching: find.byType(RichText)).first,
    );

void main() {
  setUpAll(loadSdkFonts);

  testWidgets('configured choices render and activation confirms phrase', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _pumpBoard(tester, speech: speech);
    for (final label in [
      'Food',
      'Drink',
      'Drive',
      'Help',
      'Rest',
      'Finished',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(_choice('drive'));
    await tester.pump();
    expect(find.text('I want to go for a drive.'), findsOneWidget);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
    expect(speech.spokenPhrases, ['I want to go for a drive.']);
  });

  testWidgets('the board is usable on the first frame, before any speech', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _pumpBoard(tester, speech: speech);
    for (final id in _choiceIds) {
      expect(_choice(id).hitTestable(), findsOneWidget);
    }
    expect(speech.spokenPhrases, isEmpty);
    expect(speech.stopCount, 0);
  });

  testWidgets('visual confirmation survives a speech failure', (tester) async {
    final speech = FakeSpeechService()..error = StateError('no voice');
    await _pumpBoard(tester, speech: speech);
    await tester.tap(_choice('help'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('I need help.'), findsOneWidget);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
  });

  testWidgets('a choice looks chosen at once instead of easing in', (
    tester,
  ) async {
    await _pumpBoard(tester);
    final card = find.ancestor(
      of: _choice('help'),
      matching: find.byType(PhysicalShape),
    );
    ShapeBorder drawn() =>
        (tester.widget<PhysicalShape>(card.first).clipper as ShapeBorderClipper)
            .shape;
    final before = drawn();
    await tester.tap(_choice('help'));
    await tester.pump();
    final atOnce = drawn();
    expect(atOnce, isNot(before));
    await tester.pumpAndSettle();
    expect(drawn(), atOnce);
  });

  testWidgets('choice exposes accessible button semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await _pumpBoard(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Drive')),
      matchesSemantics(
        label: 'Drive',
        hint: 'Says: I want to go for a drive.',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('semantics follow the selection and announce the phrase', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pumpBoard(tester);
    expect(
      find.bySemanticsLabel('Choose what you want to say'),
      findsOneWidget,
    );

    await tester.tap(_choice('drive'));
    await tester.pump();
    await tester.tap(_choice('food'));
    await tester.pump();

    expect(
      tester.getSemantics(find.bySemanticsLabel('Food')),
      matchesSemantics(
        label: 'Food',
        hint: 'Says: I would like something to eat.',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Drive')),
      matchesSemantics(
        label: 'Drive',
        hint: 'Says: I want to go for a drive.',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasSelectedState: true,
        isSelected: false,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel('Selected. I would like something to eat.'),
      ),
      matchesSemantics(
        label: 'Selected. I would like something to eat.',
        isLiveRegion: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('confirmation is non-modal: another choice replaces it at once', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _pumpBoard(tester, speech: speech);
    await tester.tap(_choice('food'));
    await tester.pump();
    expect(_choice('drink').hitTestable(), findsOneWidget);
    await tester.tap(_choice('drink'));
    await tester.pump();

    expect(find.text('I would like a drink.'), findsOneWidget);
    expect(find.text('I would like something to eat.'), findsNothing);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(speech.spokenPhrases, [
      'I would like something to eat.',
      'I would like a drink.',
    ]);
  });

  testWidgets('a rapid double tap acknowledges once', (tester) async {
    final speech = FakeSpeechService();
    final haptics = FakeTactileFeedback();
    await _pumpBoard(tester, speech: speech, haptics: haptics);
    await tester.tap(_choice('help'));
    await tester.tap(_choice('help'));
    await tester.pump();

    expect(haptics.acknowledgements, 1);
    expect(speech.spokenPhrases, ['I need help.']);
  });

  testWidgets('a haptic failure still communicates', (tester) async {
    final speech = FakeSpeechService();
    final haptics = FakeTactileFeedback()..error = StateError('no motor');
    await _pumpBoard(tester, speech: speech, haptics: haptics);
    await tester.tap(_choice('rest'));
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('I need to rest.'), findsOneWidget);
    expect(speech.spokenPhrases, ['I need to rest.']);
  });

  testWidgets('leaving the foreground stops speech but keeps the selection', (
    tester,
  ) async {
    final speech = FakeSpeechService();
    await _pumpBoard(tester, speech: speech);
    await tester.tap(_choice('help'));
    await tester.pump();

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(speech.stopCount, 1);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('I need help.'), findsOneWidget);
    expect(find.byKey(const Key('selected-check')), findsOneWidget);
    expect(speech.spokenPhrases, ['I need help.'], reason: 'nothing replays');
  });

  testWidgets('losing focus alone does not interrupt speech', (tester) async {
    final speech = FakeSpeechService();
    await _pumpBoard(tester, speech: speech);
    await tester.tap(_choice('food'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(speech.stopCount, 0);
  });

  testWidgets('a long phrase does not move the choices', (tester) async {
    await _pumpBoard(tester, library: _longContent, textScale: 1.5);
    final before = tester.getRect(_choice('bathroom'));
    await tester.tap(_choice('headphones'));
    await tester.pumpAndSettle();
    expect(tester.getRect(_choice('bathroom')), before);
  });

  const phone = FakeViewPadding(top: 47, bottom: 34);
  const phoneLandscape = FakeViewPadding(left: 47, right: 47, bottom: 21);
  const tablet = FakeViewPadding(top: 24, bottom: 20);
  for (final viewport in [
    (name: 'narrow phone', size: const Size(320, 568), padding: phone),
    (name: 'phone', size: const Size(390, 844), padding: phone),
    (name: 'large phone', size: const Size(430, 932), padding: phone),
    (
      name: 'narrow phone landscape',
      size: const Size(568, 320),
      padding: FakeViewPadding.zero,
    ),
    (
      name: 'phone landscape',
      size: const Size(844, 390),
      padding: phoneLandscape,
    ),
    (name: 'tablet portrait', size: const Size(768, 1024), padding: tablet),
    (name: 'tablet landscape', size: const Size(1024, 768), padding: tablet),
    (
      name: 'large tablet landscape',
      size: const Size(1366, 1024),
      padding: tablet,
    ),
    (
      name: 'desktop window',
      size: const Size(1440, 900),
      padding: FakeViewPadding.zero,
    ),
    (
      name: 'full desktop screen',
      size: const Size(1920, 1080),
      padding: FakeViewPadding.zero,
    ),
  ]) {
    for (final textScale in [1.0, 2.0, 3.0]) {
      testWidgets('${viewport.name} at ${textScale}x text shows every choice '
          'whole, on screen, and clear of the confirmation', (tester) async {
        await _pumpBoard(
          tester,
          size: viewport.size,
          padding: viewport.padding,
          textScale: textScale,
        );
        await tester.tap(_choice('finished'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final screen = Offset.zero & viewport.size;
        final confirmation = tester.getRect(
          find.byKey(const Key('confirmation-banner')),
        );
        for (final id in _choiceIds) {
          final card = tester.getRect(_choice(id));
          expect(_choice(id).hitTestable(), findsOneWidget, reason: id);
          expect(screen.intersect(card), card, reason: '$id on screen');
          expect(card.shortestSide, greaterThanOrEqualTo(110), reason: id);
          expect(confirmation.overlaps(card), isFalse, reason: id);
          expect(
            _paragraphIn(tester, _choice(id)).didExceedMaxLines,
            isFalse,
            reason: '$id label truncated',
          );
        }
        expect(
          _paragraphIn(
            tester,
            find.byKey(const Key('confirmation-phrase')),
          ).didExceedMaxLines,
          isFalse,
        );
      });
    }
  }

  for (final viewport in [
    const Size(390, 844),
    const Size(844, 390),
    const Size(1024, 768),
  ]) {
    testWidgets('long realistic labels and phrases stay whole at $viewport '
        'with 2x text', (tester) async {
      await _pumpBoard(
        tester,
        size: viewport,
        library: _longContent,
        textScale: 2,
      );
      await tester.tap(_choice('television'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (final id in ['television', 'headphones', 'bathroom', 'outside']) {
        expect(
          _paragraphIn(tester, _choice(id)).didExceedMaxLines,
          isFalse,
          reason: id,
        );
      }
      expect(
        find.text('I would like to watch television now, please.'),
        findsOneWidget,
      );
      expect(
        _paragraphIn(
          tester,
          find.byKey(const Key('confirmation-phrase')),
        ).didExceedMaxLines,
        isFalse,
      );
    });
  }

  testWidgets('a small window shows every choice at once while they are large '
      'enough, and turns pages otherwise', (tester) async {
    var time = DateTime(2026);
    for (final (size, pages) in const [
      (Size(320, 320), 1),
      (Size(230, 400), 1),
      (Size(300, 340), 3),
      (Size(200, 480), 3),
    ]) {
      await pumpCareBridge(tester, size: size, now: () => time);
      expect(tester.takeException(), isNull);
      final seen = <String>[];
      for (var page = 1; page <= pages; page++) {
        for (final id in ReadyMadeBoards.originalIds) {
          if (_choice(id).evaluate().isEmpty) continue;
          expect(_choice(id).hitTestable(), findsOneWidget);
          expect(
            tester.getSize(_choice(id)).shortestSide,
            greaterThanOrEqualTo(84),
          );
          seen.add(id);
        }
        final next = find.byKey(const Key('board-next'));
        expect(next, pages == 1 ? findsNothing : findsOneWidget);
        if (page < pages) await tester.tap(next);
        time = time.add(const Duration(seconds: 1));
        await tester.pump();
      }
      expect(seen, ReadyMadeBoards.originalIds, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
