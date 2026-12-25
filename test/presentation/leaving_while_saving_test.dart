// Pages that close by themselves once something is saved, when saving takes
// a while and the caregiver has already pressed back.
import 'dart:async';

import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:carebridge/presentation/settings/board_form_screen.dart';
import 'package:carebridge/presentation/settings/board_screen.dart';
import 'package:carebridge/presentation/settings/boards_screen.dart';
import 'package:carebridge/presentation/settings/earlier_versions_screen.dart';
import 'package:carebridge/presentation/settings/settings_code_screen.dart';
import 'package:carebridge/services/board_library_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/fake_settings_code_store.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

const _boardsList = Key('boards-list');
const _boardList = Key('board-list');
const _boardForm = Key('board-form-list');
const _question = Key('discard-confirmation');

final _now = BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([englishChoice('swing'), englishChoice('bus')], name: 'Home'),
    boardOf([englishChoice('rest')], id: 'board-2', name: 'School'),
  ],
);

final _earlier = BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([englishChoice('swing')], name: 'Home'),
  ],
);

void main() {
  setUpAll(loadSdkFonts);

  late FakeBoardLibraryStore store;

  setUp(() => store = FakeBoardLibraryStore(_now));

  Future<void> start(WidgetTester tester, Key page) async {
    await pumpCareBridge(tester, boardStore: store);
    await openFromSettings(tester, page);
  }

  /// The page of the School board, and the one to change its name.
  Future<void> openSchool(WidgetTester tester) async {
    await start(tester, const Key('settings-boards'));
    await tapIn(tester, _boardsList, const Key('boards-row-board-2'));
  }

  Future<void> typeName(WidgetTester tester, String name) async {
    await reveal(tester, _boardForm, find.byKey(const Key('board-name-field')));
    await tester.enterText(find.byKey(const Key('board-name-field')), name);
    await tester.pumpAndSettle();
  }

  /// Presses back and lets saving end at every moment from then until the
  /// page is gone.
  Future<void> leaveWhileSaving(
    WidgetTester tester,
    Completer<void> saving, {
    required int frames,
  }) async {
    await tester.tap(find.byType(BackButton));
    for (var frame = 0; frame < frames; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    saving.complete();
    await tester.pumpAndSettle();
  }

  for (final (moment, frames) in const [
    ('at once', 0),
    ('while the page is going away', 6),
    ('after it is gone', 60),
  ]) {
    group('saved $moment, going back leads only to the page before', () {
      testWidgets('after bringing back an earlier version', (tester) async {
        store.kept.add(
          LibraryVersion(
            id: 'version-1',
            savedAt: DateTime(2026, 1, 2, 9),
            reason: VersionReason.changes,
            library: _earlier,
          ),
        );
        await start(tester, const Key('settings-versions'));
        await tapIn(
          tester,
          const Key('versions-list'),
          const Key('versions-row-version-1'),
        );
        await tapIn(
          tester,
          const Key('version-list'),
          const Key('version-bring-back'),
        );
        final saving = store.pendingSave = Completer();
        await answer(tester, const Key('version-confirm'));
        await leaveWhileSaving(tester, saving, frames: frames);
        expect(find.byType(EarlierVersionScreen), findsNothing);
        expect(find.byType(EarlierVersionsScreen), findsOneWidget);
        expect(store.saved, _earlier);
      });

      testWidgets('after deleting a board', (tester) async {
        await openSchool(tester);
        await tapIn(tester, _boardList, const Key('board-delete'));
        final saving = store.pendingSave = Completer();
        await answer(tester, const Key('board-delete-confirm'));
        await leaveWhileSaving(tester, saving, frames: frames);
        expect(find.byType(BoardScreen), findsNothing);
        expect(find.byType(BoardsScreen), findsOneWidget);
        expect(store.saved!.boards, hasLength(1));
      });

      testWidgets('after copying a board', (tester) async {
        await openSchool(tester);
        final saving = store.pendingSave = Completer();
        await tapIn(tester, _boardList, const Key('board-copy'));
        await reveal(tester, _boardList, find.byKey(const Key('board-copy')));
        await leaveWhileSaving(tester, saving, frames: frames);
        expect(find.byType(BoardScreen), findsNothing);
        expect(find.byType(BoardsScreen), findsOneWidget);
        expect(store.saved!.boards, hasLength(3));
      });

      testWidgets('after deleting a choice', (tester) async {
        await start(tester, const Key('settings-edit-choices'));
        await openChoice(tester, 'bus');
        await tapIn(tester, detailList, const Key('choice-delete'));
        final saving = store.pendingSave = Completer();
        await answer(tester, const Key('choice-delete-confirm'));
        await leaveWhileSaving(tester, saving, frames: frames);
        expect(find.byType(ChoicesEditorScreen), findsOneWidget);
        expect(outline(store.saved!.active.choices), 'swing');
      });

      testWidgets('after entering a new code, which then says it is on', (
        tester,
      ) async {
        final codes = FakeSettingsCodeStore();
        await pumpCareBridge(tester, codeStore: codes);
        await openFromSettings(tester, const Key('settings-code'));
        await tapIn(
          tester,
          const Key('settings-code-list'),
          const Key('settings-code-enter'),
        );
        final saving = codes.pendingSave = Completer();
        for (var digit = 0; digit < 8; digit++) {
          await tester.tap(find.byKey(const Key('code-key-5')));
          await tester.pump(RepeatPause.standard.duration);
        }
        await tester.tap(find.byKey(const Key('code-leave')));
        for (var frame = 0; frame < frames; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        saving.complete();
        await tester.pumpAndSettle();
        expect(find.byType(NewSettingsCodeScreen), findsNothing);
        expect(find.byType(SettingsCodeScreen), findsOneWidget);
        expect(codes.saved, isNotNull);
        expect(
          statusOf(tester, const Key('settings-code-status')),
          startsWith('The code is on.'),
        );
      });
    });
  }

  group('a question about leaving that comes up while saving', () {
    testWidgets('closes with the form of a new board', (tester) async {
      await start(tester, const Key('settings-boards'));
      await tapIn(tester, _boardsList, const Key('boards-add'));
      await typeName(tester, 'Park');
      final saving = store.pendingSave = Completer();
      await tapIn(tester, _boardForm, const Key('board-save'));
      await goBack(tester);
      expect(find.byKey(_question), findsOneWidget);
      saving.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(_question), findsNothing);
      expect(find.byType(BoardFormScreen), findsNothing);
      expect(find.byType(BoardsScreen), findsOneWidget);
      expect(
        [for (final board in store.saved!.boards) board.name],
        ['Home', 'School', 'Park'],
      );
      expect(
        statusOf(tester, const Key('boards-status')),
        startsWith('“Park” was added.'),
      );
    });

    testWidgets('closes with the form of a new name', (tester) async {
      await openSchool(tester);
      await tapIn(tester, _boardList, const Key('board-rename'));
      await typeName(tester, 'Park');
      final saving = store.pendingSave = Completer();
      await tapIn(tester, _boardForm, const Key('board-save'));
      await goBack(tester);
      expect(find.byKey(_question), findsOneWidget);
      saving.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(_question), findsNothing);
      expect(find.byType(BoardFormScreen), findsNothing);
      expect(find.byType(BoardScreen), findsOneWidget);
      expect(store.saved!.byId('board-2')!.name, 'Park');
    });

    testWidgets('stays when the board could not be saved, and the form with '
        'what was typed', (tester) async {
      await start(tester, const Key('settings-boards'));
      await tapIn(tester, _boardsList, const Key('boards-add'));
      await typeName(tester, 'Park');
      final saving = store.pendingSave = Completer();
      store.saveError = StateError('disk full');
      await tapIn(tester, _boardForm, const Key('board-save'));
      await goBack(tester);
      saving.complete();
      await tester.pumpAndSettle();
      await answer(tester, const Key('discard-cancel'));
      expect(find.byType(BoardFormScreen), findsOneWidget);
      expect(find.text('Park'), findsOneWidget);
      expect(find.byKey(const Key('board-form-status')), findsOneWidget);

      store.saveError = null;
      await tapIn(tester, _boardForm, const Key('board-save'));
      expect(store.saved!.boards.last.name, 'Park');
      expect(find.byType(BoardsScreen), findsOneWidget);
    });
  });
}
