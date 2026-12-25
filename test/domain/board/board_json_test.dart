import 'dart:convert';

import 'package:carebridge/domain/board/board_json.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/board/legacy_board.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

Matcher throwsProblem(BoardProblem problem) => throwsA(
  isA<BoardException>().having((error) => error.problem, 'problem', problem),
);

/// The full library as decoded JSON that a test can damage.
Map<String, Object?> fullJson() =>
    jsonDecode(jsonEncode(BoardJson.encodeLibrary(fullLibrary())))
        as Map<String, Object?>;

Map<String, Object?> at(Object? json, List<Object> path) {
  for (final step in path) {
    json = switch (step) {
      final int index => (json! as List<Object?>)[index],
      _ => (json! as Map<String, Object?>)[step],
    };
  }
  return json! as Map<String, Object?>;
}

const secondBoard = <Object>['boards', 1];
const swimming = <Object>[...secondBoard, 'choices', 1, 'folder', 'choices', 0];

void main() {
  test('everything on a board survives being written and read', () {
    expect(BoardJson.decodeLibrary(fullJson()), fullLibrary());
  });

  test('the layout is stable', () {
    final json = BoardJson.encodeBoard(
      boardOf([englishChoice('food', label: 'Food')]),
    );
    expect(
      jsonEncode(json),
      '''
{"id":"board-1","name":"Test board",
"languages":{"shown":["en"],"spoken":["en"],"vietnameseSelf":"none"},
"layout":{"perPage":"all","keepPlaces":false,"favorites":false,"recent":false,"clear":false},
"favorites":[],"quickAnswers":[],
"choices":[{"id":"food","words":{"en":{"label":"Food","phrase":"I want Food."}},
"picture":{"icon":"star"},"color":"white","visible":true}]}'''
          .replaceAll('\n', ''),
    );
  });

  test('reading what was written writes the same thing again', () {
    final text = jsonEncode(fullJson());
    expect(
      jsonEncode(
        BoardJson.encodeLibrary(BoardJson.decodeLibrary(jsonDecode(text))),
      ),
      text,
    );
  });

  group('refuses', () {
    void refuses(
      String what,
      BoardProblem problem,
      void Function(Map<String, Object?> json) damage,
    ) => test(what, () {
      final json = fullJson();
      damage(json);
      expect(() => BoardJson.decodeLibrary(json), throwsProblem(problem));
    });

    const format = BoardProblem.invalidFormat;
    refuses('a missing board name', format, (json) {
      at(json, secondBoard).remove('name');
    });
    refuses('an unknown field beside the boards', format, (json) {
      json['note'] = 'hello';
    });
    refuses('an unknown field beside the languages', format, (json) {
      at(json, [...secondBoard, 'languages'])['note'] = 'hello';
    });
    refuses('an unknown field on a board', format, (json) {
      at(json, secondBoard)['note'] = 'hello';
    });
    refuses('an unknown field on a choice', format, (json) {
      at(json, swimming)['order'] = 3;
    });
    refuses('an unknown field in words', format, (json) {
      at(json, [...swimming, 'words', 'en'])['tone'] = 'loud';
    });
    refuses('words in an unknown language', format, (json) {
      at(json, [...swimming, 'words'])['fr'] = {'label': 'x', 'phrase': 'x'};
    });
    refuses('an unknown layout option', format, (json) {
      at(json, [...secondBoard, 'layout'])['spin'] = true;
    });
    refuses('text where true or false belongs', format, (json) {
      at(json, swimming)['visible'] = 'yes';
    });
    refuses('an empty value where a recording belongs', format, (json) {
      at(json, [...swimming, 'words', 'en'])['recording'] = null;
    });
    refuses('an unknown language', format, (json) {
      at(json, [...secondBoard, 'languages'])['shown'] = ['xx'];
    });
    refuses('an unknown word for I', format, (json) {
      at(json, [...secondBoard, 'languages'])['vietnameseSelf'] = 'it';
    });
    refuses('no words at all', BoardProblem.noWords, (json) {
      at(json, swimming)['words'] = <String, Object?>{};
    });
    refuses('two pictures on one choice', format, (json) {
      at(json, [...swimming, 'picture'])['icon'] = 'star';
    });
    refuses(
      'a photo name that leaves the folder',
      BoardProblem.invalidMedia,
      (json) =>
          at(json, [...swimming, 'picture'])['photo'] = '../../etc/passwd',
    );
    refuses(
      'a recording used as a photo',
      BoardProblem.invalidMedia,
      (json) =>
          at(json, [...swimming, 'picture'])['photo'] = sampleRecording.name,
    );
    refuses('a repeated id', BoardProblem.duplicateId, (json) {
      at(json, swimming)['id'] = 'drink';
    });
    refuses('a favorite that is not there', BoardProblem.invalidOptions, (
      json,
    ) {
      at(json, secondBoard)['favorites'] = ['gone'];
    });
    refuses('a board in use that is not there', BoardProblem.unknownBoard, (
      json,
    ) {
      json['active'] = 'board-9';
    });
    refuses('too many choices on one page', BoardProblem.tooMany, (json) {
      at(json, secondBoard)['choices'] = List.filled(25, null);
    });
    refuses('folders nested without end', BoardProblem.folderTooDeep, (json) {
      Object? nested = <Object?>[];
      for (var i = 0; i < 500; i++) {
        nested = [
          {
            'id': 'deep-$i',
            'words': {
              'en': {'label': 'x', 'phrase': 'x'},
            },
            'picture': <String, Object?>{},
            'color': 'white',
            'visible': true,
            'folder': {'says': true, 'choices': nested},
          },
        ];
      }
      at(json, secondBoard)['choices'] = nested;
    });
    test('anything that is not an object', () {
      for (final json in [null, 3, 'text', <Object?>[]]) {
        expect(() => BoardJson.decodeLibrary(json), throwsProblem(format));
      }
    });
  });

  group('choices saved by an earlier version', () {
    final saved = [
      {
        'id': 'food',
        'label': 'Lunch',
        'phrase': 'I want lunch.',
        'icon': 'food',
        'color': 'orange',
        'visible': false,
      },
      {
        'id': 'custom-3',
        'label': 'Swim',
        'phrase': 'I want to swim.',
        'icon': 'ball',
        'color': 'blue',
        'visible': true,
      },
    ];

    test('keep their ids, words, pictures, order, and visibility', () {
      final choices = LegacyBoard.decodeChoices(saved);
      expect(choices.map((choice) => choice.id), ['food', 'custom-3']);
      expect(choices.first.isVisible, isFalse);
      expect(
        choices.first.words[BoardLanguage.english]!.phrase,
        'I want lunch.',
      );
      expect(choices.last.colorId, 'blue');
      expect(boardOf(choices).validate, returnsNormally);
      expect(boardOf(choices).nextChoiceId, 'custom-4');
    });

    test('are refused when they are not shaped like that version', () {
      for (final damaged in <Object?>[
        null,
        'text',
        [3],
        [
          {...saved.first, 'folder': <String, Object?>{}},
        ],
        [
          {...saved.first}..remove('label'),
        ],
      ]) {
        expect(
          () => LegacyBoard.decodeChoices(damaged),
          throwsProblem(BoardProblem.invalidFormat),
        );
      }
    });
  });
}
