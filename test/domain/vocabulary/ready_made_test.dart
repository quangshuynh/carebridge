import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/vietnamese_self.dart';
import 'package:carebridge/domain/choice_visual_catalog.dart';
import 'package:carebridge/domain/vocabulary/ready_made_boards.dart';
import 'package:carebridge/domain/vocabulary/ready_made_choices.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

const both = BoardLanguages(
  shown: [BoardLanguage.english, BoardLanguage.vietnamese],
  spoken: [BoardLanguage.vietnamese],
);

String vietnamese(Board board, String id) =>
    board.byId(id)!.words[BoardLanguage.vietnamese]!.phrase;

void main() {
  test('every suggestion has its own id and fits on a card', () {
    final ids = ReadyMadeChoices.all.map((choice) => choice.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    for (final self in VietnameseSelf.values) {
      for (final choice in ReadyMadeChoices.all) {
        final board = boardOf([choice.toChoice(self)]);
        expect(board.validate, returnsNormally, reason: choice.id);
        final phrase = vietnamese(board, choice.id);
        expect(phrase, isNot(contains('{')), reason: choice.id);
        expect(phrase, endsWith('.'), reason: choice.id);
        expect(phrase[0], phrase[0].toUpperCase(), reason: choice.id);
      }
    }
  });

  test('the words people need to refuse or change their mind are there', () {
    for (final id in [
      'yes',
      'no',
      'more',
      'finished',
      'stop',
      'help',
      'break',
      'something-else',
      'do-not-want',
      'changed-my-mind',
      'later',
      'wait',
      'not-here',
    ]) {
      expect(ReadyMadeChoices.byId(id).english.$2, isNotEmpty);
    }
  });

  group('the Vietnamese word for I', () {
    test('is left out unless a caregiver picks one', () {
      final board = ReadyMadeBoards.originalLibrary().active;
      expect(board.vietnameseSelf, VietnameseSelf.omitted);
      expect(vietnamese(board, 'food'), 'Muốn ăn.');
      expect(vietnamese(board, 'help'), 'Giúp với.');
    });

    test('is used in every suggested phrase, politely to someone older', () {
      final board = ReadyMadeBoards.build(
        ReadyMadeBoard.everyday,
        name: 'Test',
        languages: both,
        self: VietnameseSelf.con,
      );
      expect(vietnamese(board, 'food'), 'Con muốn ăn.');
      expect(vietnamese(board, 'yes'), 'Dạ có.');
      final toYounger = ReadyMadeChoices.withVietnameseSelf(
        board,
        VietnameseSelf.anh,
      );
      expect(vietnamese(toYounger, 'food'), 'Anh muốn ăn.');
      expect(vietnamese(toYounger, 'yes'), 'Có.');
      expect(vietnamese(toYounger, 'help'), 'Giúp anh với.');
      expect(toYounger.vietnameseSelf, VietnameseSelf.anh);
    });

    test('never changes words a caregiver wrote or recorded', () {
      final original = ReadyMadeBoards.originalLibrary().active;
      final food = original.byId('food')!;
      ChoiceDraft reworded(String id, ChoiceWords words) => ChoiceDraft(
        words: {...original.byId(id)!.words, BoardLanguage.vietnamese: words},
        picture: food.picture,
        colorId: food.colorId,
      );
      final edited = original
          .withEdited(
            'food',
            reworded(
              'food',
              const ChoiceWords(label: 'Ăn', phrase: 'Đói bụng quá.'),
            ),
          )
          .withEdited(
            'rest',
            reworded(
              'rest',
              original
                  .byId('rest')!
                  .words[BoardLanguage.vietnamese]!
                  .withRecording(sampleRecording),
            ),
          );
      final changed = ReadyMadeChoices.withVietnameseSelf(
        edited,
        VietnameseSelf.em,
      );
      expect(vietnamese(changed, 'food'), 'Đói bụng quá.');
      expect(vietnamese(changed, 'rest'), 'Cần nghỉ ngơi.');
      expect(vietnamese(changed, 'drive'), 'Chở em đi chơi.');
    });
  });

  group('suggested words for the other language', () {
    test('are offered only for words CareBridge knows', () {
      final known = englishChoice(
        'custom-1',
        label: 'Music',
        phrase: 'I want to listen to music.',
      );
      expect(
        ReadyMadeChoices.suggestionFor(
          known,
          BoardLanguage.vietnamese,
          VietnameseSelf.con,
        ),
        const ChoiceWords(label: 'Nghe nhạc', phrase: 'Con muốn nghe nhạc.'),
      );
      expect(
        ReadyMadeChoices.suggestionFor(
          englishChoice('custom-2', label: 'Grandma’s house'),
          BoardLanguage.vietnamese,
          VietnameseSelf.con,
        ),
        isNull,
      );
    });
  });

  group('ready-made boards', () {
    test('the original board is exactly the six it always was', () {
      final board = ReadyMadeBoards.originalLibrary().active;
      expect(
        [
          for (final choice in board.choices)
            (
              choice.id,
              choice.words[BoardLanguage.english]!.label,
              choice.words[BoardLanguage.english]!.phrase,
              (choice.picture as IconPicture).iconId,
              choice.colorId,
            ),
        ],
        [
          ('food', 'Food', 'I would like something to eat.', 'food', 'orange'),
          ('drink', 'Drink', 'I would like a drink.', 'drink', 'blue'),
          ('drive', 'Drive', 'I want to go for a drive.', 'car', 'green'),
          ('help', 'Help', 'I need help.', 'hand', 'red'),
          ('rest', 'Rest', 'I need to rest.', 'bed', 'purple'),
          ('finished', 'Finished', 'I am finished.', 'flag', 'gray'),
        ],
      );
      expect(board.languages, BoardLanguages.english);
      expect(board.options, const BoardOptions());
      expect(board.quickAnswers, isEmpty);
    });

    test('all of them are valid, and only the empty one needs work', () {
      for (final kind in ReadyMadeBoard.values) {
        final board = ReadyMadeBoards.build(
          kind,
          name: 'Test',
          languages: both,
          self: VietnameseSelf.omitted,
        );
        expect(board.validate, returnsNormally);
        expect(board.isUsable, kind != ReadyMadeBoard.empty);
      }
    });

    test('the everyday board keeps places and can take a message back', () {
      final board = ReadyMadeBoards.build(
        ReadyMadeBoard.everyday,
        name: 'Test',
        languages: both,
        self: VietnameseSelf.omitted,
      );
      expect(board.quickAnswers.map((choice) => choice.id), [
        'yes',
        'no',
        'stop',
        'help',
      ]);
      expect(board.options.keepsPlaces, isTrue);
      expect(board.options.showsClear, isTrue);
      expect(board.choices, hasLength(12));
      expect(
        board
            .choicesIn(const BoardPlace.folder('feelings'))!
            .map((choice) => choice.id),
        contains('sad'),
      );
    });
  });

  test('every picture and color has a name in both languages', () {
    for (final language in BoardLanguage.values) {
      final icons = ChoiceVisualCatalog.icons.map((o) => o.nameIn(language));
      final colors = ChoiceVisualCatalog.colors.map((o) => o.nameIn(language));
      for (final names in [icons.toList(), colors.toList()]) {
        expect(names.every((name) => name.trim().isNotEmpty), isTrue);
        expect(names.toSet(), hasLength(names.length));
      }
    }
    final ids = ChoiceVisualCatalog.icons.map((option) => option.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
  });
}
