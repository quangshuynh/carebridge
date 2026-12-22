// Favorites in settings: chosen on the page of a choice, and put in order on
// a page of their own.
import 'dart:async';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/choices/choice_detail_screen.dart';
import 'package:carebridge/presentation/choices/favorites_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';

const _status = Key('favorites-status');
const _switch = Key('choice-favorite-switch');

/// Home: tea, play, rest. In play: ball, music, and book.
final _board = boardOf(
  [
    englishChoice('tea'),
    englishChoice(
      'play',
      inside: [
        englishChoice('ball'),
        englishChoice('music'),
        englishChoice('book'),
      ],
    ),
    englishChoice('rest'),
  ],
  favoriteIds: ['music', 'tea', 'book', 'rest'],
);
const _boardOutline = 'tea play(ball music book) rest';

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  Future<void> start(
    WidgetTester tester,
    Board board, {
    Size size = const Size(390, 3600),
    double textScale = 1,
    MenuLanguage menu = MenuLanguage.english,
  }) async {
    store = FakeBoardLibraryStore(libraryOf(const []).withBoard(board));
    await pumpCareBridge(
      tester,
      size: size,
      textScale: textScale,
      boardStore: store,
      store: FakePreferencesStore(Preferences(menuLanguage: menu)),
    );
    await openEditor(tester);
  }

  Future<void> openFavorites(WidgetTester tester) async {
    await tapIn(tester, editorList, const Key('choices-favorites'));
    expect(find.byType(FavoritesScreen), findsOneWidget);
  }

  List<String> saved() => store.saved!.active.favoriteIds;

  /// The ids on the page, from top to bottom.
  List<String> listed(WidgetTester tester) {
    final ids = [
      for (final choice in store.saved!.active.everyChoice)
        if (find.byKey(Key('favorites-row-${choice.id}')).evaluate().isNotEmpty)
          choice.id,
    ];
    double top(String id) =>
        tester.getRect(find.byKey(Key('favorites-row-$id'))).top;
    return ids..sort((a, b) => top(a).compareTo(top(b)));
  }

  group('the page', () {
    testWidgets('lists the favorites in their own order, with where each '
        'one is on the board', (tester) async {
      await start(tester, _board.withVisibility('play', visible: false));
      await openFavorites(tester);
      expect(listed(tester), ['music', 'tea', 'book', 'rest']);
      expect(
        tester.getSemantics(find.byKey(const Key('favorites-row-tea'))).label,
        'tea. Says: I want tea. On the first page. On the board. '
        'Position 2 of 4.',
      );
      expect(
        tester.getSemantics(find.byKey(const Key('favorites-row-book'))).label,
        'book. Says: I want book. In “play”. Not on the board because “play” '
        'is hidden. Position 3 of 4.',
      );
    });

    testWidgets('changes only the order of the favorites, and says the new '
        'place', (tester) async {
      await start(tester, _board);
      await openFavorites(tester);
      await tapIn(tester, favoritesList, const Key('favorites-earlier-book'));
      expect(saved(), ['music', 'book', 'tea', 'rest']);
      expect(listed(tester), saved());
      expect(statusText(tester, _status), '“book” is now number 2 of 4.');
      expect(outline(store.saved!.active.choices), _boardOutline);

      await tapIn(tester, favoritesList, const Key('favorites-later-music'));
      expect(saved(), ['book', 'music', 'tea', 'rest']);
      expect(statusText(tester, _status), '“music” is now number 2 of 4.');

      await undo(tester);
      expect(saved(), ['music', 'book', 'tea', 'rest']);
      expect(listed(tester), saved());
      expect(statusText(tester, _status), startsWith('Undone.'));
    });

    testWidgets('has no button for what cannot be done, and each button tells '
        'a screen reader what it moves', (tester) async {
      await start(tester, _board);
      await openFavorites(tester);
      for (final (key, label, isOn) in [
        ('favorites-earlier-music', 'Move “music” earlier', false),
        ('favorites-later-music', 'Move “music” later', true),
        ('favorites-earlier-rest', 'Move “rest” earlier', true),
        ('favorites-later-rest', 'Move “rest” later', false),
      ]) {
        expect(
          tester.getSemantics(find.byKey(Key(key))),
          isSemantics(
            label: label,
            isButton: true,
            hasEnabledState: true,
            isEnabled: isOn,
            hasTapAction: isOn,
          ),
          reason: key,
        );
      }
    });

    testWidgets('says that it is off in the board layout only when it '
        'is', (tester) async {
      const off = Key('favorites-page-off');
      await start(tester, _board);
      await openFavorites(tester);
      expect(find.byKey(off), findsOneWidget);
      await careBridge(tester).library.edit(
        _board.id,
        (board) => board.withOptions(const BoardOptions(showsFavorites: true)),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(off), findsNothing);
    });

    testWidgets('says how to add a favorite when there are none', (
      tester,
    ) async {
      await start(tester, boardOf([englishChoice('tea')]));
      await openFavorites(tester);
      expect(
        find.text(
          'There are no favorites yet. To add one, open a choice and turn on '
          '“Favorite”.',
        ),
        findsOneWidget,
      );
      await backToBoard(
        tester,
        favoritesList,
        const Key('favorites-back-to-board'),
      );
    });

    testWidgets('keeps the order when saving fails', (tester) async {
      await start(tester, _board);
      await openFavorites(tester);
      store.saveError = StateError('disk full');
      final before = tester.getRect(find.byKey(const Key('favorites-row-tea')));
      await tester.tap(find.byKey(const Key('favorites-later-tea')));
      await tester.pumpAndSettle();
      expect(
        statusText(tester, _status),
        'This change could not be saved. Nothing changed. Try again.',
      );
      expect(listed(tester), _board.favoriteIds);
      expect(
        tester.getRect(find.byKey(const Key('favorites-row-tea'))),
        before,
      );
    });

    testWidgets('moves a favorite once when pressed twice while it is being '
        'saved', (tester) async {
      await start(tester, _board);
      await openFavorites(tester);
      store.pendingSave = Completer();
      await tester.tap(find.byKey(const Key('favorites-later-music')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('favorites-later-music')));
      await tester.pump();
      store.pendingSave!.complete();
      await tester.pumpAndSettle();
      expect(store.saveCount, 1);
      expect(saved(), ['tea', 'music', 'book', 'rest']);
    });
  });

  for (final (name, size, textScale, menu) in [
    ('a phone', const Size(390, 844), 1.0, MenuLanguage.english),
    (
      'a small phone at 2x text',
      const Size(320, 568),
      2.0,
      MenuLanguage.vietnamese,
    ),
    ('a phone on its side', const Size(844, 390), 1.0, MenuLanguage.english),
    ('a tablet', const Size(1024, 1366), 1.0, MenuLanguage.english),
  ]) {
    testWidgets('on $name the pressed button stays under the finger all the '
        'way, and the whole page can still be reached', (tester) async {
      await start(tester, _board, size: size, textScale: textScale, menu: menu);
      await openFavorites(tester);
      for (final (key, order) in [
        ('favorites-later-music', ['tea', 'book', 'rest', 'music']),
        ('favorites-earlier-music', ['music', 'tea', 'book', 'rest']),
      ]) {
        final button = find.byKey(Key(key));
        await reveal(tester, favoritesList, button);
        final place = tester.getRect(button);
        for (var presses = 0; presses < 3; presses++) {
          await tester.tapAt(place.center);
          await tester.pumpAndSettle();
          expect(tester.getRect(button), place, reason: '$key, $presses');
        }
        expect(saved(), order);
      }
      for (final key in ['favorites-back-to-board', 'favorites-row-rest']) {
        final part = find.byKey(Key(key));
        await reveal(tester, favoritesList, part);
        final page = tester.getRect(find.byKey(favoritesList));
        expect(tester.getRect(part).overlaps(page), isTrue, reason: key);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a keyboard moves a favorite again and again, and goes on from '
      'the other button at the end', (tester) async {
    await start(tester, _board, size: const Size(390, 844));
    await openFavorites(tester);
    const later = Key('favorites-later-book');
    const earlier = Key('favorites-earlier-book');
    await tabTo(tester, earlier);
    for (final (order, focused) in [
      (['music', 'book', 'tea', 'rest'], earlier),
      // First now, so it can only go later.
      (['book', 'music', 'tea', 'rest'], later),
      (['music', 'book', 'tea', 'rest'], later),
      (['music', 'tea', 'book', 'rest'], later),
      // And here only earlier.
      (['music', 'tea', 'rest', 'book'], earlier),
      (['music', 'tea', 'book', 'rest'], earlier),
    ]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(saved(), order);
      expect(hasFocus(tester, focused), isTrue, reason: '$order');
    }
  });

  testWidgets('a deleted favorite leaves the page and comes back in its place '
      'when undone', (tester) async {
    await start(tester, _board);
    await openFavorites(tester);
    await tapIn(tester, favoritesList, const Key('favorites-row-tea'));
    expect(find.byType(ChoiceDetailScreen), findsOneWidget);
    await tapIn(tester, detailList, const Key('choice-delete'));
    await tester.tap(find.byKey(const Key('choice-delete-confirm')));
    await tester.pumpAndSettle();
    expect(find.byType(FavoritesScreen), findsOneWidget);
    expect(statusText(tester, _status), '“tea” was deleted.');
    expect(listed(tester), ['music', 'book', 'rest']);

    await undo(tester);
    expect(listed(tester), ['music', 'tea', 'book', 'rest']);
    expect(store.saved!.active, _board);
  });

  testWidgets('deleting a folder takes the favorites inside out too, and '
      'undoing brings them back in order', (tester) async {
    await start(tester, _board);
    await openChoice(tester, 'play');
    await tapIn(tester, detailList, const Key('choice-delete'));
    await tester.tap(find.byKey(const Key('choice-delete-confirm')));
    await tester.pumpAndSettle();
    expect(saved(), ['tea', 'rest']);
    await undo(tester);
    expect(saved(), ['music', 'tea', 'book', 'rest']);
  });

  group('the page of a choice', () {
    testWidgets('makes it the last favorite, or takes it out, without moving '
        'it on the board', (tester) async {
      await start(tester, _board);
      await openFolder(tester, 'play');
      await openChoice(tester, 'ball');
      await tapIn(tester, detailList, _switch);
      expect(saved(), ['music', 'tea', 'book', 'rest', 'ball']);
      expect(outline(store.saved!.active.choices), _boardOutline);
      expect(find.textContaining('The favorites page is off.'), findsOneWidget);
      await tapIn(tester, detailList, _switch);
      expect(saved(), _board.favoriteIds);
    });

    testWidgets('says that a folder cannot be a favorite', (tester) async {
      await start(tester, _board);
      await openChoice(tester, 'play');
      await reveal(tester, detailList, find.byKey(_switch));
      expect(canPress(tester, _switch), isFalse);
      expect(
        find.text(
          'Also shown on the favorites page, unless it opens more choices.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('says that there can be no more favorites, and still takes '
        'one out', (tester) async {
      final ids = [for (var i = 1; i <= 24; i++) 'dish-$i'];
      await start(
        tester,
        boardOf([
          englishChoice('tea'),
          englishChoice(
            'food',
            inside: [for (final id in ids) englishChoice(id)],
          ),
        ], favoriteIds: ids),
      );
      const why = 'There are 24 favorites, the most there can be.';
      await openChoice(tester, 'tea');
      expect(canPress(tester, _switch), isFalse);
      expect(find.textContaining(why), findsOneWidget);
      await goBack(tester);

      await openFolder(tester, 'food');
      await openChoice(tester, 'dish-5');
      expect(find.textContaining(why), findsNothing);
      await tapIn(tester, detailList, _switch);
      expect(saved(), hasLength(23));
      expect(canPress(tester, _switch), isTrue);
    });
  });
}
