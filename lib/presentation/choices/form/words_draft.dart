import 'package:flutter/widgets.dart';

import '../../../domain/board/board.dart';
import '../../../domain/board/board_choice.dart';
import '../../../domain/board/board_language.dart';
import '../../../domain/board/board_problem.dart';
import '../../../domain/board/board_text.dart';
import '../../../domain/board/media_ref.dart';
import '../../../domain/vocabulary/ready_made_choices.dart';

/// What a choice shows and says in one language while it is being changed.
class WordsDraft {
  WordsDraft(this.language, this.saved)
    : label = TextEditingController(text: saved?.label),
      phrase = TextEditingController(text: saved?.phrase),
      _recording = saved?.recording,
      _recordedPhrase = saved?.phrase ?? '',
      hasBegunRecording = saved?.recording != null;
  final BoardLanguage language;

  /// Null while the choice has no words in this language.
  final ChoiceWords? saved;
  final TextEditingController label;
  final TextEditingController phrase;

  /// Found when the caregiver tried to save, until they type again.
  BoardProblem? labelProblem;
  BoardProblem? phraseProblem;

  MediaRef? _recording;
  String _recordedPhrase;

  /// Whether a familiar voice is or was recorded for this phrase. What can be
  /// done with a recording stays in sight from then on, so that nothing moves
  /// when one is ready.
  bool hasBegunRecording;

  String get typedLabel => BoardText.normalize(label.text);
  String get typedPhrase => BoardText.normalize(phrase.text);

  /// Nothing is typed, so the choice has no words in this language.
  bool get isBlank => typedLabel.isEmpty && typedPhrase.isEmpty;

  /// A familiar voice saying [recordedPhrase].
  MediaRef? get recording => _recording;
  String get recordedPhrase => _recordedPhrase;

  ChoiceWords get words => ChoiceWords(
    label: typedLabel,
    phrase: typedPhrase,
    recording: _recording,
  );

  bool get hasChanges =>
      isBlank && _recording == null ? saved != null : words != saved;

  bool get hasProblem => labelProblem != null || phraseProblem != null;

  void check() {
    labelProblem = BoardText.labelProblem(typedLabel);
    phraseProblem = BoardText.phraseProblem(typedPhrase);
  }

  void clearProblems() => labelProblem = phraseProblem = null;

  void fillIn(ChoiceWords words) {
    label.text = words.label;
    phrase.text = words.phrase;
  }

  void keepRecording(MediaRef recording, {required String of}) {
    _recording = recording;
    _recordedPhrase = of;
  }

  void removeRecording() => _recording = null;

  /// The keys of everything for this language end with this. The original
  /// English ones keep their names.
  String get keySuffix =>
      language == BoardLanguage.english ? '' : '-${language.code}';

  void dispose() {
    label.dispose();
    phrase.dispose();
  }
}

/// A choice's words in every language its board uses.
class AllWordsDraft {
  AllWordsDraft(this.board, this.saved)
    : inEach = [
        for (final language in board.languages.used)
          WordsDraft(language, saved?.words[language]),
      ];
  final Board board;

  /// Null for a new choice.
  final BoardChoice? saved;
  final List<WordsDraft> inEach;

  bool get hasChanges => inEach.any((words) => words.hasChanges);
  bool get hasProblem => inEach.any((words) => words.hasProblem);

  /// The words of every language that has any.
  Map<BoardLanguage, ChoiceWords> get typed => {
    for (final words in inEach)
      if (!words.isBlank) words.language: words.words,
  };

  /// Marks what is missing. A language may be left out altogether as long as
  /// the choice has words in another.
  void check() {
    for (final words in inEach) {
      words.clearProblems();
    }
    final filled = inEach.where((words) => !words.isBlank);
    for (final words in filled.isEmpty ? inEach.take(1) : filled) {
      words.check();
    }
  }

  /// Nothing is missing from a language left out, once there are words in
  /// another.
  void noticeWords() {
    if (typed.isEmpty) return;
    for (final words in inEach.where((words) => words.isBlank)) {
      words.clearProblems();
    }
  }

  /// The words CareBridge knows for a language left blank, going by what is
  /// typed in another.
  ChoiceWords? suggestionFor(WordsDraft words) => words.isBlank
      ? ReadyMadeChoices.suggestionFor(
          BoardChoice(
            id: 'typed',
            words: typed,
            picture: const NoPicture(),
            colorId: '',
          ),
          words.language,
          board.vietnameseSelf,
        )
      : null;

  /// What is typed, and the words the choice keeps in languages its board
  /// does not use. A language emptied on purpose is left out.
  Map<BoardLanguage, ChoiceWords> toSave() {
    final typed = this.typed;
    return switch (saved) {
      null => typed,
      final saved => {
        for (final MapEntry(key: language, value: words)
            in ReadyMadeChoices.reworded(saved, typed).entries)
          if (typed.containsKey(language) ||
              !board.languages.used.contains(language))
            language: words,
      },
    };
  }

  void dispose() {
    for (final words in inEach) {
      words.dispose();
    }
  }
}
