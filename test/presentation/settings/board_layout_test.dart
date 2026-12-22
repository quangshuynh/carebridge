// How a board is laid out: the number of choices on one page, and its extra
// buttons.
import 'dart:ui' show Tristate;

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/presentation/widgets/communication_choice_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/fake_recent_choices_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _layout = Key('layout-list');
const _status = Key('layout-status');

BoardLibrary _twoBoards() => BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([englishChoice('food')], name: 'Home'),
    boardOf([englishChoice('bus')], id: 'board-2', name: 'School'),
  ],
);

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  setUp(() => store = FakeBoardLibraryStore(_twoBoards()));

  Future<void> openLayout(
    WidgetTester tester, {
    FakeRecentChoicesStore? recent,
  }) async {
    await pumpCareBridge(tester, boardStore: store, recentStore: recent);
    await openFromSettings(tester, const Key('settings-layout'));
  }

  BoardOptions saved([String id = 'board-1']) => store.saved!.byId(id)!.options;

  testWidgets('a board shows all its choices at once until a number is picked, '
      'which is saved at once and can be undone', (tester) async {
    final semantics = tester.ensureSemantics();
    await openLayout(tester);
    expect(
      tester.getSemantics(find.byKey(const Key('layout-page-size-all'))),
      isSemantics(label: 'All at once', isSelected: true),
    );
    await tapIn(tester, _layout, const Key('layout-page-size-4'));
    expect(saved(), const BoardOptions(choicesPerPage: 4));
    expect(statusOf(tester, _status), 'Saved. The board shows this change.');
    expect(
      tester.getSemantics(find.byKey(const Key('layout-page-size-4'))),
      isSemantics(label: '4', isSelected: true),
    );
    await undo(tester);
    expect(saved(), const BoardOptions());
    semantics.dispose();
  });

  testWidgets('a picture of the board follows every change', (tester) async {
    store = FakeBoardLibraryStore(
      libraryOf([for (var i = 1; i <= 6; i++) englishChoice('choice$i')]),
    );
    await openLayout(tester);
    Finder shown(Finder finder) => find.descendant(
      of: find.byKey(const Key('board-picture')),
      matching: finder,
    );
    final cards = shown(find.byType(CommunicationChoiceCard));
    expect(cards, findsNWidgets(6));
    await tapIn(tester, _layout, const Key('layout-page-size-4'));
    positionOf(tester, _layout).jumpTo(0);
    await tester.pumpAndSettle();
    expect(cards, findsNWidgets(4));
    expect(shown(find.byKey(const Key('board-clear'))), findsNothing);
    await tapIn(tester, _layout, const Key('layout-clear-switch'));
    positionOf(tester, _layout).jumpTo(0);
    await tester.pumpAndSettle();
    expect(shown(find.byKey(const Key('board-clear'))), findsOneWidget);
  });

  testWidgets('every number of choices can be picked, and none moves when '
      'another is', (tester) async {
    await openLayout(tester);
    await reveal(
      tester,
      _layout,
      find.byKey(const Key('layout-page-size-all')),
    );
    List<Rect> places() => [
      for (final id in ['all', ...BoardOptions.pageSizes])
        tester.getRect(find.byKey(Key('layout-page-size-$id'))),
    ];
    final before = places();
    for (final size in BoardOptions.pageSizes) {
      await tester.tap(find.byKey(Key('layout-page-size-$size')));
      await tester.pumpAndSettle();
      expect(saved().choicesPerPage, size);
      expect(places(), before);
    }
    await tester.tap(find.byKey(const Key('layout-page-size-all')));
    await tester.pumpAndSettle();
    expect(saved().choicesPerPage, isNull);
  });

  for (final (name, turnedOn) in [
    ('keep-places', const BoardOptions(keepsPlaces: true)),
    ('favorites', const BoardOptions(showsFavorites: true)),
    ('recent', const BoardOptions(showsRecent: true)),
    ('clear', const BoardOptions(showsClear: true)),
  ]) {
    testWidgets('$name is off at first; its switch changes nothing else and '
        'says so in words', (tester) async {
      final semantics = tester.ensureSemantics();
      final toggle = find.byKey(Key('layout-$name-switch'));
      String state() =>
          tester.widget<Text>(find.byKey(Key('layout-$name-state'))).data!;
      await openLayout(tester);
      await reveal(tester, _layout, toggle);
      expect(state(), 'Off');
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(saved(), turnedOn);
      expect(state(), 'On');
      expect(
        tester
            .getSemantics(toggle)
            .getSemanticsData()
            .flagsCollection
            .isToggled,
        Tristate.isTrue,
      );
      await tapIn(tester, _layout, Key('layout-$name-switch'));
      expect(saved(), const BoardOptions());
      semantics.dispose();
    });
  }

  testWidgets('turning off recent choices forgets them, as it says', (
    tester,
  ) async {
    final home = _twoBoards().active;
    store = FakeBoardLibraryStore(
      _twoBoards().withBoard(
        home.withOptions(const BoardOptions(showsRecent: true)),
      ),
    );
    final recent = FakeRecentChoicesStore({
      'board-1': ['food'],
    });
    await openLayout(tester, recent: recent);
    await reveal(
      tester,
      _layout,
      find.byKey(const Key('layout-recent-switch')),
    );
    expect(find.textContaining('turning this off forgets them'), findsOne);
    await tapIn(tester, _layout, const Key('layout-recent-switch'));
    expect(recent.saved, isEmpty);
  });

  testWidgets('the layout of a board that is not in use is its own, and the '
      'page says when it will show', (tester) async {
    await pumpCareBridge(tester, boardStore: store);
    await openFromSettings(tester, const Key('settings-boards'));
    await tapIn(
      tester,
      const Key('boards-list'),
      const Key('boards-row-board-2'),
    );
    await tapIn(tester, const Key('board-list'), const Key('board-layout'));
    expect(find.text('Board: School'), findsOneWidget);
    await tapIn(tester, _layout, const Key('layout-page-size-2'));
    expect(saved('board-2').choicesPerPage, 2);
    expect(saved().choicesPerPage, isNull);
    expect(
      statusOf(tester, _status),
      'Saved. The change shows once this board is in use.',
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('2 on one page'), findsOneWidget);
  });

  testWidgets('names the board only when there are several', (tester) async {
    store = FakeBoardLibraryStore(libraryOf([englishChoice('food')]));
    await openLayout(tester);
    expect(find.byKey(const Key('layout-board')), findsNothing);
  });

  testWidgets('a change that cannot be saved is not shown, and the page says '
      'so', (tester) async {
    await openLayout(tester);
    store.saveError = StateError('disk full');
    await tapIn(tester, _layout, const Key('layout-favorites-switch'));
    expect(
      tester.widget<Text>(find.byKey(const Key('layout-favorites-state'))).data,
      'Off',
    );
    expect(statusOf(tester, _status), contains('could not be saved'));
  });

  testWidgets('works with a keyboard alone', (tester) async {
    await openLayout(tester);
    await tabTo(tester, const Key('layout-page-size-6'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tabTo(tester, const Key('layout-clear-switch'));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(saved(), const BoardOptions(choicesPerPage: 6, showsClear: true));
  });

  for (final (name, size, textScale, preferences) in settingsPageSizes) {
    testWidgets('the page fits $name', (tester) async {
      await pumpCareBridge(
        tester,
        size: size,
        textScale: textScale,
        boardStore: store,
        store: FakePreferencesStore(preferences),
      );
      await openFromSettings(tester, const Key('settings-layout'));
      await expectPageFits(tester, _layout);
      await tapIn(tester, _layout, const Key('layout-page-size-12'));
      await expectPageFits(tester, _layout);
      await tapIn(tester, _layout, const Key('layout-back-to-board'));
      expect(boardOrder(tester), ['food']);
    });
  }
}
