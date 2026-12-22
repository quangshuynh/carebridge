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
/// more prominent, whole and as large as their space allows.
class BilingualText extends StatelessWidget {
  const BilingualText(
    this.lines, {
    required this.style,
    this.maxLines = 2,
    this.minFontSize = 14,
    this.textAlign = TextAlign.center,
    super.key,
  });
  final List<(BoardLanguage, String)> lines;
  final TextStyle style;
  final int maxLines;
  final double minFontSize;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    Widget line(int index) {
      final (language, text) = lines[index];
      return FittedText(
        text,
        maxLines: maxLines,
        minFontSize: index == 0 ? minFontSize : minFontSize - 2,
        textAlign: textAlign,
        // The language decides which letter forms and line breaks are used.
        style: style.copyWith(
          locale: language.locale,
          fontSize: index == 0 ? null : style.fontSize! * 0.75,
          fontWeight: index == 0 ? null : FontWeight.w600,
        ),
      );
    }

    if (lines.length < 2) return lines.isEmpty ? const SizedBox() : line(0);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: switch (textAlign) {
        TextAlign.center => CrossAxisAlignment.center,
        _ => CrossAxisAlignment.start,
      },
      children: [
        for (var i = 0; i < lines.length; i++)
          Flexible(flex: i == 0 ? 3 : 2, child: line(i)),
      ],
    );
  }
}
