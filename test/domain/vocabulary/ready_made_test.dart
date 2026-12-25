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

  test('no two suggestions have the same picture, because it is all that '
      'tells them apart for someone who does not read', () {
    final idsByPicture = <ChoicePicture, List<String>>{};
    for (final choice in ReadyMadeChoices.all) {
      (idsByPicture[choice.picture] ??= []).add(choice.id);
    }
    expect(idsByPicture.values.where((ids) => ids.length > 1), isEmpty);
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

    test('leaves a whole sentence behind when it is left out', () {
      String phraseOf(String id) =>
          ReadyMadeChoices.byId(id)
              .wordsIn(BoardLanguage.vietnamese, VietnameseSelf.omitted)
              .phrase;
      expect(phraseOf('drink'), 'Muốn uống gì đó.');
      // Dropping the word alone would leave "Chở đi chơi", "Ôm đi", or
      // "Để tự chọn", which nobody says.
      expect(phraseOf('drive'), 'Muốn được chở đi chơi.');
      expect(phraseOf('hug'), 'Ôm một cái đi.');
      expect(phraseOf('stay-with-me'), 'Ở lại đây đi.');
      expect(phraseOf('let-me-choose'), 'Muốn tự chọn.');
      expect(phraseOf('by-myself'), 'Muốn tự làm.');
      expect(phraseOf('slower'), 'Chậm lại một chút giùm.');
      expect(phraseOf('not-here'), 'Cái muốn nói không có ở đây.');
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
      expect(vietnamese(changed, 'rest'), 'Muốn nằm nghỉ.');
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

    group('can be added to a whole board', () {
      const words = BoardLanguage.vietnamese;
      final music = englishChoice(
        'music',
        label: 'Music',
        phrase: 'I want to listen to music.',
      );
      const mine = ChoiceWords(label: 'Nghỉ', phrase: 'Con mệt rồi.');
      final board = boardOf(
        [
          music,
          englishChoice('grandma', label: 'Grandma’s house'),
          englishChoice(
            'more-things',
            inside: [
              englishChoice(
                'custom-1',
                label: 'Swimming',
                phrase: 'I want to go swimming.',
                isVisible: false,
              ),
            ],
          ),
          englishChoice('rest').copyWith(
            words: {
              BoardLanguage.english: const ChoiceWords(
                label: 'Rest',
                phrase: 'I need to rest.',
              ),
              words: mine,
            },
          ),
        ],
        quickAnswers: [englishChoice('yes', label: 'Yes', phrase: 'Yes.')],
        languages: both,
      ).copyWith(vietnameseSelf: VietnameseSelf.con);

      test('to every choice CareBridge knows, wherever it is, and to no '
          'other', () {
        expect(ReadyMadeChoices.lackingWords(board).map((c) => c.id), [
          'yes',
          'music',
          'grandma',
          'more-things',
          'custom-1',
        ]);
        expect(ReadyMadeChoices.suggestionsFor(board).keys, [
          'yes',
          'music',
          'custom-1',
        ]);

        final added = ReadyMadeChoices.withSuggestions(board);
        expect(vietnamese(added, 'yes'), 'Dạ có.');
        expect(vietnamese(added, 'music'), 'Con muốn nghe nhạc.');
        expect(vietnamese(added, 'custom-1'), 'Con muốn đi bơi.');
        expect(ReadyMadeChoices.lackingWords(added).map((c) => c.id), [
          'grandma',
          'more-things',
        ]);
        expect(ReadyMadeChoices.suggestionsFor(added), isEmpty);
      });

      test('without changing words, a recording, or anything else that is '
          'there', () {
        final recorded = music.copyWith(
          words: {
            BoardLanguage.english: music.words[BoardLanguage.english]!
                .withRecording(sampleRecording),
          },
        );
        final before = board.copyWith(
          choices: [recorded, ...board.choices.skip(1)],
        );
        final after = ReadyMadeChoices.withSuggestions(before);
        expect(after.byId('rest'), before.byId('rest'));
        expect(after.byId('grandma'), before.byId('grandma'));
        for (final choice in before.everyChoice) {
          final now = after.byId(choice.id)!;
          for (final MapEntry(:key, :value) in choice.words.entries) {
            expect(now.words[key], value, reason: choice.id);
          }
          expect(now.isVisible, choice.isVisible);
          expect(now.picture, choice.picture);
        }
        expect(
          after.everyChoice.map((choice) => choice.id),
          before.everyChoice.map((choice) => choice.id),
        );
      });

      test('in either direction, and only for languages the board uses', () {
        const swim = ChoiceWords(label: 'Đi bơi', phrase: 'Em muốn đi bơi.');
        final onlyVietnamese = boardOf([
          englishChoice('swim').copyWith(words: {words: swim}),
        ]);
        final added = ReadyMadeChoices.withSuggestions(onlyVietnamese);
        expect(added.byId('swim')!.words, const {
          words: swim,
          BoardLanguage.english: ChoiceWords(
            label: 'Swimming',
            phrase: 'I want to go swimming.',
          ),
        });
        final english = board.withLanguages(BoardLanguages.english);
        expect(ReadyMadeChoices.lackingWords(english), isEmpty);
        expect(ReadyMadeChoices.withSuggestions(english), english);
      });
    });
  });

  test('recording a familiar voice keeps the suggested words in the other '
      'language; other words drop them', () {
    final food = ReadyMadeBoards.originalLibrary().active.byId('food')!;
    final english = food.words[BoardLanguage.english]!;
    Iterable<BoardLanguage> languagesAfter(ChoiceWords words) =>
        ReadyMadeChoices.reworded(food, {BoardLanguage.english: words}).keys;
    expect(
      languagesAfter(english.withRecording(sampleRecording)),
      unorderedEquals(BoardLanguage.values),
    );
    expect(
      languagesAfter(ChoiceWords(label: english.label, phrase: 'I am full.')),
      [BoardLanguage.english],
    );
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
