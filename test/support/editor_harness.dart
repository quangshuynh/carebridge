import 'package:carebridge/presentation/choices/choice_detail_screen.dart';
import 'package:carebridge/presentation/choices/choices_editor_screen.dart';
import 'package:carebridge/presentation/widgets/communication_choice_card.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'board_harness.dart';

const editorList = Key('choices-editor-list');
const detailList = Key('choice-detail-list');
const formList = Key('choice-form-list');

Finder inList(Key list, Finder finder) =>
    find.descendant(of: find.byKey(list), matching: finder);

/// Scrolls [list], down and then up, until [finder] is built and fully
/// visible.
Future<void> reveal(WidgetTester tester, Key list, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    final scrollable = inList(list, find.byType(Scrollable)).first;
    try {
      await tester.scrollUntilVisible(finder, 120, scrollable: scrollable);
    } on StateError {
      await tester.scrollUntilVisible(finder, -120, scrollable: scrollable);
    }
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

/// Scrolls [list] until [key] is fully visible, then taps it.
Future<void> tapIn(WidgetTester tester, Key list, Key key) async {
  await reveal(tester, list, find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Scrolls [list] back up until [finder] is built.
Future<void> scrollBackTo(WidgetTester tester, Key list, Finder finder) =>
    tester.scrollUntilVisible(
      finder,
      -120,
      scrollable: inList(list, find.byType(Scrollable)).first,
    );

Future<void> openEditor(WidgetTester tester) async {
  await holdSettingsButton(tester);
  await tester.scrollUntilVisible(
    find.byKey(const Key('settings-edit-choices')),
    120,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.ensureVisible(find.byKey(const Key('settings-edit-choices')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings-edit-choices')));
  await tester.pumpAndSettle();
  expect(find.byType(ChoicesEditorScreen), findsOneWidget);
}

Future<void> openChoice(WidgetTester tester, String id) async {
  await tapIn(tester, editorList, Key('choices-row-$id'));
  expect(find.byType(ChoiceDetailScreen), findsOneWidget);
}

Future<void> backToBoard(WidgetTester tester, Key list, Key button) async {
  await tapIn(tester, list, button);
  expect(find.byKey(const Key('communication-grid')), findsOneWidget);
}

/// Fills in the words of one language, and the picture and color. Every
/// language but English has its code at the end of its fields' names.
Future<void> fillForm(
  WidgetTester tester, {
  String? label,
  String? phrase,
  String? icon,
  String? color,
  String language = '',
}) async {
  for (final (field, text) in [('label', label), ('phrase', phrase)]) {
    if (text == null) continue;
    final finder = find.byKey(Key('choice-$field-field$language'));
    await reveal(tester, formList, finder);
    await tester.enterText(finder, text);
  }
  // The field being typed in scrolls itself into view first.
  await tester.pumpAndSettle();
  if (icon != null) await tapIn(tester, formList, Key('choice-icon-$icon'));
  if (color != null) {
    await tapIn(tester, formList, Key('choice-color-$color'));
  }
  await tester.pump();
}

/// Whether a keyboard is on the control with [key].
bool hasFocus(WidgetTester tester, Key key) {
  var isInside = false;
  FocusManager.instance.primaryFocus?.context?.visitAncestorElements((element) {
    isInside = element.widget.key == key;
    return !isInside;
  });
  return isInside;
}

/// Presses Tab until the keyboard is on the control with [key].
Future<void> tabTo(WidgetTester tester, Key key) async {
  for (var presses = 0; presses < 40; presses++) {
    if (hasFocus(tester, key)) return;
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
  }
  fail('Tab never reaches $key');
}

/// Goes back one page with the arrow in the title bar.
Future<void> goBack(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

/// Choice ids on the board, in reading order.
List<String> boardOrder(WidgetTester tester) {
  final cards = find.byType(CommunicationChoiceCard).evaluate().toList()
    ..sort((a, b) {
      final pa = (a.renderObject! as RenderBox).localToGlobal(Offset.zero);
      final pb = (b.renderObject! as RenderBox).localToGlobal(Offset.zero);
      final byRow = pa.dy.compareTo(pb.dy);
      return byRow != 0 ? byRow : pa.dx.compareTo(pb.dx);
    });
  return [
    for (final card in cards)
      (card.widget as CommunicationChoiceCard).choice.id,
  ];
}
