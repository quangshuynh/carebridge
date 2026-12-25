// The on-screen keyboard, which covers the bottom of the page.
import 'package:carebridge/domain/board/board_library.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/board_harness.dart';
import '../support/editor_harness.dart';
import '../support/fake_board_library_store.dart';
import '../support/sample_boards.dart';
import '../support/sdk_fonts.dart';
import '../support/settings_harness.dart';

const _boardForm = Key('board-form-list');

final _library = BoardLibrary(
  activeId: 'board-1',
  boards: [
    boardOf([englishChoice('swing'), englishChoice('bus')], name: 'Home'),
  ],
);

/// Shows the keyboard while a text field wants it, as the system does.
Future<void> _followKeyboard(WidgetTester tester, double height) async {
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpAndSettle();
  final isUp = tester.testTextInput.isVisible;
  tester.view.viewInsets = FakeViewPadding(bottom: isUp ? height : 0);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadSdkFonts);

  for (final (size, keyboard) in const [
    (Size(320, 568), 253.0),
    (Size(360, 800), 300.0),
    (Size(1024, 1366), 420.0),
  ]) {
    group('on ${size.width.round()} x ${size.height.round()}, why nothing '
        'was saved is in sight after pressing Save above the keyboard', () {
      late FakeBoardLibraryStore store;

      Future<void> start(WidgetTester tester, Key page) async {
        store = FakeBoardLibraryStore(_library)
          ..saveError = StateError('disk full');
        await pumpCareBridge(tester, boardStore: store, size: size);
        await openFromSettings(tester, page);
      }

      Future<void> saveAndLook(
        WidgetTester tester, {
        required Key save,
        required Key status,
      }) async {
        // Not by dragging the page, which puts the keyboard away as well.
        await Scrollable.ensureVisible(
          tester.element(find.byKey(save, skipOffstage: false)),
          alignment: 1,
        );
        await tester.pumpAndSettle();
        expect(tester.view.viewInsets.bottom, keyboard);
        expect(
          tester.getCenter(find.byKey(save)).dy,
          lessThan(size.height - keyboard),
        );
        await tester.tap(find.byKey(save));
        await _followKeyboard(tester, keyboard);
        expect(find.byKey(status), findsOneWidget);
        expect(
          tester.getRect(find.byKey(status)).bottom,
          lessThanOrEqualTo(size.height - tester.view.viewInsets.bottom),
        );
      }

      testWidgets('for the name of a board', (tester) async {
        await start(tester, const Key('settings-boards'));
        await tapIn(
          tester,
          const Key('boards-list'),
          const Key('boards-row-board-1'),
        );
        await tapIn(tester, const Key('board-list'), const Key('board-rename'));
        const field = Key('board-name-field');
        await tapIn(tester, _boardForm, field);
        await tester.enterText(find.byKey(field), 'Park');
        await _followKeyboard(tester, keyboard);
        await saveAndLook(
          tester,
          save: const Key('board-save'),
          status: const Key('board-form-status'),
        );
      });

      testWidgets('for a choice', (tester) async {
        await start(tester, const Key('settings-edit-choices'));
        await openChoice(tester, 'bus');
        await tapIn(tester, detailList, const Key('choice-edit'));
        const field = Key('choice-label-field');
        await tapIn(tester, formList, field);
        await tester.enterText(find.byKey(field), 'Train');
        await _followKeyboard(tester, keyboard);
        await saveAndLook(
          tester,
          save: const Key('choice-save'),
          status: const Key('choice-save-error'),
        );
      });
    });
  }

  testWidgets('a keyboard with keys keeps its place on Save', (tester) async {
    final store = FakeBoardLibraryStore(_library)
      ..saveError = StateError('disk full');
    await pumpCareBridge(tester, boardStore: store);
    await openFromSettings(tester, const Key('settings-boards'));
    await tapIn(
      tester,
      const Key('boards-list'),
      const Key('boards-row-board-1'),
    );
    await tapIn(tester, const Key('board-list'), const Key('board-rename'));
    await tester.enterText(find.byKey(const Key('board-name-field')), 'Park');
    await tabTo(tester, const Key('board-save'));
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('board-form-status')), findsOneWidget);
    expect(hasFocus(tester, const Key('board-save')), isTrue);
  });
}
