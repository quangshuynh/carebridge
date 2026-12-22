import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _ids = ['a', 'b', 'c', 'd', 'e', 'f'];

final _library = BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([
      for (final id in _ids) englishChoice(id),
    ], name: 'Home').copyWith(favoriteIds: _ids),
  ],
);

/// Every page that changes boards: its list, the key of its message, and the
/// links that lead there, each in the list it is in.
const _pages = [
  (
    list: editorList,
    status: Key('choices-status'),
    path: [(settingsList, 'settings-edit-choices')],
  ),
  (
    list: detailList,
    status: Key('choice-status'),
    path: [
      (settingsList, 'settings-edit-choices'),
      (editorList, 'choices-row-c'),
    ],
  ),
  (
    list: favoritesList,
    status: Key('favorites-status'),
    path: [
      (settingsList, 'settings-edit-choices'),
      (editorList, 'choices-favorites'),
    ],
  ),
  (
    list: Key('boards-list'),
    status: Key('boards-status'),
    path: [(settingsList, 'settings-boards')],
  ),
  (
    list: Key('board-list'),
    status: Key('board-status'),
    path: [
      (settingsList, 'settings-boards'),
      (Key('boards-list'), 'boards-row-board-1'),
    ],
  ),
  (
    list: Key('layout-list'),
    status: Key('layout-status'),
    path: [(settingsList, 'settings-layout')],
  ),
  (
    list: Key('languages-list'),
    status: Key('languages-status'),
    path: [(settingsList, 'settings-languages')],
  ),
];

const _undo = Key('edit-undo');
const _redo = Key('edit-redo');

