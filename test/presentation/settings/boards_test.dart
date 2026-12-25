// Several boards in settings: which one is in use, and adding, renaming,
// copying, and deleting them.
import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:carebridge/presentation/settings/board_layout_screen.dart';
import 'package:carebridge/presentation/widgets/choice_picture.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/board_harness.dart';
import '../../support/editor_harness.dart';
import '../../support/fake_board_library_store.dart';
import '../../support/fake_preferences_store.dart';
import '../../support/sample_boards.dart';
import '../../support/sdk_fonts.dart';
import '../../support/settings_harness.dart';

const _boards = Key('boards-list');
const _board = Key('board-list');
const _form = Key('board-form-list');
const _nameField = Key('board-name-field');

/// As long as a name can be, with long words.
const _longName = 'School on Wednesdays and Grandmother too';

BoardLibrary _library({Board? inUse, int more = 0}) => BoardLibrary(
  activeId: 'board-1',
  boards: [
    inUse ??
        boardOf([
          englishChoice('food'),
          englishChoice('drink'),
          englishChoice('swing', isVisible: false),
        ], name: 'Home'),
    boardOf([englishChoice('bus')], id: 'board-2', name: 'School'),
    boardOf([], id: 'board-4', name: 'Trips'),
    for (var number = 5; number < 5 + more; number++)
      boardOf([], id: 'board-$number', name: 'Board $number'),
  ],
);

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  setUp(() => store = FakeBoardLibraryStore(_library()));

  Future<void> openBoards(WidgetTester tester) async {
    await pumpCareBridge(tester, boardStore: store);
    await openFromSettings(tester, const Key('settings-boards'));
  }

  Future<void> openBoard(WidgetTester tester, String id) async {
    await openBoards(tester);
    await tapIn(tester, _boards, Key('boards-row-$id'));
  }

  Future<void> goBack(WidgetTester tester) async {
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  List<String> names() => [for (final board in store.saved!.boards) board.name];

  testWidgets('settings say which board is in use and how many there are', (
    tester,
  ) async {
    await pumpCareBridge(tester, boardStore: store);
    await holdSettingsButton(tester);
    await reveal(
      tester,
      settingsList,
      find.byKey(const Key('settings-boards')),
    );
    expect(find.text('In use: Home. 3 boards.'), findsOneWidget);
  });

  testWidgets('the list shows each board with its pictures, name, and number '
      'of choices, and says which one is in use', (tester) async {
    final semantics = tester.ensureSemantics();
    await openBoards(tester);
    for (final (id, label, pictures) in [
      // Pictures are those on the board, so not the hidden one.
      ('board-1', 'Home. 3 choices. In use', 2),
      ('board-2', 'School. 1 choice', 1),
      ('board-4', 'Trips. No choices yet', 0),
    ]) {
      final row = find.byKey(Key('boards-row-$id'));
      expect(
        tester.getSemantics(row),
        isSemantics(label: label, isButton: true, hasTapAction: true),
      );
      expect(
        find.descendant(of: row, matching: find.byType(ChoiceSwatch)),
        findsNWidgets(pictures),
      );
    }
    expect(find.text('In use'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a board that is not in use can be tried and put in another '
      'language from its own page', (tester) async {
    await openBoard(tester, 'board-2');
    await tapIn(tester, _board, const Key('try-board'));
    expect(choiceFinder('bus'), findsOneWidget);
    expect(choiceFinder('food'), findsNothing);
    await tester.tap(find.byKey(const Key('preview-close')));
    await tester.pumpAndSettle();

    final languages = find.byKey(const Key('board-languages'));
    await reveal(tester, _board, languages);
    expect(textIn('board-languages', 'English'), findsOneWidget);
    await tester.tap(languages);
    await tester.pumpAndSettle();
    await tapIn(tester, const Key('languages-list'), const Key('shown-en-vi'));
    expect(store.saved!.byId('board-2')!.languages.shown, [
      BoardLanguage.english,
      BoardLanguage.vietnamese,
    ]);
    expect(store.saved!.active.languages.shown, [BoardLanguage.english]);
    await goBack(tester);
    await reveal(tester, _board, languages);
    expect(textIn('board-languages', 'English, Tiếng Việt'), findsOneWidget);
  });

  group('using a board', () {
    testWidgets('takes its own button, after which the board shows it', (
      tester,
    ) async {
      await openBoard(tester, 'board-2');
      expect(store.saveCount, 0);
      await reveal(tester, _board, find.byKey(const Key('board-use')));
      final button = tester.getRect(find.byKey(const Key('board-use')));
      final below = tester.getRect(
        find.byKey(const Key('board-back-to-board')),
      );

      await tester.tap(find.byKey(const Key('board-use')));
      await tester.pumpAndSettle();
      expect(store.saved!.activeId, 'board-2');
      expect(
        statusOf(tester, const Key('board-status')),
        '“School” is in use now.',
      );
      // The words take the place of the button, so nothing moves.
      expect(find.byKey(const Key('board-use')).hitTestable(), findsNothing);
      expect(tester.getRect(find.byKey(const Key('board-in-use'))), button);
      expect(
        tester.getRect(find.byKey(const Key('board-back-to-board'))),
        below,
      );

      await tapIn(tester, _board, const Key('board-back-to-board'));
      expect(boardOrder(tester), ['bus']);
    });

    testWidgets('can be undone', (tester) async {
      await openBoard(tester, 'board-2');
      await tapIn(tester, _board, const Key('board-use'));
      await undo(tester);
      expect(store.saved!.activeId, 'board-1');
      expect(find.byKey(const Key('board-use')).hitTestable(), findsOneWidget);
    });

    testWidgets('is off, with the reason, while there is nothing to choose on '
        'its main page', (tester) async {
      await openBoard(tester, 'board-4');
      expect(isEnabled(tester, const Key('board-use')), isFalse);
      expect(find.byKey(const Key('board-not-usable')), findsOneWidget);
    });

    testWidgets('that cannot be saved changes nothing and says so', (
      tester,
    ) async {
      await openBoard(tester, 'board-2');
      store.saveError = StateError('disk full');
      await tapIn(tester, _board, const Key('board-use'));
      expect(
        statusOf(tester, const Key('board-status')),
        contains('could not be saved'),
      );
      await tapIn(tester, _board, const Key('board-back-to-board'));
      expect(boardOrder(tester), ['food', 'drink']);
    });

    testWidgets('works with a keyboard alone', (tester) async {
      await openBoards(tester);
      await tabTo(tester, const Key('boards-row-board-2'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tabTo(tester, const Key('board-use'));
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(store.saved!.activeId, 'board-2');
    });
  });

  testWidgets('a board opens its own choices and layout', (tester) async {
    await openBoard(tester, 'board-2');
    await tapIn(tester, _board, const Key('board-choices'));
    expect(
      tester
          .widget<ChoicesEditorScreen>(find.byType(ChoicesEditorScreen))
          .boardId,
      'board-2',
    );
    await goBack(tester);
    await tapIn(tester, _board, const Key('board-layout'));
    expect(
      tester.widget<BoardLayoutScreen>(find.byType(BoardLayoutScreen)).boardId,
      'board-2',
    );
  });

  group('adding a board', () {
    Future<void> openForm(WidgetTester tester) async {
      await openBoards(tester);
      await tapIn(tester, _boards, const Key('boards-add'));
    }

    Future<String> nameIn(WidgetTester tester) async {
      await reveal(tester, _form, find.byKey(_nameField));
      return tester.widget<TextField>(find.byKey(_nameField)).controller!.text;
    }

    testWidgets('starts from what was picked, with the languages and word for '
        '"I" of the board in use, and leaves that one in use', (tester) async {
      const languages = BoardLanguages(
        shown: [BoardLanguage.vietnamese, BoardLanguage.english],
        spoken: [BoardLanguage.vietnamese],
      );
      final inUse = ReadyMadeBoards.build(
        ReadyMadeBoard.yesAndNo,
        name: 'Home',
        languages: languages,
        self: VietnameseSelf.con,
      );
      store = FakeBoardLibraryStore(_library(inUse: inUse));
      await openForm(tester);
      await tapIn(tester, _form, const Key('board-start-fourChoices'));
      await tapIn(tester, _form, const Key('board-save'));

      expect(
        store.saved!.boards.last,
        ReadyMadeBoards.build(
          ReadyMadeBoard.fourChoices,
          name: 'Four large choices',
          languages: languages,
          self: VietnameseSelf.con,
        ).copyWith(id: 'board-5'),
      );
      expect(store.saved!.activeId, 'board-1');
      expect(
        statusOf(tester, const Key('boards-status')),
        '“Four large choices” was added. It is not in use yet.',
      );
      await tapIn(tester, _boards, const Key('boards-back-to-board'));
      expect(boardOrder(tester), [for (final it in inUse.choices) it.id]);
    });

    testWidgets('can be undone from the list', (tester) async {
      await openForm(tester);
      await tapIn(tester, _form, const Key('board-save'));
      expect(names(), ['Home', 'School', 'Trips', 'Original choices']);
      await undo(tester);
      expect(names(), ['Home', 'School', 'Trips']);
    });

    testWidgets('suggests a name no other board has, until another is typed', (
      tester,
    ) async {
      store = FakeBoardLibraryStore(
        _library(
          inUse: boardOf([englishChoice('food')], name: 'Original choices'),
        ),
      );
      await openForm(tester);
      expect(await nameIn(tester), 'Original choices 2');
      await tapIn(tester, _form, const Key('board-start-everyday'));
      expect(await nameIn(tester), 'Everyday');

      await tester.enterText(find.byKey(_nameField), 'Grandma');
      await tester.pumpAndSettle();
      await tapIn(tester, _form, const Key('board-start-yesAndNo'));
      expect(await nameIn(tester), 'Grandma');
      await tapIn(tester, _form, const Key('board-save'));
      expect(names().last, 'Grandma');
      expect(store.saved!.boards.last.everyChoice, hasLength(2));
    });

    testWidgets('keeps what was typed when it cannot be saved', (tester) async {
      await openForm(tester);
      await reveal(tester, _form, find.byKey(_nameField));
      await tester.enterText(find.byKey(_nameField), 'Grandma');
      store.saveError = StateError('disk full');
      await tapIn(tester, _form, const Key('board-save'));
      expect(
        statusOf(tester, const Key('board-form-status')),
        contains('could not be saved'),
      );
      expect(names(), isNot(contains('Grandma')));

      store.saveError = null;
      await tapIn(tester, _form, const Key('board-save'));
      expect(names().last, 'Grandma');
    });

    testWidgets('is off, with the reason, once there are as many as fit', (
      tester,
    ) async {
      store = FakeBoardLibraryStore(_library(more: BoardLimits.maxBoards - 3));
      await openBoards(tester);
      await reveal(tester, _boards, find.byKey(const Key('boards-limit')));
      expect(isEnabled(tester, const Key('boards-add')), isFalse);
      await scrollBackTo(
        tester,
        _boards,
        find.byKey(const Key('boards-row-board-2')),
      );
      await tapIn(tester, _boards, const Key('boards-row-board-2'));
      await reveal(tester, _board, find.byKey(const Key('board-limit')));
      expect(isEnabled(tester, const Key('board-copy')), isFalse);
    });
  });

  group('renaming a board', () {
    Future<void> openForm(WidgetTester tester) async {
      await openBoard(tester, 'board-2');
      await tapIn(tester, _board, const Key('board-rename'));
    }

    testWidgets('changes its name and nothing else, and can be undone', (
      tester,
    ) async {
      final before = store.saved!;
      await openForm(tester);
      // Extra spaces are not kept.
      await tester.enterText(find.byKey(_nameField), '  Day   center ');
      await tapIn(tester, _form, const Key('board-save'));
      expect(
        store.saved,
        before.withBoard(before.byId('board-2')!.withName('Day center')),
      );
      expect(
        statusOf(tester, const Key('board-status')),
        'This board is now called “Day center”.',
      );
      await undo(tester);
      expect(store.saved, before);
    });

    testWidgets('refuses a blank name and says why until another is typed, '
        'while the buttons stay in place', (tester) async {
      final reason = find.text('Enter a name for the board.');
      final status = find.byKey(const Key('board-form-status'));
      final save = find.byKey(const Key('board-save'));
      await openForm(tester);
      await tester.enterText(find.byKey(_nameField), '   ');
      await tapIn(tester, _form, const Key('board-save'));
      expect(reason, findsOneWidget);
      expect(status, findsOneWidget);
      expect(store.saveCount, 0);

      final place = tester.getRect(save);
      await tester.enterText(find.byKey(_nameField), 'Day center');
      await tester.pumpAndSettle();
      expect(reason, findsNothing);
      expect(status, findsNothing);
      expect(tester.getRect(save), place);
    });

    testWidgets('takes no more letters than a name can have', (tester) async {
      await openForm(tester);
      await tester.enterText(find.byKey(_nameField), 'a' * 60);
      await tapIn(tester, _form, const Key('board-save'));
      expect(names()[1], 'a' * BoardLimits.maxBoardNameLength);
    });

    testWidgets('asks before a typed name is lost, but not when nothing was '
        'typed', (tester) async {
      await openForm(tester);
      await tapIn(tester, _form, const Key('board-cancel'));
      expect(find.byKey(_board), findsOneWidget);

      await tapIn(tester, _board, const Key('board-rename'));
      await tester.enterText(find.byKey(_nameField), 'Day center');
      await tapIn(tester, _form, const Key('board-cancel'));
      expect(find.byKey(const Key('discard-confirmation')), findsOneWidget);
      await answer(tester, const Key('discard-cancel'));
      expect(find.text('Day center'), findsOneWidget);

      await goBack(tester);
      await answer(tester, const Key('discard-confirm'));
      expect(find.byKey(_board), findsOneWidget);
      expect(store.saveCount, 0);
    });
  });

  testWidgets('the board CareBridge starts with is called something in the '
      'language of settings until it gets a name', (tester) async {
    const name = 'Bảng đầu tiên';
    final first = ReadyMadeBoards.originalLibrary();
    store = FakeBoardLibraryStore(first);
    await pumpCareBridge(
      tester,
      boardStore: store,
      store: FakePreferencesStore(
        const Preferences(menuLanguage: MenuLanguage.vietnamese),
      ),
    );
    await holdSettingsButton(tester);
    expect(
      textIn('settings-boards', 'Đang dùng: $name. Có 1 bảng.'),
      findsOneWidget,
    );
    await tapIn(tester, settingsList, const Key('settings-boards'));
    expect(textIn('boards-row-board-1', name), findsOneWidget);
    await tapIn(tester, _boards, const Key('boards-row-board-1'));
    expect(textIn('board-list', name), findsOneWidget);

    // Saving it as it is does not make that its name.
    await tapIn(tester, _board, const Key('board-rename'));
    expect(textIn('board-name-field', name), findsOneWidget);
    await tapIn(tester, _form, const Key('board-save'));
    expect(store.saved, first);

    await tapIn(tester, _board, const Key('board-copy'));
    expect(names(), [first.active.name, '$name (bản sao)']);
  });

  testWidgets('another board that is given the same name in English keeps '
      'it', (tester) async {
    const typed = ReadyMadeBoards.firstName;
    final boards = ReadyMadeBoards.originalLibrary();
    store = FakeBoardLibraryStore(
      boards.withAdded(boardOf([englishChoice('bus')], name: typed)),
    );
    await pumpCareBridge(
      tester,
      boardStore: store,
      store: FakePreferencesStore(
        const Preferences(menuLanguage: MenuLanguage.vietnamese),
      ),
    );
    await openFromSettings(tester, const Key('settings-boards'));
    expect(textIn('boards-row-board-1', 'Bảng đầu tiên'), findsOneWidget);
    expect(textIn('boards-row-board-2', typed), findsOneWidget);
  });

  testWidgets('a copy goes next to its board under a name of its own, and is '
      'not in use', (tester) async {
    final before = store.saved!;
    await openBoard(tester, 'board-1');
    await tapIn(tester, _board, const Key('board-copy'));
    expect(names(), ['Home', 'Home (copy)', 'School', 'Trips']);
    expect(store.saved!.boards[1].choices, before.active.choices);
    expect(store.saved!.activeId, 'board-1');
    expect(
      statusOf(tester, const Key('boards-status')),
      '“Home (copy)” was added. It is not in use yet.',
    );
  });

  testWidgets('the copy of a board with a long name can be told apart from '
      'it', (tester) async {
    expect(BoardText.length(_longName), BoardLimits.maxBoardNameLength);
    store = FakeBoardLibraryStore(
      _library(inUse: boardOf([englishChoice('food')], name: _longName)),
    );
    await openBoard(tester, 'board-1');
    await tapIn(tester, _board, const Key('board-copy'));
    expect(names()[1], endsWith(' (copy)'));
  });

  group('deleting a board', () {
    testWidgets('asks first, naming the board and what goes with it, and can '
        'be undone from the list', (tester) async {
      final before = store.saved!;
      await openBoard(tester, 'board-2');
      await tapIn(tester, _board, const Key('board-delete'));
      expect(
        find.textContaining('“School” is deleted with its 1 choice.'),
        findsOneWidget,
      );
      // The safe answer comes first.
      expect(
        tester.getCenter(find.byKey(const Key('board-delete-cancel'))).dy,
        lessThan(
          tester.getCenter(find.byKey(const Key('board-delete-confirm'))).dy,
        ),
      );
      await answer(tester, const Key('board-delete-cancel'));
      expect(store.saveCount, 0);

      await tapIn(tester, _board, const Key('board-delete'));
      await answer(tester, const Key('board-delete-confirm'));
      expect(names(), ['Home', 'Trips']);
      expect(
        statusOf(tester, const Key('boards-status')),
        '“School” was deleted.',
      );
      await undo(tester);
      expect(store.saved, before);
      expect(find.byKey(const Key('boards-row-board-2')), findsOneWidget);
    });

    testWidgets('is off, with the reason, for the one in use', (tester) async {
      await openBoard(tester, 'board-1');
      await reveal(
        tester,
        _board,
        find.byKey(const Key('board-delete-in-use')),
      );
      expect(isEnabled(tester, const Key('board-delete')), isFalse);
    });
  });

  testWidgets('a page says so when undoing takes its board away', (
    tester,
  ) async {
    await openBoards(tester);
    await tapIn(tester, _boards, const Key('boards-add'));
    await tapIn(tester, _form, const Key('board-save'));
    await tapIn(tester, _boards, const Key('boards-row-board-5'));
    await tapIn(tester, _board, const Key('board-rename'));
    await tester.enterText(find.byKey(_nameField), 'Day center');
    await tapIn(tester, _form, const Key('board-save'));
    for (var step = 0; step < 2; step++) {
      await undo(tester);
    }
    // It is seen although the page was scrolled down before.
    expect(
      find.byKey(const Key('board-missing')).hitTestable(),
      findsOneWidget,
    );
    expect(find.byKey(const Key('board-use')), findsNothing);
    await redo(tester);
    expect(find.byKey(const Key('board-missing')), findsNothing);
  });

  for (final (name, size, textScale, preferences) in settingsPageSizes) {
    testWidgets('every page fits $name', (tester) async {
      store = FakeBoardLibraryStore(
        _library(
          inUse: boardOf([
            englishChoice('food'),
            englishChoice('drink'),
          ], name: _longName),
        ),
      );
      await pumpCareBridge(
        tester,
        size: size,
        textScale: textScale,
        boardStore: store,
        store: FakePreferencesStore(preferences),
      );
      await openFromSettings(tester, const Key('settings-boards'));
      await expectPageFits(tester, _boards);
      await tapIn(tester, _boards, const Key('boards-add'));
      await expectPageFits(tester, _form);
      await tapIn(tester, _form, const Key('board-save'));
      await expectPageFits(tester, _boards);

      await scrollBackTo(
        tester,
        _boards,
        find.byKey(const Key('boards-row-board-1')),
      );
      await tapIn(tester, _boards, const Key('boards-row-board-1'));
      await expectPageFits(tester, _board);
      await goBack(tester);
      await tapIn(tester, _boards, const Key('boards-row-board-4'));
      await expectPageFits(tester, _board);
      await tapIn(tester, _board, const Key('board-delete'));
      expectWholeWords(tester);
      await answer(tester, const Key('board-delete-confirm'));
      expect(store.saved!.byId('board-4'), isNull);
    });
  }
}
