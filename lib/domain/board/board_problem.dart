/// Why a board, or a change to one, was refused.
enum BoardProblem {
  blankLabel,
  labelTooLong,
  blankPhrase,
  phraseTooLong,

  /// Text with control characters, or not trimmed and single-spaced.
  invalidText,

  /// A choice without words in any language.
  noWords,
  unknownIcon,
  unknownColor,

  /// A picture character that is not exactly one character.
  invalidSymbol,

  /// A photograph or recording whose name is not one CareBridge gives.
  invalidMedia,
  invalidId,
  duplicateId,

  /// More choices in one place than it can hold.
  tooMany,

  /// More choices on the whole board than it can hold.
  tooManyOnBoard,

  /// More quick answers than fit beside each other.
  tooManyQuickAnswers,

  /// Folders inside folders inside folders, deeper than anyone should have
  /// to go to say something.
  folderTooDeep,

  /// Quick answers say something at once, so they never open a folder.
  folderInQuickAnswers,

  /// A folder moved into itself or into a folder inside it.
  folderInsideItself,

  /// A folder that still has choices inside cannot become a plain choice.
  folderNotEmpty,

  /// Every choice hidden, or no choices at all: the board would be empty.
  noneVisible,

  /// The choice, folder, or board to change does not exist.
  unknownChoice,
  unknownBoard,
  blankName,
  nameTooLong,
  tooManyBoards,

  /// The board in use cannot be deleted.
  boardInUse,

  /// Languages, page size, or favorites that make no sense together.
  invalidOptions,

  /// Saved or imported data that is not shaped like a board.
  invalidFormat,
}

class BoardException implements Exception {
  const BoardException(this.problem, this.detail);
  final BoardProblem problem;

  /// For developers and tests; never shown on the board.
  final String detail;

  @override
  String toString() => 'BoardException(${problem.name}): $detail';
}
