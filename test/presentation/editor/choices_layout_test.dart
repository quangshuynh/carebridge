// Every page about choices, on the smallest and largest screens CareBridge
// supports and in both languages: nothing overflows, no word is split or cut
// off, and everything can be reached and pressed.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

void main() {
  setUpAll(loadSdkFonts);

  /// Reads the question on screen, then answers it with [key].
  Future<void> readAndAnswer(WidgetTester tester, Key key) async {
    expectWholeWords(tester);
    await answer(tester, key);
  }

  for (final (name, size, textScale) in [
    ('a phone', const Size(390, 844), 1.0),
    ('a small phone at 2x text', const Size(320, 568), 2.0),
    ('a phone on its side at 2x text', const Size(844, 390), 2.0),
    ('a tablet', const Size(1024, 1366), 1.0),
  ]) {
    for (final (language, menu, languages) in [
      ('English', MenuLanguage.english, BoardLanguages.english),
      (
        'Vietnamese',
        MenuLanguage.vietnamese,
        const BoardLanguages(
          shown: [BoardLanguage.vietnamese, BoardLanguage.english],
          spoken: [BoardLanguage.vietnamese],
        ),
      ),
    ]) {
      testWidgets('on $name in $language', (tester) async {
        final board = ReadyMadeBoards.build(
          ReadyMadeBoard.everyday,
          name: 'Home',
          languages: languages,
          self: VietnameseSelf.con,
        ).copyWith(favoriteIds: ['more', 'bathroom', 'water', 'music']);
        final store = FakeBoardLibraryStore(
          BoardLibrary(
            boards: [
              board,
              boardOf([englishChoice('tea')], id: 'board-9', name: 'School'),
            ],
            activeId: board.id,
          ),
        );
        await pumpCareBridge(
          tester,
          size: size,
          textScale: textScale,
          boardStore: store,
          store: FakePreferencesStore(Preferences(menuLanguage: menu)),
        );
        await openEditor(tester);
        await expectPageFits(tester, editorList);
        await tapIn(tester, editorList, const Key('choices-restore-original'));
        await readAndAnswer(tester, const Key('restore-original-cancel'));

        await tapIn(tester, editorList, const Key('choices-quick-answers'));
        await expectPageFits(tester, editorList);
        await goBack(tester);

        await tapIn(tester, editorList, const Key('choices-favorites'));
        await expectPageFits(tester, favoritesList);
        await tapIn(
          tester,
          favoritesList,
          const Key('favorites-later-bathroom'),
        );
        expectWholeWords(tester);
        await goBack(tester);

        await scrollBackTo(
          tester,
          editorList,
          find.byKey(const Key('choices-row-activities')),
        );
        await openChoice(tester, 'activities');
        await expectPageFits(tester, detailList);
        await tapIn(tester, detailList, const Key('choice-delete'));
        await readAndAnswer(tester, const Key('choice-delete-cancel'));
        await tapIn(tester, detailList, const Key('choice-move-place'));
        await expectPageFits(tester, placeList);
        await tapIn(tester, placeList, const Key('place-folder-comfort'));
        expectWholeWords(tester);

        await scrollBackTo(
          tester,
          detailList,
          find.byKey(const Key('choice-inside')),
        );
        await tapIn(tester, detailList, const Key('choice-inside'));
        await expectPageFits(tester, editorList);
        await tapIn(tester, editorList, const Key('choices-add-ready'));
        await expectPageFits(tester, readyList);
        await tapIn(tester, readyList, const Key('ready-soup'));
        expectWholeWords(tester);
        await goBack(tester);
        await readAndAnswer(tester, const Key('ready-leave-cancel'));
        await tester.tap(find.byKey(const Key('ready-add')));
        await tester.pumpAndSettle();
        expect(find.byType(ChoicesEditorScreen), findsOneWidget);
        expectWholeWords(tester);

        final saved = store.saved!.active;
        expect(saved.placeOf('activities'), const BoardPlace.folder('comfort'));
        expect(
          saved.byId('activities')!.folder!.choices.last.labelIn([
            BoardLanguage.english,
          ]),
          'Soup',
        );
        expect(saved.favoriteIds, ['more', 'water', 'bathroom', 'music']);
      });
    }
  }

  testWidgets('on a small phone at 2x text a long name is made smaller in a '
      'title and in a question, never split', (tester) async {
    const label = 'Something extraordinary';
    await pumpCareBridge(
      tester,
      size: const Size(320, 568),
      textScale: 2,
      boardStore: FakeBoardLibraryStore(
        libraryOf([englishChoice('tea', label: label), englishChoice('rest')]),
      ),
    );
    await openEditor(tester);
    await openChoice(tester, 'tea');
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text(label)),
      findsOneWidget,
    );
    expectWholeWords(tester);
    await tapIn(tester, detailList, const Key('choice-delete'));
    expect(find.text('Delete “$label”?'), findsOneWidget);
    expectWholeWords(tester);
    // As wide as the page, so that less of it is out of view.
    final question = find.descendant(
      of: find.byKey(const Key('choice-delete-confirmation')),
      matching: find.byType(Material),
    );
    expect(tester.getSize(question.first).width, 320 - 2 * 16);
  });

  for (final size in const [Size(320, 568), Size(844, 390)]) {
    for (final menu in [MenuLanguage.english, MenuLanguage.vietnamese]) {
      testWidgets('on a ${size.width.round()} wide phone at 2x text in '
          '${menu.name} the status bar leaves room for the page', (
        tester,
      ) async {
        final store = FakeBoardLibraryStore(
          libraryOf([englishChoice('tea'), englishChoice('rest')]),
        );
        await pumpCareBridge(
          tester,
          size: size,
          textScale: 2,
          boardStore: store,
          store: FakePreferencesStore(Preferences(menuLanguage: menu)),
        );
        await openEditor(tester);
        await openChoice(tester, 'tea');
        // With both undo and redo offered, and the longest thing to say.
        await tapIn(tester, detailList, const Key('choice-move-later'));
        await tapIn(tester, detailList, const Key('choice-visibility'));
        await undo(tester);
        store.saveError = StateError('disk full');
        await tapIn(tester, detailList, const Key('choice-visibility'));
        expect(find.byKey(const Key('edit-undo')), findsOneWidget);
        expect(find.byKey(const Key('edit-redo')), findsOneWidget);
        expect(
          tester.getSize(find.byKey(detailList)).height,
          greaterThanOrEqualTo(100),
        );
      });
    }
  }
}
