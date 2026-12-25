import 'package:carebridge/domain/board/board.dart';
import 'package:carebridge/domain/board/board_choice.dart';
import 'package:carebridge/domain/board/board_language.dart';
import 'package:carebridge/domain/board/board_problem.dart';
import 'package:carebridge/domain/board/board_text.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/sample_boards.dart';

Matcher throwsProblem(BoardProblem problem) => throwsA(
  isA<BoardException>().having((error) => error.problem, 'problem', problem),
);

List<String> idsIn(Board board, [BoardPlace place = BoardPlace.home]) => [
  for (final choice in board.choicesIn(place)!) choice.id,
];

const draft = ChoiceDraft(
  words: {
    BoardLanguage.english: ChoiceWords(label: 'New', phrase: 'Something new.'),
  },
  picture: IconPicture('star'),
  colorId: 'blue',
);

void main() {
  final board = boardOf(
    [
      englishChoice('a'),
      englishChoice(
        'folder',
        inside: [
          englishChoice('b'),
          englishChoice('inner', inside: [englishChoice('c')]),
        ],
      ),
      englishChoice('d', isVisible: false),
    ],
    quickAnswers: [englishChoice('yes')],
    favoriteIds: ['b', 'a'],
  );
  const folder = BoardPlace.folder('folder');
  const inner = BoardPlace.folder('inner');

  group('finding choices', () {
    test('reads quick answers, then every choice with its folder', () {
      expect(board.everyChoice.map((choice) => choice.id), [
        'yes',
        'a',
        'folder',
        'b',
        'inner',
        'c',
        'd',
      ]);
    });

    test('knows where each choice is', () {
      expect(board.placeOf('a'), BoardPlace.home);
      expect(board.placeOf('yes'), BoardPlace.quickAnswers);
      expect(board.placeOf('b'), folder);
      expect(board.placeOf('c'), inner);
      expect(board.placeOf('nothing'), isNull);
      expect(board.choicesIn(const BoardPlace.folder('a')), isNull);
    });

    test('lists every place, an outer folder before those inside it', () {
      expect(board.places, [
        BoardPlace.home,
        BoardPlace.quickAnswers,
        folder,
        inner,
      ]);
    });

    test('finds everything in a folder, however deep', () {
      expect(
        board.byId('folder')!.everyChoiceInside.map((choice) => choice.id),
        ['b', 'inner', 'c'],
      );
      expect(board.byId('a')!.everyChoiceInside, isEmpty);
    });

    test('knows which other choices would look like a second copy', () {
      final bilingual = boardOf(
        [
          englishChoice('a', label: 'Tea'),
          englishChoice('folder', inside: [englishChoice('b', label: 'Rice')]),
        ],
        languages: const BoardLanguages(
          shown: [BoardLanguage.english],
          spoken: [BoardLanguage.vietnamese],
        ),
      ).withEdited('a', draft);
      final others = [
        englishChoice('same-word-inside-a-folder', label: 'rice'),
        englishChoice('reworded-away', label: 'Tea'),
        englishChoice('a', label: 'Something new'),
      ];
      expect(bilingual.alreadyHere(others), {'same-word-inside-a-folder'});
      // Words in a language the board does not use are never seen on it.
      expect(
        bilingual
            .withLanguages(
              const BoardLanguages(
                shown: [BoardLanguage.vietnamese],
                spoken: [BoardLanguage.vietnamese],
              ),
            )
            .alreadyHere(others),
        isEmpty,
      );
    });

    test('lists the folders on the way to a page', () {
      expect(board.foldersTo(BoardPlace.home), isEmpty);
      expect(board.foldersTo(inner).map((choice) => choice.id), [
        'folder',
        'inner',
      ]);
    });

    test('a hidden folder hides what is inside it', () {
      expect(board.isShown('c'), isTrue);
      expect(board.isShown('d'), isFalse);
      final hidden = board.withVisibility('folder', visible: false);
      expect(hidden.isShown('c'), isFalse);
      expect(hidden.shownFavorites.map((choice) => choice.id), ['a']);
    });
  });

  group('places on a page', () {
    test('close up behind a hidden choice by default', () {
      final hidden = board.withVisibility('a', visible: false);
      expect(hidden.slotsIn(BoardPlace.home).map((choice) => choice?.id), [
        'folder',
      ]);
    });

    test('stay empty when the board keeps places', () {
      final kept = board
          .withOptions(const BoardOptions(keepsPlaces: true))
          .withVisibility('a', visible: false);
      expect(kept.slotsIn(BoardPlace.home).map((choice) => choice?.id), [
        null,
        'folder',
        null,
      ]);
    });
  });

  group('adding', () {
    test('gives a new id and the last place', () {
      final added = board
          .withAdded(folder, draft)
          .withAdded(BoardPlace.home, draft);
      expect(idsIn(added, folder), ['b', 'inner', 'custom-1']);
      expect(idsIn(added), ['a', 'folder', 'd', 'custom-2']);
      expect(added.byId('custom-1')!.isVisible, isTrue);
    });

    test('an inserted choice never repeats an id already on the board', () {
      final again = board.withInserted(
        BoardPlace.home,
        englishChoice('folder', inside: [englishChoice('b')]),
      );
      expect(idsIn(again), ['a', 'folder', 'd', 'custom-1']);
      expect(idsIn(again, const BoardPlace.folder('custom-1')), ['custom-2']);
      expect(again.placeOf('b'), folder);
    });

    test('is refused when a place, or the quick answers, are full', () {
      final full = boardOf([
        for (var i = 0; i < BoardLimits.maxChoicesInPlace; i++)
          englishChoice('choice-$i'),
      ]);
      expect(
        () => full.withAdded(BoardPlace.home, draft),
        throwsProblem(BoardProblem.tooMany),
      );
      var quick = board;
      while (quick.quickAnswers.length < BoardLimits.maxQuickAnswers) {
        quick = quick.withAdded(BoardPlace.quickAnswers, draft);
      }
      expect(
        () => quick.withAdded(BoardPlace.quickAnswers, draft),
        throwsProblem(BoardProblem.tooManyQuickAnswers),
      );
    });

    test('is refused when the whole board is full', () {
      Board crowded = boardOf([
        for (var i = 0; i < 9; i++) englishChoice('folder-$i', inside: []),
      ]);
      expect(() {
        for (var i = 0; i < BoardLimits.maxChoicesOnBoard; i++) {
          crowded = crowded.withAdded(
            BoardPlace.folder('folder-${i ~/ 24}'),
            draft,
          );
        }
      }, throwsProblem(BoardProblem.tooManyOnBoard));
      expect(crowded.everyChoice, hasLength(BoardLimits.maxChoicesOnBoard));
    });

    test('there is room up to the limit of the place and of the board', () {
      expect(board.roomIn(BoardPlace.home), BoardLimits.maxChoicesInPlace - 3);
      expect(board.roomIn(folder), BoardLimits.maxChoicesInPlace - 2);
      expect(
        board.roomIn(BoardPlace.quickAnswers),
        BoardLimits.maxQuickAnswers - 1,
      );
      expect(board.roomIn(const BoardPlace.folder('gone')), 0);

      var crowded = boardOf([
        for (var i = 0; i < 9; i++) englishChoice('folder-$i', inside: []),
      ]);
      const last = BoardPlace.folder('folder-8');
      for (var i = 0; crowded.roomIn(last) > 0; i++) {
        crowded = crowded.withAdded(
          BoardPlace.folder('folder-${i ~/ 24}'),
          draft,
        );
      }
      expect(crowded.everyChoice, hasLength(BoardLimits.maxChoicesOnBoard));
      expect(
        crowded.choicesIn(last)!.length,
        lessThan(BoardLimits.maxChoicesInPlace),
      );
    });

    test('is refused in a folder that is gone', () {
      expect(
        () => board.withAdded(const BoardPlace.folder('gone'), draft),
        throwsProblem(BoardProblem.unknownChoice),
      );
    });
  });

  group('editing', () {
    test('changes words and picture, keeping id, place, and folder', () {
      final edited = board
          .withVisibility('folder', visible: false)
          .withEdited('folder', draft);
      final choice = edited.byId('folder')!;
      expect(choice.labelIn(const [BoardLanguage.english]), 'New');
      expect(choice.isVisible, isFalse);
      expect(choice.folder!.choices, hasLength(2));
      expect(idsIn(edited), idsIn(board));
    });

    test('leaves the board it started from unchanged', () {
      final before = board.byId('b');
      board.withEdited('b', draft);
      expect(board.byId('b'), before);
    });
  });

  group('moving', () {
    test('goes earlier or later and stops at the ends', () {
      expect(idsIn(board.withMoved('d', -1)), ['a', 'd', 'folder']);
      expect(idsIn(board.withMoved('d', -9)), ['d', 'a', 'folder']);
      expect(board.withMoved('a', -1), board);
      expect(idsIn(board.withMoved('b', 1), folder), ['inner', 'b']);
    });

    test('goes to an exact place in the resulting order', () {
      expect(idsIn(board.withMovedTo('a', BoardPlace.home, index: 2)), [
        'folder',
        'd',
        'a',
      ]);
    });

    test('goes between pages, taking its folder along', () {
      final moved = board.withMovedTo('inner', BoardPlace.home, index: 0);
      expect(idsIn(moved), ['inner', 'a', 'folder', 'd']);
      expect(idsIn(moved, inner), ['c']);
      expect(idsIn(moved, folder), ['b']);
      expect(moved.withMovedTo('inner', folder).choices, board.choices);
    });

    test('never moves into a folder that is gone, which would lose it', () {
      expect(
        () => board.withMovedTo('a', const BoardPlace.folder('gone')),
        throwsProblem(BoardProblem.unknownChoice),
      );
    });

    test('never puts a folder inside itself', () {
      for (final target in [folder, inner]) {
        expect(
          () => board.withMovedTo('folder', target),
          throwsProblem(BoardProblem.folderInsideItself),
        );
      }
    });

    test('never puts a folder in the quick answers', () {
      expect(
        () => board.withMovedTo('folder', BoardPlace.quickAnswers),
        throwsProblem(BoardProblem.folderInQuickAnswers),
      );
      expect(
        idsIn(
          board.withMovedTo('a', BoardPlace.quickAnswers),
          BoardPlace.quickAnswers,
        ),
        ['yes', 'a'],
      );
    });

    test('never nests folders too deep', () {
      final deep = boardOf([
        englishChoice(
          'one',
          inside: [
            englishChoice(
              'two',
              inside: [
                englishChoice('three', inside: [englishChoice('x')]),
              ],
            ),
          ],
        ),
      ]);
      expect(deep.validate, returnsNormally);
      expect(
        () => deep.withFolder('x', opens: true),
        throwsProblem(BoardProblem.folderTooDeep),
      );
    });
  });

  group('removing', () {
    test('takes the folder’s choices and their favorites with it', () {
      final removed = board.withRemoved('folder');
      expect(idsIn(removed), ['a', 'd']);
      expect(removed.byId('c'), isNull);
      expect(removed.favoriteIds, ['a']);
    });
  });

  group('folders', () {
    test('an empty one can become a plain choice again', () {
      final opened = board.withFolder('a', opens: true);
      expect(opened.byId('a')!.opensFolder, isTrue);
      // A favorite says something, so a folder is no longer one.
      expect(opened.favoriteIds, ['b']);
      expect(
        opened.withFolder('a', opens: false).byId('a')!.opensFolder,
        isFalse,
      );
    });

    test('one with choices inside is never emptied by accident', () {
      expect(
        () => board.withFolder('folder', opens: false),
        throwsProblem(BoardProblem.folderNotEmpty),
      );
    });

    test('can open without saying anything', () {
      expect(board.byId('folder')!.isSpoken, isTrue);
      final silent = board.withFolderSpeech('folder', saysPhrase: false);
      expect(silent.byId('folder')!.isSpoken, isFalse);
      expect(idsIn(silent, folder), idsIn(board, folder));
    });
  });

  group('favorites', () {
    test('are added last, removed, and reordered', () {
      final more = board.withFavorite('c', favorite: true);
      expect(more.favoriteIds, ['b', 'a', 'c']);
      expect(more.withFavoriteMoved('c', -5).favoriteIds, ['c', 'b', 'a']);
      expect(more.withFavoriteMoved('b', 5).favoriteIds, ['a', 'c', 'b']);
      expect(more.withFavoriteMoved('c', 1), more);
      expect(more.withFavorite('b', favorite: false).favoriteIds, ['a', 'c']);
      expect(more.withFavorite('b', favorite: true), more);
    });

    test('never change where a choice is', () {
      final more = board.withFavorite('c', favorite: true);
      expect(more.choices, board.choices);
    });
  });

  group('validation', () {
    void refused(Board board, BoardProblem problem) =>
        expect(board.validate, throwsProblem(problem));

    BoardChoice worded(String label, String phrase) =>
        englishChoice('x', label: label, phrase: phrase);

    test('checks words in every language', () {
      refused(boardOf([worded('', 'Hi.')]), BoardProblem.blankLabel);
      refused(boardOf([worded('Hi', '')]), BoardProblem.blankPhrase);
      refused(boardOf([worded(' Hi', 'Hi.')]), BoardProblem.invalidText);
      refused(boardOf([worded('Hi', 'Hi\u0007.')]), BoardProblem.invalidText);
      refused(boardOf([worded('a' * 25, 'Hi.')]), BoardProblem.labelTooLong);
      refused(boardOf([worded('Hi', 'a' * 151)]), BoardProblem.phraseTooLong);
      refused(
        boardOf([
          englishChoice('x').copyWith(
            words: const {
              BoardLanguage.english: ChoiceWords(label: 'X', phrase: 'X.'),
              BoardLanguage.vietnamese: ChoiceWords(label: '', phrase: 'X.'),
            },
          ),
        ]),
        BoardProblem.blankLabel,
      );
      refused(
        boardOf([englishChoice('x').copyWith(words: const {})]),
        BoardProblem.noWords,
      );
    });

    test('refuses a single letter with endless accents', () {
      final endless = 'e${'\u0301' * 1000}';
      refused(boardOf([worded(endless, 'Hi.')]), BoardProblem.labelTooLong);
      final phrase = endless * 3;
      refused(boardOf([worded('Hi', phrase)]), BoardProblem.phraseTooLong);
    });

    test('counts characters as people do', () {
      for (final character in [
        '👩‍👩‍👧',
        '👨🏻‍❤️‍💋‍👨🏽',
        'e\u0323\u0302',
      ]) {
        expect(
          boardOf([worded(character * 24, 'Hi.')]).validate,
          returnsNormally,
          reason: character,
        );
      }
      expect(
        boardOf([worded('Đồ ăn ế ẩm quá trời ơiii', 'Hi.')]).validate,
        returnsNormally,
      );
    });

    test('checks pictures and colors', () {
      Board pictured(ChoicePicture picture) =>
          boardOf([englishChoice('x', picture: picture)]);
      refused(pictured(const IconPicture('nope')), BoardProblem.unknownIcon);
      refused(pictured(const SymbolPicture('ab')), BoardProblem.invalidSymbol);
      refused(pictured(const SymbolPicture(' ')), BoardProblem.invalidSymbol);
      refused(
        pictured(PhotoPicture(sampleRecording)),
        BoardProblem.invalidMedia,
      );
      for (final fine in const [
        SymbolPicture('🍎'),
        SymbolPicture('👩‍👩‍👧'),
        SymbolPicture('A'),
        NoPicture(),
      ]) {
        expect(pictured(fine).validate, returnsNormally);
      }
      refused(
        boardOf([englishChoice('x', colorId: 'plaid')]),
        BoardProblem.unknownColor,
      );
    });

    test('takes as many favorites as fit in one place', () {
      List<BoardChoice> choices(int count) => [
        for (var i = 1; i <= count; i++) englishChoice('choice$i'),
      ];
      Board favoring(int count) => boardOf(
        [
          ...choices(BoardLimits.maxChoicesInPlace - 1),
          englishChoice('more', inside: [englishChoice('one-more')]),
        ],
        favoriteIds: [
          for (final choice in choices(BoardLimits.maxChoicesInPlace - 1))
            choice.id,
          'one-more',
          'yes',
        ].take(count).toList(),
        quickAnswers: [englishChoice('yes')],
      );
      expect(favoring(BoardLimits.maxChoicesInPlace).validate, returnsNormally);
      refused(
        favoring(BoardLimits.maxChoicesInPlace + 1),
        BoardProblem.invalidOptions,
      );
    });

    test('checks ids across the whole board', () {
      refused(boardOf([], id: 'Bad Id'), BoardProblem.invalidId);
      refused(boardOf([englishChoice('Bad Id')]), BoardProblem.invalidId);
      refused(
        boardOf(
          [
            englishChoice('x', inside: [englishChoice('y')]),
          ],
          quickAnswers: [englishChoice('y')],
        ),
        BoardProblem.duplicateId,
      );
    });

    test('checks the name, languages, page size, and favorites', () {
      refused(boardOf([], name: ''), BoardProblem.blankName);
      refused(boardOf([], name: 'a' * 41), BoardProblem.nameTooLong);
      refused(
        boardOf(
          [],
          languages: const BoardLanguages(
            shown: [],
            spoken: [BoardLanguage.english],
          ),
        ),
        BoardProblem.invalidOptions,
      );
      refused(
        boardOf([], options: const BoardOptions(choicesPerPage: 5)),
        BoardProblem.invalidOptions,
      );
      for (final favorites in [
        ['nothing'],
        ['x', 'x'],
        ['f'],
      ]) {
        refused(
          boardOf([
            englishChoice('x'),
            englishChoice('f', inside: []),
          ], favoriteIds: favorites),
          BoardProblem.invalidOptions,
        );
      }
    });
  });

  group('languages', () {
    final both = englishChoice('x').copyWith(
      words: const {
        BoardLanguage.english: ChoiceWords(label: 'Food', phrase: 'Food.'),
        BoardLanguage.vietnamese: ChoiceWords(label: 'Đồ ăn', phrase: 'Ăn.'),
      },
    );

    test('are used in the order asked for', () {
      const order = [BoardLanguage.vietnamese, BoardLanguage.english];
      expect(both.languagesFor(order), order);
      expect(both.labelIn(order), 'Đồ ăn');
    });

    test('fall back to the words a choice has', () {
      expect(
        englishChoice('x').languagesFor(const [BoardLanguage.vietnamese]),
        [BoardLanguage.english],
      );
      expect(both.languagesFor(const [BoardLanguage.vietnamese]), [
        BoardLanguage.vietnamese,
      ]);
    });
  });

  test('photographs and recordings are found in every folder', () {
    expect(fullLibrary().media, {samplePhoto, sampleRecording});
    expect(samplePhoto.kind, MediaKind.photo);
  });
}
