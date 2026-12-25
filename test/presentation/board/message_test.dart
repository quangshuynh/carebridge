// What was said last stays readable on every screen: whoever is listening
// may have to read it, with the sound off or in a noisy place.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _screens = {
  'a very small phone': (Size(320, 568), FakeViewPadding(top: 20)),
  'a small phone': (Size(360, 640), FakeViewPadding(top: 24, bottom: 48)),
  'a phone': (Size(390, 844), FakeViewPadding(top: 47, bottom: 34)),
  'a very small phone held sideways': (Size(568, 320), FakeViewPadding.zero),
  'a small phone held sideways': (Size(640, 360), FakeViewPadding(top: 24)),
  'an older phone held sideways': (Size(667, 375), FakeViewPadding.zero),
  'a phone held sideways': (
    Size(844, 390),
    FakeViewPadding(left: 47, right: 47, bottom: 21),
  ),
  'a small tablet': (Size(600, 960), FakeViewPadding(top: 24, bottom: 48)),
  'a tablet held sideways': (
    Size(1180, 820),
    FakeViewPadding(top: 24, bottom: 20),
  ),
};

Iterable<RenderParagraph> _paragraphs(WidgetTester tester) =>
    tester.renderObjectList<RenderParagraph>(
      find.descendant(
        of: find.byKey(const Key('confirmation-phrase')),
        matching: find.byType(RichText),
      ),
    );

/// Chooses everything on [board] and returns the phrases that were cut.
Future<Set<String>> _cutPhrases(
  WidgetTester tester,
  Board board,
  (Size, FakeViewPadding) screen,
) async {
  var time = DateTime(2026);
  await pumpCareBridge(
    tester,
    size: screen.$1,
    padding: screen.$2,
    boardStore: FakeBoardLibraryStore(
      BoardLibrary(boards: [board], activeId: board.id),
    ),
    now: () => time,
  );
  final cut = <String>{};
  for (final choice in board.everyChoice) {
    time = time.add(const Duration(seconds: 6));
    boardController(tester).activate(choice);
    await tester.pump();
    for (final paragraph in _paragraphs(tester)) {
      if (paragraph.didExceedMaxLines) cut.add(paragraph.text.toPlainText());
    }
  }
  await tester.pumpWidget(const SizedBox());
  return cut;
}

void main() {
  setUpAll(loadSdkFonts);

  for (final MapEntry(key: name, value: screen) in _screens.entries) {
    testWidgets('every ready-made phrase is whole on $name', (tester) async {
      for (final languages in const [
        BoardLanguages.english,
        BoardLanguages(
          shown: [BoardLanguage.vietnamese, BoardLanguage.english],
          spoken: [BoardLanguage.vietnamese],
        ),
      ]) {
        for (final kind in [ReadyMadeBoard.original, ReadyMadeBoard.everyday]) {
          final board = ReadyMadeBoards.build(
            kind,
            name: 'Home',
            languages: languages,
            self: VietnameseSelf.con,
          );
          expect(
            await _cutPhrases(tester, board, screen),
            isEmpty,
            reason: '${kind.name} in ${languages.shown.first.name}',
          );
        }
      }
    });
  }

  testWidgets('a long phrase a caregiver wrote is whole on a phone, and most '
      'of them on a very small one', (tester) async {
    for (final (screen, phrase) in [
      (
        'a phone',
        'I would like to go outside and sit under the big tree by the lake '
            'with Grandma and have a cold drink before we go home.',
      ),
      (
        'a very small phone',
        'I would like to go outside and sit under the big tree.',
      ),
    ]) {
      expect(
        await _cutPhrases(
          tester,
          boardOf([englishChoice('tree', phrase: phrase)]),
          _screens[screen]!,
        ),
        isEmpty,
        reason: screen,
      );
    }
  });
}
