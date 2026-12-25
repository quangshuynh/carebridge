import 'dart:math' as math;

import 'package:carebridge/presentation/widgets/choice_picture.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG contrast ratio between two opaque colors.
double contrastBetween(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final light = la > lb ? la : lb;
  final dark = la > lb ? lb : la;
  return (light + 0.05) / (dark + 0.05);
}

/// Everything on screen, row by row, and how many pixels are in a row.
Future<(List<int>, int)> pixelsOnScreen(WidgetTester tester) async {
  final view = tester.binding.renderViews.single;
  final pixels = await tester.runAsync(() async {
    final image = await (view.debugLayer! as OffsetLayer).toImage(
      view.paintBounds,
    );
    final bytes = await image.toByteData();
    image.dispose();
    return bytes!.buffer.asUint32List();
  });
  return (pixels!, view.paintBounds.width.ceil());
}

/// The color of a [pixel] on screen, which has red in its lowest bits.
Color colorOfPixel(int pixel) => Color.fromARGB(
  pixel >> 24 & 0xFF,
  pixel & 0xFF,
  pixel >> 8 & 0xFF,
  pixel >> 16 & 0xFF,
);

/// Checks that every text and icon on screen has at least the contrast [text]
/// or [icon] with what it is on, whether or not a screen reader says it.
///
/// Left out are symbols, which bring colors of their own, what is on a button
/// that cannot be pressed now, which may be faint, and what is in a small
/// picture of a board.
Future<void> expectContrast(
  WidgetTester tester, {
  required double text,
  required double icon,
  required String where,
}) async {
  final view = tester.binding.renderViews.single;
  final (pixels, width) = await pixelsOnScreen(tester);
  final drawn = find.byElementPredicate((element) {
    final widget = element.widget;
    if (widget is! RichText || widget.text.toPlainText().isEmpty) return false;
    final button = element.findAncestorWidgetOfExactType<InkWell>();
    return button == null || button.onTap != null;
  });
  for (final element in drawn.evaluate()) {
    final (ink, words) = switch ((element.widget as RichText).text) {
      TextSpan(:final style, :final toPlainText) => (
        style!.color!,
        toPlainText(),
      ),
      _ => throw StateError('Text without a color'),
    };
    final isIcon = element.findAncestorWidgetOfExactType<Icon>() != null;
    final isSymbol =
        !isIcon &&
        element.findAncestorWidgetOfExactType<ChoicePictureView>() != null;
    final box = element.renderObject! as RenderBox;
    final place = box.getTransformTo(null);
    final isInMiniature = place.entry(0, 0) < 0.99;
    if (isSymbol || isInMiniature) continue;
    final area = MatrixUtils.transformRect(
      place,
      box.paintBounds.inflate(2),
    ).intersect(view.paintBounds);
    final background = _behind(ink, pixels, width, area);
    expect(
      background == null ? 1 : contrastBetween(ink, background),
      greaterThanOrEqualTo(isIcon ? icon : text),
      reason: '$where: "$words" in $ink on $background at $area',
    );
  }
}

/// What [ink] is drawn on in [area]: the color there is most of. Null when
/// that is the ink itself, which then cannot be made out.
Color? _behind(Color ink, List<int> pixels, int width, Rect area) {
  final counts = <int, int>{};
  for (var y = area.top.floor(); y < area.bottom.ceil(); y++) {
    for (var x = area.left.floor(); x < area.right.ceil(); x++) {
      final place = y * width + x;
      if (x < 0 || x >= width || place < 0 || place >= pixels.length) continue;
      counts.update(pixels[place], (count) => count + 1, ifAbsent: () => 1);
    }
  }
  final total = counts.values.fold(0, (sum, count) => sum + count);
  if (total == 0) return null;
  final inkCount = counts.remove(_pixel(ink)) ?? 0;
  if (counts.isEmpty || inkCount > total * 0.8) return null;
  final most = counts.values.reduce(math.max);
  return colorOfPixel(counts.keys.firstWhere((it) => counts[it] == most));
}

/// [color] the way it is in a picture: red in the lowest bits.
int _pixel(Color color) {
  final argb = color.toARGB32();
  return argb & 0xFF00FF00 | argb >> 16 & 0xFF | (argb & 0xFF) << 16;
}
