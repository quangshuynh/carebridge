import 'dart:convert';

import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/infrastructure/shared_preferences_earlier_board.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A board exactly as CareBridge 1.0 saved it.
const savedByEarlierVersion =
    '{"schemaVersion":1,"choices":['
    '{"id":"drink","label":"Water","phrase":"Water, please.",'
    '"icon":"drink","color":"blue","visible":true},'
    '{"id":"food","label":"Food","phrase":"I would like something to eat.",'
    '"icon":"food","color":"orange","visible":false},'
    '{"id":"custom-1","label":"Swim","phrase":"I want to swim.",'
    '"icon":"ball","color":"teal","visible":true}]}';

void main() {
  test('nothing was saved', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await SharedPreferencesEarlierBoard().read(), isNull);
  });

  test('keeps every choice, its order, and what was hidden', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesEarlierBoard.boardKey: savedByEarlierVersion,
    });
    final board = (await SharedPreferencesEarlierBoard().read())!.active;
    expect(
      [
        for (final choice in board.choices)
          (choice.id, choice.labelIn(board.languages.shown), choice.isVisible),
      ],
      [
        ('drink', 'Water', true),
        ('food', 'Food', false),
        ('custom-1', 'Swim', true),
      ],
    );
    expect(board.languages, BoardLanguages.english);
    // Reading never changes what was saved.
    final stored = await SharedPreferences.getInstance();
    expect(
      stored.getString(SharedPreferencesEarlierBoard.boardKey),
      savedByEarlierVersion,
    );
  });

  test('is gone once it is erased', () async {
    SharedPreferences.setMockInitialValues({
      SharedPreferencesEarlierBoard.boardKey: savedByEarlierVersion,
    });
    await SharedPreferencesEarlierBoard().erase();
    expect(await SharedPreferencesEarlierBoard().read(), isNull);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  test('is refused when it is damaged', () async {
    final json = jsonDecode(savedByEarlierVersion) as Map<String, Object?>;
    for (final damaged in <Object>[
      7,
      'not json',
      jsonEncode({...json, 'schemaVersion': 9}),
      jsonEncode({...json, 'extra': true}),
      jsonEncode({'schemaVersion': 1}),
    ]) {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesEarlierBoard.boardKey: damaged,
      });
      await expectLater(
        SharedPreferencesEarlierBoard().read(),
        throwsA(isA<BoardException>()),
        reason: '$damaged',
      );
    }
  });
}
