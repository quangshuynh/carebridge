import '../strict_json.dart';
import 'board_choice.dart';
import 'board_language.dart';
import 'board_problem.dart';
import 'board_text.dart';

/// Reads the list of choices CareBridge saved, and wrote to version 2
/// backups, before boards had folders, photographs, and a second language.
abstract final class LegacyBoard {
  /// The choices of a saved list, in order, with English words. Throws
  /// [BoardException] for anything that version would not have written.
  static List<BoardChoice> decodeChoices(Object? json) {
    if (json is! List<Object?>) {
      throw const BoardException(
        BoardProblem.invalidFormat,
        '"choices" must be a list',
      );
    }
    if (json.length > BoardLimits.maxChoicesInPlace) {
      throw BoardException(BoardProblem.tooMany, '${json.length} choices');
    }
    try {
      return List.unmodifiable([for (final item in json) _decode(item)]);
    } on FormatException catch (error) {
      throw BoardException(BoardProblem.invalidFormat, error.message);
    }
  }

  static BoardChoice _decode(Object? json) {
    final object = StrictJsonObject(json, 'choice');
    final choice = BoardChoice(
      id: object.read<String>('id'),
      words: Map.unmodifiable({
        BoardLanguage.english: ChoiceWords(
          label: object.read<String>('label'),
          phrase: object.read<String>('phrase'),
        ),
      }),
      picture: IconPicture(object.read<String>('icon')),
      colorId: object.read<String>('color'),
      isVisible: object.read<bool>('visible'),
    );
    object.finish();
    return choice;
  }
}
