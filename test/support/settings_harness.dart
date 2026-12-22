import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle, Tristate;

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'board_harness.dart';
import 'editor_harness.dart';

const settingsList = Key('settings-list');

const both = BoardLanguages(
  shown: [BoardLanguage.english, BoardLanguage.vietnamese],
  spoken: [BoardLanguage.english, BoardLanguage.vietnamese],
);

const vietnameseFirst = BoardLanguages(
  shown: [BoardLanguage.vietnamese, BoardLanguage.english],
  spoken: [BoardLanguage.vietnamese, BoardLanguage.english],
);

/// The original board in [languages], changed by [edit].
BoardLibrary originalIn(
  BoardLanguages languages, [
  Board Function(Board board)? edit,
]) {
  final library = ReadyMadeBoards.originalLibrary();
  final board = library.active.withLanguages(languages);
  return library.withBoard(edit == null ? board : edit(board));
}

/// Opens settings and then the page behind [link].
Future<void> openFromSettings(WidgetTester tester, Key link) async {
  await holdSettingsButton(tester);
  await tapIn(tester, settingsList, link);
}

/// Goes from a page of settings to the board.
Future<void> leaveSettings(WidgetTester tester) async {
  await goBack(tester);
  await reveal(tester, settingsList, find.byKey(const Key('settings-done')));
  await returnToBoard(tester);
}

/// Taps an answer of the question on screen.
Future<void> answer(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Where the page of [list] is scrolled to.
ScrollPosition positionOf(WidgetTester tester, Key list) => tester
    .state<ScrollableState>(inList(list, find.byType(Scrollable)).first)
    .position;

String statusOf(WidgetTester tester, Key key) =>
    tester.widget<CaregiverStatus>(find.byKey(key)).message;

/// The state in words of the switch called [name].
String? stateOf(WidgetTester tester, String name) =>
    tester.widget<Text>(find.byKey(Key('$name-state'))).data;

/// What the control called [key] says, word for word.
Finder textIn(String key, String text) =>
    find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

/// Whether the option called [key] is marked as the chosen one.
bool isChosen(WidgetTester tester, String key) =>
    tester.getSemantics(find.byKey(Key(key))).flagsCollection.isSelected ==
    Tristate.isTrue;

/// Whether the button at [key] can be pressed.
bool isEnabled(WidgetTester tester, Key key) => tester
    .widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(key),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

/// What every settings page has to fit, in each language settings come in.
final settingsPageSizes = [
  for (final language in [MenuLanguage.english, MenuLanguage.vietnamese])
    for (final (name, size, textScale) in [
      ('a small phone with doubled text', const Size(320, 568), 2.0),
      ('a phone held sideways', const Size(844, 390), 1.0),
      ('a tablet', const Size(1024, 1366), 1.0),
    ])
      (
        '$name in ${language.name}',
        size,
        textScale,
        Preferences(menuLanguage: language),
      ),
];

/// Tests that the page [open] goes to from the board fits, whole, at every
/// one of the [settingsPageSizes].
void testEveryLayout(
  Key list, {
  required Future<void> Function(
    WidgetTester tester, {
    required MenuLanguage menuLanguage,
    required Size size,
    required double textScale,
  })
  open,
}) {
  for (final (name, size, textScale, preferences) in settingsPageSizes) {
    testWidgets('nothing on the page is cut off on $name', (tester) async {
      await open(
        tester,
        menuLanguage: preferences.menuLanguage,
        size: size,
        textScale: textScale,
      );
      await expectPageFits(tester, list);
    });
  }
}

/// Goes down all of [list]: every word is whole, and everything that can be
/// pressed is at least 56 points high. An overflow fails the test itself.
Future<void> expectPageFits(WidgetTester tester, Key list) async {
  final position = positionOf(tester, list)..jumpTo(0);
  while (true) {
    await tester.pumpAndSettle();
    expectWholeWords(tester);
    for (final control in tester.renderObjectList<RenderBox>(
      inList(list, find.byType(InkWell)),
    )) {
      expect(control.size.height, greaterThanOrEqualTo(56));
    }
    if (position.extentAfter == 0) return;
    position.jumpTo(
      math.min(
        position.pixels + position.viewportDimension * 0.8,
        position.maxScrollExtent,
      ),
    );
  }
}

/// Fails when a word on screen is split over two lines, or when text is cut
/// off or runs off the screen.
void expectWholeWords(WidgetTester tester) {
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  for (final paragraph in tester.renderObjectList<RenderParagraph>(
    // Not icons, which are drawn as text too.
    find.descendant(of: find.byType(Text), matching: find.byType(RichText)),
  )) {
    final painter = TextPainter(
      // Buttons name no font, which gives them one with very wide letters in
      // tests, unlike on a device.
      text: TextSpan(
        style: const TextStyle(fontFamily: 'Roboto'),
        children: [paragraph.text],
      ),
      textAlign: paragraph.textAlign,
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
      maxLines: paragraph.softWrap ? paragraph.maxLines : 1,
    )..layout(maxWidth: paragraph.constraints.maxWidth);
    final text = painter.plainText;
    expect(
      painter.didExceedMaxLines ||
          painter.height > paragraph.constraints.maxHeight,
      isFalse,
      reason: '"$text" is cut off',
    );
    final left = paragraph.localToGlobal(Offset.zero).dx;
    final right = paragraph.localToGlobal(Offset(paragraph.size.width, 0)).dx;
    expect(
      left >= 0 && right <= screen.width,
      isTrue,
      reason: '"$text" runs off the screen',
    );
    // A hyphen is a good place to start a new line.
    for (final word in RegExp(r'[^\s-]+').allMatches(text)) {
      final lines = {
        for (final box in painter.getBoxesForSelection(
          TextSelection(baseOffset: word.start, extentOffset: word.end),
          boxHeightStyle: BoxHeightStyle.max,
        ))
          box.top,
      };
      expect(lines, hasLength(1), reason: '"${word[0]}" is split in "$text"');
    }
    painter.dispose();
  }
}
