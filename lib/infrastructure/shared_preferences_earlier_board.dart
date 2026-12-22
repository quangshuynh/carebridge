import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/board/board_library.dart';
import '../domain/board/board_problem.dart';
import '../domain/board/legacy_board.dart';
import '../domain/strict_json.dart';
import '../domain/vocabulary/ready_made_boards.dart';

/// Reads the single board CareBridge kept in key-value storage before it had
/// several boards, folders, and photographs. The value is never changed, and
/// removed only when a caregiver erases everything, so going back to that
/// version finds its board again.
class SharedPreferencesEarlierBoard {
  SharedPreferencesEarlierBoard({
    Future<SharedPreferences> Function()? preferences,
  }) : _preferences = preferences ?? SharedPreferences.getInstance;
  final Future<SharedPreferences> Function() _preferences;

  static const boardKey = 'board.choices';
  static const schemaVersion = 1;

  /// The saved choices as the only board. Null when none were saved; throws
  /// [BoardException] when they cannot be read.
  Future<BoardLibrary?> read() async {
    final Object? saved = (await _preferences()).get(boardKey);
    if (saved == null) return null;
    try {
      if (saved is! String) throw const FormatException('not text');
      final object = StrictJsonObject(jsonDecode(saved), 'saved board');
      if (object.read<int>('schemaVersion') != schemaVersion) {
        throw const FormatException('unknown version');
      }
      final choices = LegacyBoard.decodeChoices(object.raw('choices'));
      object.finish();
      final original = ReadyMadeBoards.originalLibrary();
      return original.withBoard(original.active.copyWith(choices: choices));
    } on FormatException catch (error) {
      throw BoardException(BoardProblem.invalidFormat, error.message);
    }
  }

  Future<void> erase() async {
    final removed = await (await _preferences()).remove(boardKey);
    if (!removed) throw StateError('The earlier board was not removed.');
  }
}