void main() {
  late FakeBoardLibraryStore store;
  setUpAll(loadSdkFonts);

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(360, 800),
    double textScale = 1,
    MenuLanguage language = MenuLanguage.english,
  }) async {
    store = FakeBoardLibraryStore(_library);
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      boardStore: store,
      store: FakePreferencesStore(Preferences(menuLanguage: language)),
    );
  }

  Future<void> goTo(WidgetTester tester, List<(Key, String)> path) async {
    for (final (list, link) in path) {
      await tapIn(tester, list, Key(link));
    }
  }

  /// Four presses at [place], a second apart, as somebody makes who moves
  /// something by several places without looking at the bottom of the page.
  Future<void> pressFourTimes(WidgetTester tester, Offset place) async {
    for (var press = 0; press < 4; press++) {
      await tester.tapAt(place);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
    }
  }

  for (final size in const [
    Size(320, 568),
    Size(360, 640),
    Size(360, 800),
    Size(412, 915),
    Size(844, 390),
    Size(915, 412),
    Size(820, 1180),
  ]) {
    group('on ${size.width.round()} x ${size.height.round()}', () {
      testWidgets('"Move later" moves a choice with every press, also at the '
          'lower edge of the page', (tester) async {
        for (final isLeft in [true, false]) {
          await tester.pumpWidget(const SizedBox());
          await start(tester, size: size);
          await openEditor(tester);
          await openChoice(tester, 'a');
          final button = find.byKey(const Key('choice-move-later'));
          await reveal(tester, detailList, button);
          await Scrollable.ensureVisible(tester.element(button), alignment: 1);
          await tester.pumpAndSettle();
          final place = tester.getRect(button);
          await pressFourTimes(
            tester,
            isLeft ? place.centerLeft + const Offset(60, 0) : place.center,
          );
          expect(outline(store.saved!.active.choices), 'b c d e a f');
        }
      });

      testWidgets('"Later" moves a favorite with every press', (tester) async {
        for (final id in ['a', 'b']) {
          await tester.pumpWidget(const SizedBox());
          await start(tester, size: size);
          await openEditor(tester);
          await tapIn(tester, editorList, const Key('choices-favorites'));
          final button = find.byKey(Key('favorites-later-$id'));
          await reveal(tester, favoritesList, button);
          await Scrollable.ensureVisible(tester.element(button), alignment: 1);
          await tester.pumpAndSettle();
          await pressFourTimes(tester, tester.getCenter(button));
          expect(
            store.saved!.active.favoriteIds.indexOf(id),
            _ids.indexOf(id) + 4,
          );
        }
      });
    });
  }

  for (final (size, textScale, language) in const [
    (Size(320, 568), 1.0, MenuLanguage.vietnamese),
    (Size(320, 568), 2.0, MenuLanguage.english),
    (Size(360, 800), 1.0, MenuLanguage.english),
    (Size(360, 800), 2.0, MenuLanguage.vietnamese),
    (Size(844, 390), 1.0, MenuLanguage.vietnamese),
    (Size(1024, 768), 1.0, MenuLanguage.english),
  ]) {
    testWidgets('on ${size.width.round()} x ${size.height.round()}, text '
        '$textScale, ${language.name}: the bar is there from the start and '
        'nothing moves when it says something', (tester) async {
      await start(tester, size: size, textScale: textScale, language: language);
      await holdSettingsButton(tester);
      final library = careBridge(tester).library;
      for (final page in _pages) {
        await goTo(tester, page.path);
        final list = tester.getRect(find.byKey(page.list));
        final undoButton = tester.getRect(find.byKey(_undo));
        final redoButton = tester.getRect(find.byKey(_redo));
        expect(find.byKey(const Key('edit-idle')), findsOneWidget);
        expect(find.byKey(page.status), findsNothing);
        expect(canPress(tester, _undo), isFalse);
        // At least four tenths of the screen stay for the page.
        expect(list.height, greaterThan(size.height * 0.4));

        Future<void> staysInPlace(Future<void> Function() change) async {
          await change();
          await tester.pumpAndSettle();
          expect(find.byKey(page.status), findsOneWidget);
          expect(tester.getRect(find.byKey(page.list)), list);
          expect(tester.getRect(find.byKey(_undo)), undoButton);
          expect(tester.getRect(find.byKey(_redo)), redoButton);
          expect(tester.takeException(), isNull);
        }

        await staysInPlace(
          () => library.edit(
            'board-1',
            (board) =>
                board.withOptions(const BoardOptions(showsFavorites: true)),
          ),
        );
        expect(canPress(tester, _undo), isTrue);
        await staysInPlace(() => tester.tap(find.byKey(_undo)));
        expect(canPress(tester, _undo), isFalse);
        expect(store.saved, _library);
        await staysInPlace(() => tester.tap(find.byKey(_redo)));
        await staysInPlace(() => tester.tap(find.byKey(_undo)));
        expect(store.saved, _library);

        for (final _ in page.path) {
          await goBack(tester);
        }
      }
    });
  }

  testWidgets('a longer message about a failure moves neither button', (
    tester,
  ) async {
    await start(tester, size: const Size(320, 568));
    await openEditor(tester);
    await openChoice(tester, 'a');
    final before = [
      for (final key in [_undo, _redo]) tester.getRect(find.byKey(key)),
    ];
    store.saveError = StateError('disk full');
    await tapIn(tester, detailList, const Key('choice-move-later'));
    expect(
      statusText(tester, const Key('choice-status')),
      'This change could not be saved. Nothing changed. Try again.',
    );
    expect([
      for (final key in [_undo, _redo]) tester.getRect(find.byKey(key)),
    ], before);
    expectWholeWords(tester);
  });

  group('what was changed can be undone', () {
    Future<void> deleteChoice(WidgetTester tester) async {
      await start(tester);
      await openEditor(tester);
      await openChoice(tester, 'b');
      await tapIn(tester, detailList, const Key('choice-delete'));
      await answer(tester, const Key('choice-delete-confirm'));
      expect(outline(store.saved!.active.choices), 'a c d e f');
    }

    testWidgets('on every page that changes boards', (tester) async {
      for (final page in _pages.reversed) {
        await tester.pumpWidget(const SizedBox());
        await deleteChoice(tester);
        await goBack(tester);
        await goTo(tester, page.path);
        expect(find.byKey(page.list), findsOneWidget);
        // What was said about it on another page is not repeated.
        expect(find.byKey(const Key('edit-idle')), findsOneWidget);
        await undo(tester);
        expect(store.saved, _library);
        expect(
          statusText(tester, page.status),
          'Undone. The last change was taken back.',
        );
      }
    });

    testWidgets('after a look at the board', (tester) async {
      await deleteChoice(tester);
      await backToBoard(tester, editorList, const Key('choices-back-to-board'));
      expect(choiceFinder('b'), findsNothing);
      await openEditor(tester);
      expect(find.byKey(const Key('edit-idle')), findsOneWidget);
      await undo(tester);
      expect(store.saved, _library);
    });
  });
}
