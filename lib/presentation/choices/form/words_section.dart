import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/board/board_choice.dart';
import '../../../domain/board/board_problem.dart';
import '../../../domain/board/board_text.dart';
import '../../../domain/preferences/preferences.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/speech_service.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import '../../widgets/named_field.dart';
import '../../widgets/phrase_preview.dart';
import 'words_draft.dart';

/// The words of one language: typing them and hearing them. [recording] is
/// where a familiar voice says them.
class WordsSection extends StatelessWidget {
  const WordsSection({
    required this.words,
    required this.isOnly,
    required this.suggestion,
    required this.speech,
    required this.sound,
    required this.recording,
    required this.onChanged,
    super.key,
  });
  final WordsDraft words;

  /// Whether the board uses no other language. Its name is then left out.
  final bool isOnly;

  /// What CareBridge knows for the words in the other language. Null when it
  /// knows nothing, or when there are words in this one.
  final ChoiceWords? suggestion;
  final SpeechService speech;
  final SoundPreferences sound;
  final Widget? recording;
  final VoidCallback onChanged;

  // A line break or tab, typed or pasted, becomes a space so words on
  // either side never run together.
  static final _noLineBreaks = FilteringTextInputFormatter.deny(
    RegExp(r'[\r\n\t]'),
    replacementString: ' ',
  );

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final style = TextStyle(
      color: CareBridgePalette.of(context).ink,
      fontSize: 22,
      locale: words.language.locale,
    );
    final suffix = words.keySuffix;
    final children = [
      NamedField(
        name: messages.formLabel,
        language: isOnly ? null : words.language,
        length: (
          typed: BoardText.length(words.label.text),
          most: BoardLimits.maxLabelLength,
        ),
        problem: _problemMessage(messages, words.labelProblem),
        usualProblem: messages.formBlankLabel,
        field: TextField(
          key: Key('choice-label-field$suffix'),
          controller: words.label,
          onChanged: (_) {
            words.labelProblem = null;
            onChanged();
          },
          style: style,
          maxLength: BoardLimits.maxLabelLength,
          inputFormatters: [_noLineBreaks],
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.next,
          hintLocales: [words.language.locale],
          decoration: formFieldDecoration(
            context,
            hasProblem: words.labelProblem != null,
          ),
        ),
      ),
      NamedField(
        name: messages.formPhrase,
        language: isOnly ? null : words.language,
        length: (
          typed: BoardText.length(words.phrase.text),
          most: BoardLimits.maxPhraseLength,
        ),
        help: messages.formPhraseHelp,
        problem: _problemMessage(messages, words.phraseProblem),
        usualProblem: messages.formBlankPhrase,
        action: PhrasePreview(
          buttonKey: Key('choice-hear$suffix'),
          speech: speech,
          sound: sound,
          phrases: [
            if (words.typedPhrase.isNotEmpty)
              SpokenPhrase(words.typedPhrase, words.language),
          ],
        ),
        suggestion: switch (suggestion) {
          null => null,
          final suggestion => CaregiverSmallButton(
            key: Key('choice-suggestion$suffix'),
            icon: Icons.lightbulb_outline_rounded,
            label: messages.formUseSuggestion(suggestion.label),
            onPressed: () {
              words.fillIn(suggestion);
              onChanged();
            },
          ),
        },
        field: TextField(
          key: Key('choice-phrase-field$suffix'),
          controller: words.phrase,
          onChanged: (_) {
            words.phraseProblem = null;
            onChanged();
          },
          style: style,
          minLines: 2,
          maxLines: 4,
          maxLength: BoardLimits.maxPhraseLength,
          keyboardType: TextInputType.text,
          inputFormatters: [_noLineBreaks],
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          hintLocales: [words.language.locale],
          decoration: formFieldDecoration(
            context,
            hasProblem: words.phraseProblem != null,
          ),
        ),
      ),
      ?recording,
    ];
    return isOnly
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: children,
          )
        : CaregiverSection(title: words.language.ownName, children: children);
  }

  static String? _problemMessage(
    AppLocalizations messages,
    BoardProblem? problem,
  ) => switch (problem) {
    null => null,
    BoardProblem.blankLabel => messages.formBlankLabel,
    BoardProblem.labelTooLong => messages.formTooLong(
      BoardLimits.maxLabelLength,
    ),
    BoardProblem.blankPhrase => messages.formBlankPhrase,
    BoardProblem.phraseTooLong => messages.formTooLong(
      BoardLimits.maxPhraseLength,
    ),
    _ => messages.formInvalidText,
  };
}
