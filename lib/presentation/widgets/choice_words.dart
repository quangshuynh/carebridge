import 'package:flutter/widgets.dart';

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_language.dart';
import 'fitted_text.dart';

/// Which of a choice's words to read or show.
typedef WordsPart = String Function(ChoiceWords words);

String labelOf(ChoiceWords words) => words.label;
String phraseOf(ChoiceWords words) => words.phrase;

/// A choice's words in each of [languages] it has them in, leaving out a
/// second language that says it with the very same words.
List<(BoardLanguage, String)> wordsIn(
  BoardChoice choice,
  List<BoardLanguage> languages,
  WordsPart part,
) {
  final shown = <(BoardLanguage, String)>[];
  for (final language in choice.languagesFor(languages)) {
    final text = part(choice.words[language]!);
    if (shown.every((other) => other.$2 != text)) shown.add((language, text));
  }
  return shown;
}

/// One text, or one in each of two languages above each other with the first
/// more prominent, whole and as large as their space allows. A space too
/// small for both keeps the first.
class BilingualText extends StatelessWidget {
  const BilingualText(
    this.lines, {
    required this.style,
    this.maxLines = 2,
    this.minFontSize = 14,
    this.minFontSizeAlone,
    this.textAlign = TextAlign.center,
    super.key,
  });
  final List<(BoardLanguage, String)> lines;
  final TextStyle style;
  final int maxLines;
  final double minFontSize;

  /// The smallest one text gets by itself. Null is [minFontSize].
  final double? minFontSizeAlone;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox();
    return FittedLines(
      [
        for (final (i, (language, text)) in lines.indexed)
          FittedLine(
            text,
            // The language decides which letter forms and line breaks are
            // used.
            style.copyWith(
              locale: language.locale,
              fontWeight: i == 0 ? null : FontWeight.w600,
            ),
            share: i == 0 ? 1 : 0.75,
          ),
      ],
      maxLines: maxLines,
      minFontSize: minFontSize,
      minFontSizeAlone: minFontSizeAlone,
      textAlign: textAlign,
    );
  }
}
