import 'dart:math' as math;
import 'dart:ui' show BoxHeightStyle;

import 'package:carebridge/domain/preferences/preferences.dart';
import 'package:carebridge/presentation/widgets/caregiver_widgets.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'board_harness.dart';
import 'editor_harness.dart';

const settingsList = Key('settings-list');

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

/// Opens settings and then the page behind [link].
Future<void> openFromSettings(WidgetTester tester, Key link) async {
  await holdSettingsButton(tester);
  await tapIn(tester, settingsList, link);
}

/// Taps an answer of the question on screen.
Future<void> answer(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

String statusOf(WidgetTester tester, Key key) =>
    tester.widget<CaregiverStatus>(find.byKey(key)).message;

/// Whether the button at [key] can be pressed.
bool isEnabled(WidgetTester tester, Key key) => tester
    .widget<ButtonStyleButton>(
      find.descendant(
        of: find.byKey(key),
        matching: find.bySubtype<ButtonStyleButton>(),
      ),
    )
    .enabled;

/// Presses Tab until [key] has the focus.
Future<void> tabTo(WidgetTester tester, Key key) async {
  for (var presses = 0; presses < 40; presses++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    var isThere = false;
    FocusManager.instance.primaryFocus?.context?.visitAncestorElements((
      element,
    ) {
      isThere = element.widget.key == key;
      return !isThere;
    });
    if (isThere) return;
  }
  fail('Tab never reached $key.');
}

/// Fails when a word on screen is split over two lines or text is cut off.
void expectWholeWords(WidgetTester tester) {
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
      maxLines: paragraph.maxLines,
    )..layout(maxWidth: paragraph.constraints.maxWidth);
    final text = painter.plainText;
    expect(
      painter.didExceedMaxLines ||
          painter.height > paragraph.constraints.maxHeight,
      isFalse,
      reason: '"$text" is cut off',
    );
    for (final word in RegExp(r'\S+').allMatches(text)) {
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

/// Goes down all of [list]: every word is whole, and everything that can be
/// pressed is at least 56 points high.
Future<void> expectPageFits(WidgetTester tester, Key list) async {
  final position = tester
      .state<ScrollableState>(inList(list, find.byType(Scrollable)).first)
      .position;
  position.jumpTo(0);
  while (true) {
    await tester.pumpAndSettle();
    expectWholeWords(tester);
    for (final control in tester.renderObjectList<RenderBox>(
      inList(list, find.byType(InkWell)),
    )) {
      expect(control.size.height, greaterThanOrEqualTo(56));
    }
    if (position.pixels >= position.maxScrollExtent) return;
    position.jumpTo(
      math.min(
        position.pixels + position.viewportDimension,
        position.maxScrollExtent,
      ),
    );
  }
}
