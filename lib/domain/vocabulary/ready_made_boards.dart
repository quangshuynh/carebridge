import '../board/board.dart';
import '../board/board_choice.dart';
import '../board/board_language.dart';
import '../board/board_library.dart';
import '../board/vietnamese_self.dart';
import 'ready_made_choices.dart';

/// A board a caregiver can start from.
enum ReadyMadeBoard {
  /// The six choices CareBridge starts with.
  original,

  /// Quick answers, core words, and folders for everyday life.
  everyday,

  /// Four large choices.
  fourChoices,

  /// Yes and no, as large as the screen allows.
  yesAndNo,

  /// Nothing yet.
  empty,
}

abstract final class ReadyMadeBoards {
  static const originalIds = [
    'food',
    'drink',
    'drive',
    'help',
    'rest',
    'finished',
  ];

  /// The six built-in choices, in English with suggested Vietnamese words
  /// for when a caregiver turns Vietnamese on.
  static List<BoardChoice> originalChoices([
    VietnameseSelf self = VietnameseSelf.omitted,
  ]) => _choices(originalIds, self);

  /// The board CareBridge starts with. Settings show another name in their
  /// own language until a caregiver gives it one.
  static const firstName = 'My choices';
  static const _firstId = 'board-1';

  static bool isUnnamed(Board board) =>
      board.id == _firstId && board.name == firstName;

  /// What CareBridge shows until a caregiver saves something: one board with
  /// the original six choices, in English.
  static BoardLibrary originalLibrary() => BoardLibrary(
    boards: [
      build(
        ReadyMadeBoard.original,
        name: firstName,
        languages: BoardLanguages.english,
        self: VietnameseSelf.omitted,
      ),
    ],
    activeId: _firstId,
  );

  static Board build(
    ReadyMadeBoard kind, {
    required String name,
    required BoardLanguages languages,
    required VietnameseSelf self,
  }) {
    final base = Board(
      id: _firstId,
      name: name,
      choices: const [],
      languages: languages,
      vietnameseSelf: self,
    );
    return switch (kind) {
      ReadyMadeBoard.original => base.copyWith(choices: originalChoices(self)),
      ReadyMadeBoard.everyday => base.copyWith(
        quickAnswers: _choices(['yes', 'no', 'stop', 'help'], self),
        choices: [
          ..._choices([
            'more',
            'finished',
            'something-else',
            'break',
            'bathroom',
            'not-here',
          ], self),
          _folder('food', VocabularyTopic.food, self),
          _folder('drink', VocabularyTopic.drinks, self),
          _folder('activities', VocabularyTopic.activities, self),
          _folder('comfort', VocabularyTopic.comfort, self),
          _folder('feelings', VocabularyTopic.feelings, self),
          _folder('preferences', VocabularyTopic.preferences, self),
        ],
        options: const BoardOptions(
          choicesPerPage: 12,
          keepsPlaces: true,
          showsClear: true,
        ),
      ),
      ReadyMadeBoard.fourChoices => base.copyWith(
        choices: _choices(['more', 'finished', 'help', 'stop'], self),
        options: const BoardOptions(choicesPerPage: 4, keepsPlaces: true),
      ),
      ReadyMadeBoard.yesAndNo => base.copyWith(
        choices: _choices(['yes', 'no'], self),
        options: const BoardOptions(choicesPerPage: 2, keepsPlaces: true),
      ),
      ReadyMadeBoard.empty => base,
    }..validate();
  }

  static List<BoardChoice> _choices(List<String> ids, VietnameseSelf self) =>
      List.unmodifiable([
        for (final id in ids) ReadyMadeChoices.byId(id).toChoice(self),
      ]);

  /// A folder choice holding every other choice of its topic.
  static BoardChoice _folder(
    String id,
    VocabularyTopic topic,
    VietnameseSelf self,
  ) => ReadyMadeChoices.byId(id).toChoice(
    self,
    inside: ChoiceFolder(
      choices: List.unmodifiable([
        for (final choice in ReadyMadeChoices.byTopic[topic]!)
          if (choice.id != id) choice.toChoice(self),
      ]),
    ),
  );
}
