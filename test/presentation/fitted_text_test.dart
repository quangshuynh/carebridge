// Words stay whole: they get smaller together until they fit, and only the
// first language is shown where two would be too small to read.
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/presentation/widgets/choice_words.dart';
import 'package:carebridge/presentation/widgets/fitted_text.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/sdk_fonts.dart';

const _style = TextStyle(
  fontFamily: 'Roboto',
  fontWeight: FontWeight.w800,
  height: 1.1,
);

const _words = [
  'Yes',
  'Something else',
  'I would like something to eat.',
  'Không có ở đây',
  'Con muốn nghỉ một chút xíu ở chỗ yên tĩnh.',
  'Strengthening',
  'Nghiêng nghiêng',
];

/// The way it would be found by trying one size after another.
double _tryEachSize(
  FittedLine line, {
  required double from,
  required double to,
  required Size area,
}) {
  for (var size = from; size > to; size -= 1) {
    final fit = TextFit.of(
      [line],
      preferredSize: size,
      minFontSize: size,
      maxLines: 2,
      area: area,
    );
    if (fit.isWhole) return size;
  }
  return to;
}

Future<List<RenderParagraph>> _pump(
  WidgetTester tester,
  Widget child, {
  required Size size,
  double textScale = 1,
  bool isBold = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          textScaler: TextScaler.linear(textScale),
          boldText: isBold,
        ),
        child: Center(
          child: SizedBox.fromSize(
            size: size,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  );
  expect(tester.takeException(), isNull);
  return tester
      .renderObjectList<RenderParagraph>(find.byType(RichText))
      .toList();
}

BilingualText _bilingual(String first, String second, {double min = 14}) =>
    BilingualText(
      [(BoardLanguage.vietnamese, first), (BoardLanguage.english, second)],
      style: _style.copyWith(fontSize: 22),
      minFontSize: min,
    );

void main() {
  setUpAll(loadSdkFonts);

  test('finds the largest size that fits, for any words and any space', () {
    for (final words in _words) {
      for (var width = 40.0; width <= 320; width += 23) {
        for (var height = 16.0; height <= 120; height += 13) {
          final area = Size(width, height);
          final line = FittedLine(words, _style);
          final fit = TextFit.of(
            [line],
            preferredSize: 44,
            minFontSize: 14,
            maxLines: 2,
            area: area,
          );
          expect(
            fit.fontSize,
            _tryEachSize(line, from: 44, to: 14, area: area),
            reason: '"$words" in $area',
          );
        }
      }
    }
  });

  test('grows with the size the person set on the device, never past what '
      'fits', () {
    TextFit fit(double size) => TextFit.of(
      const [FittedLine('Drink', _style)],
      preferredSize: size,
      minFontSize: 14,
      maxLines: 2,
      area: const Size(120, 60),
    );
    expect(fit(20).fontSize, 20);
    expect(fit(30).fontSize, 30);
    expect(fit(90).fontSize, lessThan(60));
    expect(fit(90).isWhole, isTrue);
  });

  testWidgets('shows both languages whole, the first one larger', (
    tester,
  ) async {
    for (final size in const [
      Size(94, 45),
      Size(66, 38),
      Size(150, 60),
      Size(180, 78),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        final [first, second] = await _pump(
          tester,
          _bilingual('Ngưng lại', 'Stop', min: 11),
          size: size,
          textScale: textScale,
        );
        expect(
          first.size.height + second.size.height,
          lessThanOrEqualTo(size.height),
          reason: '$size at $textScale',
        );
        for (final text in [first, second]) {
          expect(text.didExceedMaxLines, isFalse);
          expect(
            text.getMaxIntrinsicHeight(size.width),
            lessThanOrEqualTo(text.size.height + 0.01),
            reason: '$size at $textScale: ${text.text.toPlainText()}',
          );
        }
        expect(
          first.text.style!.fontSize,
          greaterThanOrEqualTo(second.text.style!.fontSize!),
        );
      }
    }
  });

  testWidgets('keeps the first language readable where there is no space for '
      'two', (tester) async {
    final texts = await _pump(
      tester,
      _bilingual('Không có ở đây', 'It’s not here'),
      size: const Size(80, 34),
    );
    expect(texts.single.text.toPlainText(), 'Không có ở đây');
    expect(texts.single.didExceedMaxLines, isFalse);
  });

  testWidgets('allows for the bold text a person turned on on the device', (
    tester,
  ) async {
    for (var width = 90.0; width <= 240; width += 4) {
      final [text] = await _pump(
        tester,
        FittedText(
          'Headphones with my music',
          maxLines: 1,
          style: _style.copyWith(fontSize: 22, fontWeight: FontWeight.w500),
          minFontSize: 5,
        ),
        size: Size(width, 40),
        isBold: true,
      );
      expect(text.text.style!.fontWeight, FontWeight.bold);
      expect(text.didExceedMaxLines, isFalse, reason: '$width');
    }
  });

  testWidgets('ends with a whole line when even one text is too long', (
    tester,
  ) async {
    final [text] = await _pump(
      tester,
      FittedText(_words[4], maxLines: 5, style: _style.copyWith(fontSize: 30)),
      size: const Size(80, 40),
    );
    expect(text.didExceedMaxLines, isTrue);
    expect(text.text.style!.fontSize, 14);
    expect(text.maxLines, 2);
    expect(text.size.height, lessThanOrEqualTo(40));
  });
}
