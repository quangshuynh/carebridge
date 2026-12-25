import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Shows [text] at the user's scaled [style] size when it fits, otherwise at
/// the largest size that fits the available box without splitting a word.
///
/// Board labels and phrases are already large, so keeping them whole matters
/// more than growing them past the space they have. Text is only truncated
/// if it cannot fit even at [minFontSize].
class FittedText extends StatelessWidget {
  const FittedText(
    this.text, {
    required this.style,
    this.maxLines = 2,
    this.minFontSize = 14,
    this.textAlign = TextAlign.center,
    super.key,
  });
  final String text;
  final TextStyle style;
  final int maxLines;
  final double minFontSize;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => FittedLines(
    [FittedLine(text, style)],
    maxLines: maxLines,
    minFontSize: minFontSize,
    textAlign: textAlign,
  );
}

/// One of several texts below each other.
@immutable
class FittedLine {
  const FittedLine(this.text, this.style, {this.share = 1});
  final String text;
  final TextStyle style;

  /// Its size next to the first text's.
  final double share;
}

/// Texts below each other that shrink together until all of them fit, as
/// [FittedText] does with one. Where there is no room for all of them at a
/// readable size, the first is shown alone rather than each in part.
class FittedLines extends StatelessWidget {
  const FittedLines(
    this.lines, {
    required this.maxLines,
    required this.minFontSize,
    required this.textAlign,
    double? minFontSizeAlone,
    super.key,
  }) : minFontSizeAlone = minFontSizeAlone ?? minFontSize;
  final List<FittedLine> lines;

  /// For each text.
  final int maxLines;

  /// Of the first text.
  final double minFontSize;

  /// Of the first text when it is shown alone.
  final double minFontSizeAlone;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final defaultStyle = DefaultTextStyle.of(context).style;
    final lines = [
      for (final line in this.lines)
        FittedLine(
          line.text,
          defaultStyle
              .merge(line.style)
              // Measured the way it will be drawn.
              .copyWith(
                fontWeight: MediaQuery.boldTextOf(context)
                    ? FontWeight.bold
                    : null,
              ),
          share: line.share,
        ),
    ];
    final preferredSize = MediaQuery.textScalerOf(context)
        .scale(lines.first.style.fontSize ?? 14);
    final textDirection = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        TextFit fit(List<FittedLine> lines, double minFontSize) => TextFit.of(
          lines,
          preferredSize: preferredSize,
          minFontSize: minFontSize,
          maxLines: maxLines,
          area: constraints.biggest,
          textDirection: textDirection,
        );
        var fitted = fit(
          lines,
          lines.length == 1 ? minFontSizeAlone : minFontSize,
        );
        if (!fitted.isWhole && lines.length > 1) {
          fitted = fit([lines.first], minFontSizeAlone);
        }
        final texts = [
          for (final line in fitted.lines)
            Text(
              line.text,
              maxLines: fitted.maxLines,
              overflow: TextOverflow.ellipsis,
              textAlign: textAlign,
              textScaler: TextScaler.noScaling,
              style: line.style,
            ),
        ];
        if (texts.length == 1) return texts.single;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: textAlign == TextAlign.center
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: texts,
        );
      },
    );
  }
}

/// The largest whole step from the preferred size down to the smallest at
/// which texts fit below each other.
@immutable
class TextFit {
  const TextFit._({
    required this.lines,
    required this.maxLines,
    required this.isWhole,
  });

  factory TextFit.of(
    List<FittedLine> lines, {
    required double preferredSize,
    required double minFontSize,
    required int maxLines,
    required Size area,
    TextDirection textDirection = TextDirection.ltr,
  }) {
    List<FittedLine> sized(double fontSize) => [
      for (final (i, line) in lines.indexed)
        FittedLine(
          line.text,
          line.style.copyWith(
            fontSize: i == 0
                ? fontSize
                : math.max(smallest, fontSize * line.share),
          ),
          share: line.share,
        ),
    ];
    bool fits(double fontSize) {
      var height = 0.0;
      for (final line in sized(fontSize)) {
        final lineHeight = _heightWhole(
          line,
          maxLines: maxLines,
          maxWidth: area.width,
          textDirection: textDirection,
        );
        if (lineHeight == null) return false;
        height += lineHeight;
      }
      return height <= area.height;
    }

    TextFit whole(double fontSize) =>
        TextFit._(lines: sized(fontSize), maxLines: maxLines, isWhole: true);

    final largest = math.max(preferredSize, minFontSize);
    if (fits(largest)) return whole(largest);
    // Each step halves what is left: a board may have two dozen labels to
    // fit while someone waits to see what they chose.
    var tooLarge = 0;
    var steps = (largest - minFontSize).ceil();
    double after(int steps) => math.max(minFontSize, largest - steps);
    if (steps == 0 || !fits(minFontSize)) {
      final atSmallest = sized(minFontSize);
      return TextFit._(
        lines: atSmallest,
        maxLines: _linesWithin(
          atSmallest.first.style,
          area.height,
          textDirection,
        ).clamp(1, maxLines),
        isWhole: false,
      );
    }
    while (steps - tooLarge > 1) {
      final middle = (tooLarge + steps) ~/ 2;
      if (fits(after(middle))) {
        steps = middle;
      } else {
        tooLarge = middle;
      }
    }
    return whole(after(steps));
  }

  /// No text after the first gets smaller than this.
  static const smallest = 11.0;

  /// The texts with the size they are shown at.
  final List<FittedLine> lines;
  final int maxLines;

  /// Whether all of every text is shown.
  final bool isWhole;

  double get fontSize => lines.first.style.fontSize!;
}

/// The height of [line] when it stays within [maxLines] and [maxWidth]
/// without splitting a word, or null when it does not.
double? _heightWhole(
  FittedLine line, {
  required int maxLines,
  required double maxWidth,
  required TextDirection textDirection,
}) {
  TextPainter lay(String text, int maxLines, double maxWidth) => TextPainter(
    text: TextSpan(text: text, style: line.style),
    maxLines: maxLines,
    textDirection: textDirection,
  )..layout(maxWidth: maxWidth);

  for (final word in line.text.split(RegExp(r'\s+'))) {
    final painter = lay(word, 1, double.infinity);
    final width = painter.width;
    painter.dispose();
    if (width > maxWidth) return null;
  }
  final painter = lay(line.text, maxLines, maxWidth);
  final height = painter.didExceedMaxLines ? null : painter.height;
  painter.dispose();
  return height;
}

/// How many whole lines of [style] fit into [height].
int _linesWithin(TextStyle style, double height, TextDirection textDirection) {
  if (!height.isFinite) return 1 << 20;
  final painter = TextPainter(
    text: TextSpan(text: ' ', style: style),
    textDirection: textDirection,
  );
  final lineHeight = painter.preferredLineHeight;
  painter.dispose();
  return height ~/ lineHeight;
}
