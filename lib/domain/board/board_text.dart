import 'package:flutter/widgets.dart' show StringCharacters;

import 'board_problem.dart';

/// Bounds that keep every board readable and every saved board small.
abstract final class BoardLimits {
  /// Choices in one place: the home page or one folder, shown and hidden
  /// together.
  static const maxChoicesInPlace = 24;
  static const maxQuickAnswers = 4;

  /// Choices on a whole board, in every folder.
  static const maxChoicesOnBoard = 200;
  static const maxBoards = 12;

  /// Folders inside each other. The home page is not a folder.
  static const maxFolderDepth = 3;

  /// Characters as a person counts them (an emoji is one, and so is a letter
  /// with its accents).
  static const maxLabelLength = 24;
  static const maxPhraseLength = 150;
  static const maxBoardNameLength = 40;
  static const maxIdLength = 40;

  /// The longest side of a photograph in pixels: sharp on a tablet's largest
  /// card, yet small enough for many of them to fit in one backup.
  static const maxPhotoSide = 768;
}

/// Text rules shared by the caregiver's forms, saved boards, and backups.
abstract final class BoardText {
  static final _whitespace = RegExp(r'\s+');
  static final _control = RegExp(r'[\u0000-\u001F\u007F-\u009F]');

  /// More code units than any emoji or accented letter takes. A thousand
  /// accents on one letter still count as one character, but would keep a
  /// device busy for minutes.
  static const _maxUnitsPerCharacter = 16;

  /// What typed text becomes when saved: trimmed, with every run of spaces
  /// or line breaks turned into one space.
  static String normalize(String text) =>
      text.trim().replaceAll(_whitespace, ' ');

  static int length(String text) => text.characters.length;

  static BoardProblem? labelProblem(String label) => _problem(
    label,
    BoardLimits.maxLabelLength,
    blank: BoardProblem.blankLabel,
    tooLong: BoardProblem.labelTooLong,
  );

  static BoardProblem? phraseProblem(String phrase) => _problem(
    phrase,
    BoardLimits.maxPhraseLength,
    blank: BoardProblem.blankPhrase,
    tooLong: BoardProblem.phraseTooLong,
  );

  static BoardProblem? boardNameProblem(String name) => _problem(
    name,
    BoardLimits.maxBoardNameLength,
    blank: BoardProblem.blankName,
    tooLong: BoardProblem.nameTooLong,
  );

  /// Whether [symbol] is exactly one character as a person counts them, such
  /// as one emoji or one letter.
  static bool isOneSymbol(String symbol) =>
      symbol.length <= 32 &&
      symbol.trim().isNotEmpty &&
      !_control.hasMatch(symbol) &&
      length(symbol) == 1;

  /// Checks already-normalized text; anything else is invalid.
  static BoardProblem? _problem(
    String text,
    int maxLength, {
    required BoardProblem blank,
    required BoardProblem tooLong,
  }) {
    if (text.isEmpty) return blank;
    if (text.length > maxLength * _maxUnitsPerCharacter) return tooLong;
    if (text != normalize(text) || _control.hasMatch(text)) {
      return BoardProblem.invalidText;
    }
    if (length(text) > maxLength) return tooLong;
    return null;
  }
}
