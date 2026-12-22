import '../../domain/board/board.dart';
import '../../domain/board/board_choice.dart';
import '../../domain/board/board_problem.dart';
import '../../domain/board/board_text.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/choice_words.dart';

/// What caregivers are told about the choices and places of one board.
class ChoiceText {
  const ChoiceText(this.messages, this.board);
  final AppLocalizations messages;
  final Board board;

  /// What a button shows, in every language the board shows.
  String labels(BoardChoice choice) => [
    for (final (_, label) in wordsIn(choice, board.languages.shown, labelOf))
      label,
  ].join(' · ');

  /// What a choice says, in every language the board speaks.
  String phrases(BoardChoice choice) => [
    for (final (_, phrase) in wordsIn(choice, board.languages.spoken, phraseOf))
      phrase,
  ].join(' ');

  /// What to call a choice within a sentence: only one of its labels, in the
  /// language of settings when the board shows that one.
  String name(BoardChoice choice) {
    final shown = board.languages.shown;
    return choice.labelIn([
      ...shown.where((language) => language.code == messages.localeName),
      ...shown,
    ]);
  }

  /// What a place is called: a folder by the words on its button.
  String title(BoardPlace place) => switch (place.folderId) {
    final id? => labels(board.byId(id)!),
    null when place == BoardPlace.home => messages.placeHome,
    null => messages.placeQuickAnswers,
  };

  /// Where a choice in [place] is, such as "On the first page".
  String where(BoardPlace place) => switch (place.folderId) {
    final id? => messages.placeInFolder(name(board.byId(id)!)),
    null when place == BoardPlace.home => messages.placeOnFirst,
    null => messages.placeInQuick,
  };

  /// Whether the communicator can reach a choice, and why not.
  String visibility(BoardChoice choice) => choice.isVisible
      ? hiddenAround(board.placeOf(choice.id)!) ?? messages.choiceShown
      : messages.choiceHidden;

  /// Why nothing in [place] is on the board. Null unless it is a hidden
  /// folder, or inside one.
  String? hiddenAround(BoardPlace place) {
    for (final folder in board.foldersTo(place)) {
      if (!folder.isVisible) return messages.choiceHiddenInside(name(folder));
    }
    return null;
  }

  /// Why a choice cannot go somewhere, become a folder or stop being one, or
  /// leave the board.
  String problem(BoardProblem problem) => switch (problem) {
    BoardProblem.tooMany => messages.placeFull(BoardLimits.maxChoicesInPlace),
    BoardProblem.tooManyQuickAnswers => messages.placeFull(
      BoardLimits.maxQuickAnswers,
    ),
    BoardProblem.folderInsideItself => messages.placeInsideItself,
    BoardProblem.folderTooDeep => messages.placeTooDeep(
      BoardLimits.maxFolderDepth,
    ),
    BoardProblem.folderInQuickAnswers => messages.placeNoFolders,
    BoardProblem.folderNotEmpty => messages.folderNotEmpty,
    BoardProblem.noneVisible => messages.choiceOnlyShown,
    _ => messages.editNotAllowed,
  };
}

/// [text] ending in a full stop unless it already ends a sentence, so it
/// is read with a natural pause.
String asSentence(String text) =>
    RegExp(r'[.!?。！？]$').hasMatch(text) ? text : '$text.';
