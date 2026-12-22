import 'dart:typed_data';

import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';

/// Made-up files and boards for tests. Nothing here is about a real person.
final samplePhotoBytes = Uint8List.fromList([1, 2, 3, 4]);
final sampleRecordingBytes = Uint8List.fromList([5, 6, 7, 8]);
final samplePhoto = MediaRef.of(MediaKind.photo, samplePhotoBytes);
final sampleRecording = MediaRef.of(MediaKind.recording, sampleRecordingBytes);

/// A plain English choice called [label] that says "I want [label]."
BoardChoice englishChoice(
  String id, {
  String? label,
  String? phrase,
  bool isVisible = true,
  ChoicePicture picture = const IconPicture('star'),
  String colorId = 'white',
  List<BoardChoice>? inside,
}) => BoardChoice(
  id: id,
  words: {
    BoardLanguage.english: ChoiceWords(
      label: label ?? id,
      phrase: phrase ?? 'I want ${label ?? id}.',
    ),
  },
  picture: picture,
  colorId: colorId,
  isVisible: isVisible,
  folder: inside == null ? null : ChoiceFolder(choices: inside),
);

Board boardOf(
  List<BoardChoice> choices, {
  String id = 'board-1',
  String name = 'Test board',
  List<BoardChoice> quickAnswers = const [],
  List<String> favoriteIds = const [],
  BoardLanguages languages = BoardLanguages.english,
  BoardOptions options = const BoardOptions(),
}) => Board(
  id: id,
  name: name,
  choices: choices,
  quickAnswers: quickAnswers,
  favoriteIds: favoriteIds,
  languages: languages,
  options: options,
);

BoardLibrary libraryOf(List<BoardChoice> choices) =>
    BoardLibrary(boards: [boardOf(choices)], activeId: 'board-1');

/// Uses everything a board can hold: two languages, a photograph, a symbol,
/// words only, a recording, hidden choices, nested folders, quick answers,
/// favorites, a layout, and a chosen word for "I".
BoardLibrary fullLibrary() {
  final swim = BoardChoice(
    id: 'custom-1',
    words: {
      BoardLanguage.english: const ChoiceWords(
        label: 'Swimming',
        phrase: 'I want to go swimming.',
      ),
      BoardLanguage.vietnamese: ChoiceWords(
        label: 'Đi bơi',
        phrase: 'Con muốn đi bơi.',
        recording: sampleRecording,
      ),
    },
    picture: PhotoPicture(samplePhoto, showsWhole: true),
    colorId: 'teal',
  );
  final outside = BoardChoice(
    id: 'outside',
    words: const {
      BoardLanguage.english: ChoiceWords(
        label: 'Outside',
        phrase: 'I want to go outside.',
      ),
    },
    picture: const IconPicture('tree'),
    colorId: 'green',
    folder: ChoiceFolder(
      saysPhrase: false,
      choices: [
        swim,
        englishChoice('park', picture: const NoPicture()),
        englishChoice(
          'places',
          inside: [englishChoice('beach', picture: const SymbolPicture('🏖️'))],
        ),
      ],
    ),
  );
  return BoardLibrary(
    activeId: 'board-2',
    boards: [
      boardOf([
        englishChoice('food', isVisible: false),
        englishChoice('rest', colorId: 'purple'),
      ]),
      Board(
        id: 'board-2',
        name: 'Weekend — cuối tuần',
        languages: const BoardLanguages(
          shown: [BoardLanguage.vietnamese, BoardLanguage.english],
          spoken: [BoardLanguage.vietnamese],
        ),
        vietnameseSelf: VietnameseSelf.con,
        options: const BoardOptions(
          choicesPerPage: 6,
          keepsPlaces: true,
          showsFavorites: true,
          showsRecent: true,
          showsClear: true,
        ),
        quickAnswers: [englishChoice('yes'), englishChoice('no')],
        choices: [
          englishChoice('drink'),
          outside,
          englishChoice('help', isVisible: false),
        ],
        favoriteIds: const ['custom-1', 'drink'],
      ),
    ],
  );
}
