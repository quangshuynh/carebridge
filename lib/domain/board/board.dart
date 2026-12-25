import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../choice_visual_catalog.dart';
import 'board_choice.dart';
import 'board_language.dart';
import 'board_problem.dart';
import 'board_text.dart';
import 'media_ref.dart';
import 'vietnamese_self.dart';

/// Somewhere choices are kept on a board: the home page, the quick answers
/// shown on every page, or the page inside one folder.
@immutable
class BoardPlace {
  const BoardPlace._(this._kind, this.folderId);
  const BoardPlace.folder(String id) : this._('folder', id);

  static const home = BoardPlace._('home', null);
  static const quickAnswers = BoardPlace._('quick', null);

  final String _kind;

  /// The choice whose folder this is. Null for the home page and the quick
  /// answers.
  final String? folderId;

  @override
  bool operator ==(Object other) =>
      other is BoardPlace && other._kind == _kind && other.folderId == folderId;

  @override
  int get hashCode => Object.hash(_kind, folderId);

  @override
  String toString() => 'BoardPlace($_kind${folderId ?? ''})';
}

/// How a board is laid out and which extra buttons it offers. The defaults
/// are the original board: every choice at once and nothing else.
@immutable
class BoardOptions {
  const BoardOptions({
    this.choicesPerPage,
    this.keepsPlaces = false,
    this.showsFavorites = false,
    this.showsRecent = false,
    this.showsClear = false,
  });

  /// The page sizes a caregiver can pick.
  static const pageSizes = [1, 2, 3, 4, 6, 8, 9, 12, 16, 20, 24];

  /// Places on one page, or null to show every choice at once as large as
  /// they fit. A fixed number keeps each choice where it is when others are
  /// added after it.
  final int? choicesPerPage;

  /// Whether a hidden choice leaves its place empty, so hiding one never
  /// moves the others.
  final bool keepsPlaces;

  final bool showsFavorites;
  final bool showsRecent;

  /// Whether the board has a button that takes back the current message.
  final bool showsClear;

  bool get isValid =>
      choicesPerPage == null || pageSizes.contains(choicesPerPage);

  BoardOptions withChoicesPerPage(int? choicesPerPage) => BoardOptions(
    choicesPerPage: choicesPerPage,
    keepsPlaces: keepsPlaces,
    showsFavorites: showsFavorites,
    showsRecent: showsRecent,
    showsClear: showsClear,
  );

  BoardOptions copyWith({
    bool? keepsPlaces,
    bool? showsFavorites,
    bool? showsRecent,
    bool? showsClear,
  }) => BoardOptions(
    choicesPerPage: choicesPerPage,
    keepsPlaces: keepsPlaces ?? this.keepsPlaces,
    showsFavorites: showsFavorites ?? this.showsFavorites,
    showsRecent: showsRecent ?? this.showsRecent,
    showsClear: showsClear ?? this.showsClear,
  );

  @override
  bool operator ==(Object other) =>
      other is BoardOptions &&
      other.choicesPerPage == choicesPerPage &&
      other.keepsPlaces == keepsPlaces &&
      other.showsFavorites == showsFavorites &&
      other.showsRecent == showsRecent &&
      other.showsClear == showsClear;

  @override
  int get hashCode => Object.hash(
    choicesPerPage,
    keepsPlaces,
    showsFavorites,
    showsRecent,
    showsClear,
  );
}

/// One complete, saved configuration: its choices in order, the folders
/// inside them, the quick answers shown on every page, favorites, languages,
/// and layout. Every operation returns a new, fully valid board or throws
/// [BoardException] and changes nothing.
@immutable
class Board {
  const Board({
    required this.id,
    required this.name,
    required this.choices,
    this.quickAnswers = const [],
    this.favoriteIds = const [],
    this.languages = BoardLanguages.english,
    this.options = const BoardOptions(),
    this.vietnameseSelf = VietnameseSelf.omitted,
  });
  final String id;

  /// What the caregiver calls this board. Never shown on the board itself.
  final String name;

  /// The home page.
  final List<BoardChoice> choices;
  final List<BoardChoice> quickAnswers;

  /// Choices also shown on the favorites page, in its order.
  final List<String> favoriteIds;
  final BoardLanguages languages;
  final BoardOptions options;

  /// The word used for "I" when Vietnamese phrases are suggested.
  final VietnameseSelf vietnameseSelf;

  static const _customIdPrefix = 'custom-';
  static final _idPattern = RegExp(r'^[a-z0-9][a-z0-9-]*$');

  // Finding choices.

  /// Every choice, hidden ones and those inside folders included, in the
  /// order a caregiver would read them.
  Iterable<BoardChoice> get everyChoice sync* {
    for (final choice in [...quickAnswers, ...choices]) {
      yield choice;
      yield* choice.everyChoiceInside;
    }
  }

  Iterable<MediaRef> get media => everyChoice.expand((choice) => choice.media);

  BoardChoice? byId(String id) {
    for (final choice in everyChoice) {
      if (choice.id == id) return choice;
    }
    return null;
  }

  /// Whether [id] is still the choice it was on [since], with other words
  /// than then at most in a language it did not have. Devices give the same
  /// ids to different choices, so on an imported board it can be another.
  bool stillHas(String id, {required Board since}) {
    final now = byId(id);
    final before = since.byId(id);
    return now != null && before != null && now.saysTheSameAs(before);
  }

  /// Every place on the board: the home page, the quick answers, and each
  /// folder, an outer one before those inside it.
  List<BoardPlace> get places => [
    BoardPlace.home,
    BoardPlace.quickAnswers,
    for (final choice in everyChoice)
      if (choice.opensFolder) BoardPlace.folder(choice.id),
  ];

  /// How many more choices fit in [place], where hidden ones take room too.
  int roomIn(BoardPlace place) {
    final here = choicesIn(place);
    if (here == null) return 0;
    final most = place == BoardPlace.quickAnswers
        ? BoardLimits.maxQuickAnswers
        : BoardLimits.maxChoicesInPlace;
    return math.min(
      most - here.length,
      BoardLimits.maxChoicesOnBoard - everyChoice.length,
    );
  }

  /// The ids of those of [others] that would look like a second copy: a
  /// choice here has the same label in a language the board uses.
  Set<String> alreadyHere(Iterable<BoardChoice> others) {
    Iterable<String> labels(BoardChoice choice) => [
      for (final language in languages.used)
        if (choice.words[language] case final words?) words.label.toLowerCase(),
    ];
    final here = {for (final choice in everyChoice) ...labels(choice)};
    return {
      for (final other in others)
        if (labels(other).any(here.contains)) other.id,
    };
  }

  /// The choices kept in [place], shown and hidden. Null when it is a folder
  /// that is no longer on the board.
  List<BoardChoice>? choicesIn(BoardPlace place) {
    if (place == BoardPlace.home) return choices;
    if (place == BoardPlace.quickAnswers) return quickAnswers;
    return byId(place.folderId!)?.folder?.choices;
  }

  BoardPlace? placeOf(String id) {
    if (quickAnswers.any((choice) => choice.id == id)) {
      return BoardPlace.quickAnswers;
    }
    BoardPlace? search(List<BoardChoice> choices, BoardPlace place) {
      for (final choice in choices) {
        if (choice.id == id) return place;
        final folder = choice.folder;
        if (folder == null) continue;
        final found = search(folder.choices, BoardPlace.folder(choice.id));
        if (found != null) return found;
      }
      return null;
    }

    return search(choices, BoardPlace.home);
  }

  /// The folders opened to reach [place] from the home page, outermost
  /// first, ending with [place] itself. Empty for the home page.
  List<BoardChoice> foldersTo(BoardPlace place) {
    final folders = <BoardChoice>[];
    var id = place.folderId;
    while (id != null) {
      final folder = byId(id);
      if (folder == null) return const [];
      folders.insert(0, folder);
      id = placeOf(id)?.folderId;
    }
    return folders;
  }

  /// Whether the communicator can reach the choice: neither it nor a folder
  /// around it is hidden.
  bool isShown(String id) {
    final place = placeOf(id);
    if (place == null || !byId(id)!.isVisible) return false;
    return foldersTo(place).every((folder) => folder.isVisible);
  }

  /// Whether there is anything to choose on the home page. A board without
  /// one can be prepared but not used.
  bool get isUsable => choices.any((choice) => choice.isVisible);

  /// The places of the page for [place], in order. Null is an empty place,
  /// left by a hidden choice when the board keeps places.
  List<BoardChoice?> slotsIn(BoardPlace place) => [
    for (final choice in choicesIn(place) ?? const <BoardChoice>[])
      if (choice.isVisible)
        choice
      else if (options.keepsPlaces && place != BoardPlace.quickAnswers)
        null,
  ];

  /// The favorites the communicator can reach, in order.
  List<BoardChoice> get shownFavorites => [
    for (final id in favoriteIds)
      if (isShown(id)) byId(id)!,
  ];

  // Changing choices.

  Board copyWith({
    String? id,
    String? name,
    List<BoardChoice>? choices,
    List<BoardChoice>? quickAnswers,
    List<String>? favoriteIds,
    BoardLanguages? languages,
    BoardOptions? options,
    VietnameseSelf? vietnameseSelf,
  }) => Board(
    id: id ?? this.id,
    name: name ?? this.name,
    choices: choices == null ? this.choices : List.unmodifiable(choices),
    quickAnswers: quickAnswers == null
        ? this.quickAnswers
        : List.unmodifiable(quickAnswers),
    favoriteIds: favoriteIds == null
        ? this.favoriteIds
        : List.unmodifiable(favoriteIds),
    languages: languages ?? this.languages,
    options: options ?? this.options,
    vietnameseSelf: vietnameseSelf ?? this.vietnameseSelf,
  );

  Board withName(String name) => copyWith(name: name)..validate();

  Board withLanguages(BoardLanguages languages) =>
      copyWith(languages: languages)..validate();

  Board withOptions(BoardOptions options) =>
      copyWith(options: options)..validate();

  /// The id the next added choice gets: one more than the highest custom
  /// number in use, so an id is never given to a second choice.
  String get nextChoiceId {
    var highest = 0;
    for (final choice in everyChoice) {
      if (!choice.id.startsWith(_customIdPrefix)) continue;
      final number = int.tryParse(choice.id.substring(_customIdPrefix.length));
      if (number != null && number > highest) highest = number;
    }
    return '$_customIdPrefix${highest + 1}';
  }

  /// Adds a choice at the end of [place], with [nextChoiceId].
  Board withAdded(BoardPlace place, ChoiceDraft draft) => withInserted(
    place,
    BoardChoice(
      id: nextChoiceId,
      words: Map.unmodifiable(draft.words),
      picture: draft.picture,
      colorId: draft.colorId,
    ),
  );

  /// Adds a ready-made choice, with everything in its folder, at the end of
  /// [place]. Ids already on this board are replaced with new ones.
  Board withInserted(BoardPlace place, BoardChoice choice) {
    _requirePlace(place);
    final taken = {for (final choice in everyChoice) choice.id};
    var next = int.parse(nextChoiceId.substring(_customIdPrefix.length));
    BoardChoice fresh(BoardChoice choice) {
      var id = choice.id;
      while (!taken.add(id)) {
        id = '$_customIdPrefix${next++}';
      }
      return choice
          .withId(id)
          .withFolder(
            choice.folder?.copyWith(
              choices: [
                for (final inside in choice.folder!.choices) fresh(inside),
              ],
            ),
          );
    }

    final added = fresh(choice);
    return _updatePlace(place, (choices) => [...choices, added])..validate();
  }

  /// Changes a choice's words and picture, keeping its id, place, folder,
  /// and visibility.
  Board withEdited(String id, ChoiceDraft draft) => _updateChoice(
    id,
    (choice) => choice.copyWith(
      words: draft.words,
      picture: draft.picture,
      colorId: draft.colorId,
    ),
  );

  Board withVisibility(String id, {required bool visible}) =>
      _updateChoice(id, (choice) => choice.copyWith(isVisible: visible));

  /// Makes a choice open a page of more choices, or only say its phrase
  /// again. A folder with choices inside is never emptied this way.
  Board withFolder(String id, {required bool opens}) {
    final choice = _require(id);
    if (choice.opensFolder == opens) return this;
    if (!opens && choice.folder!.choices.isNotEmpty) {
      throw BoardException(
        BoardProblem.folderNotEmpty,
        'folder "$id" still has choices inside',
      );
    }
    return _updateChoice(
      id,
      (choice) => choice.withFolder(opens ? const ChoiceFolder() : null),
      favoriteIds: [
        for (final favorite in favoriteIds)
          if (favorite != id) favorite,
      ],
    );
  }

  Board withFolderSpeech(String id, {required bool saysPhrase}) =>
      _updateChoice(
        id,
        (choice) =>
            choice.withFolder(choice.folder?.copyWith(saysPhrase: saysPhrase)),
      );

  /// Moves a choice [offset] places later (negative is earlier) where it is,
  /// stopping at either end.
  Board withMoved(String id, int offset) {
    final place = _requirePlaceOf(id);
    final siblings = choicesIn(place)!;
    final from = siblings.indexWhere((choice) => choice.id == id);
    final to = (from + offset).clamp(0, siblings.length - 1);
    return to == from ? this : withMovedTo(id, place, index: to);
  }

  /// Moves a choice into [place], at [index] in the resulting order or at
  /// the end.
  Board withMovedTo(String id, BoardPlace place, {int? index}) {
    final choice = _require(id);
    _requirePlace(place);
    final target = place.folderId;
    if (target == id ||
        choice.everyChoiceInside.any((inside) => inside.id == target)) {
      throw BoardException(
        BoardProblem.folderInsideItself,
        '"$id" cannot move inside itself',
      );
    }
    return _updatePlace(
        _requirePlaceOf(id),
        (choices) => [
          for (final other in choices)
            if (other.id != id) other,
        ],
      )._updatePlace(
        place,
        (choices) => [...choices]
          ..insert((index ?? choices.length).clamp(0, choices.length), choice),
      )
      ..validate();
  }

  /// Deletes a choice and everything in its folder.
  Board withRemoved(String id) {
    final gone = {
      id,
      for (final inside in _require(id).everyChoiceInside) inside.id,
    };
    return _updatePlace(
        _requirePlaceOf(id),
        (choices) => [
          for (final choice in choices)
            if (choice.id != id) choice,
        ],
      ).copyWith(
        favoriteIds: [
          for (final favorite in favoriteIds)
            if (!gone.contains(favorite)) favorite,
        ],
      )
      ..validate();
  }

  /// Adds a choice at the end of the favorites, or takes it out. Its own
  /// place on the board never changes.
  Board withFavorite(String id, {required bool favorite}) {
    _require(id);
    if (favoriteIds.contains(id) == favorite) return this;
    return copyWith(
      favoriteIds: favorite
          ? [...favoriteIds, id]
          : [
              for (final other in favoriteIds)
                if (other != id) other,
            ],
    )..validate();
  }

  Board withFavoriteMoved(String id, int offset) {
    final from = favoriteIds.indexOf(id);
    if (from < 0) throw _unknown(id);
    final to = (from + offset).clamp(0, favoriteIds.length - 1);
    if (to == from) return this;
    final reordered = [...favoriteIds]..removeAt(from);
    return copyWith(favoriteIds: reordered..insert(to, id))..validate();
  }

  /// Applies [edit] to every choice, wherever it is. Ids and folders stay.
  Board withEvery(BoardChoice Function(BoardChoice choice) edit) {
    List<BoardChoice> visit(List<BoardChoice> choices) => [
      for (final choice in choices)
        edit(choice).withFolder(
          choice.folder?.copyWith(choices: visit(choice.folder!.choices)),
        ),
    ];
    return copyWith(choices: visit(choices), quickAnswers: visit(quickAnswers))
      ..validate();
  }

  Board _updateChoice(
    String id,
    BoardChoice Function(BoardChoice choice) edit, {
    List<String>? favoriteIds,
  }) {
    _require(id);
    return _updatePlace(
      _requirePlaceOf(id),
      (choices) => [
        for (final choice in choices) choice.id == id ? edit(choice) : choice,
      ],
    ).copyWith(favoriteIds: favoriteIds)..validate();
  }

  /// Replaces the choices in [place], leaving everything else as it is.
  Board _updatePlace(
    BoardPlace place,
    List<BoardChoice> Function(List<BoardChoice> choices) update,
  ) {
    if (place == BoardPlace.home) return copyWith(choices: update(choices));
    if (place == BoardPlace.quickAnswers) {
      return copyWith(quickAnswers: update(quickAnswers));
    }
    List<BoardChoice> visit(List<BoardChoice> choices) => [
      for (final choice in choices)
        if (choice.folder case final folder?)
          choice.withFolder(
            folder.copyWith(
              choices: choice.id == place.folderId
                  ? update(folder.choices)
                  : visit(folder.choices),
            ),
          )
        else
          choice,
    ];
    return copyWith(choices: visit(choices));
  }

  BoardChoice _require(String id) => byId(id) ?? (throw _unknown(id));

  BoardPlace _requirePlaceOf(String id) => placeOf(id) ?? (throw _unknown(id));

  void _requirePlace(BoardPlace place) {
    if (choicesIn(place) == null) throw _unknown(place.folderId!);
  }

  static BoardException _unknown(String id) =>
      BoardException(BoardProblem.unknownChoice, 'no choice "$id"');

  // Checking.

  /// Throws [BoardException] for the first rule the board breaks.
  void validate() {
    _check(isValidId(id), BoardProblem.invalidId, 'invalid board id "$id"');
    if (BoardText.boardNameProblem(name) case final problem?) {
      throw BoardException(problem, 'board "$id" name: ${problem.name}');
    }
    _check(
      languages.isValid && options.isValid,
      BoardProblem.invalidOptions,
      'board "$id" has invalid languages or options',
    );
    _check(
      quickAnswers.length <= BoardLimits.maxQuickAnswers,
      BoardProblem.tooManyQuickAnswers,
      '${quickAnswers.length} quick answers',
    );
    _check(
      quickAnswers.every((choice) => !choice.opensFolder),
      BoardProblem.folderInQuickAnswers,
      'a quick answer opens a folder',
    );
    final ids = <String>{};
    for (final choice in quickAnswers) {
      _validateChoice(choice, ids);
    }
    _validatePlace(choices, ids, depth: 0);
    _check(
      ids.length <= BoardLimits.maxChoicesOnBoard,
      BoardProblem.tooManyOnBoard,
      '${ids.length} choices exceeds ${BoardLimits.maxChoicesOnBoard}',
    );
    _check(
      favoriteIds.toSet().length == favoriteIds.length &&
          favoriteIds.length <= BoardLimits.maxChoicesInPlace,
      BoardProblem.invalidOptions,
      'favorites repeat or are too many',
    );
    for (final favorite in favoriteIds) {
      final choice = byId(favorite);
      _check(
        choice != null && !choice.opensFolder,
        BoardProblem.invalidOptions,
        'favorite "$favorite" is not a choice that says something',
      );
    }
  }

  static bool isValidId(String id) =>
      id.length <= BoardLimits.maxIdLength && _idPattern.hasMatch(id);

  static void _validatePlace(
    List<BoardChoice> choices,
    Set<String> ids, {
    required int depth,
  }) {
    _check(
      choices.length <= BoardLimits.maxChoicesInPlace,
      BoardProblem.tooMany,
      '${choices.length} choices exceeds ${BoardLimits.maxChoicesInPlace}',
    );
    for (final choice in choices) {
      _validateChoice(choice, ids);
      if (choice.folder case final folder?) {
        _check(
          depth < BoardLimits.maxFolderDepth,
          BoardProblem.folderTooDeep,
          'folder "${choice.id}" is too deep',
        );
        _validatePlace(folder.choices, ids, depth: depth + 1);
      }
    }
  }

  static void _validateChoice(BoardChoice choice, Set<String> ids) {
    final id = choice.id;
    _check(isValidId(id), BoardProblem.invalidId, 'invalid id "$id"');
    _check(
      ids.add(id),
      BoardProblem.duplicateId,
      'id "$id" appears more than once',
    );
    _check(
      choice.words.isNotEmpty,
      BoardProblem.noWords,
      'choice "$id" has no words',
    );
    for (final MapEntry(key: language, value: words) in choice.words.entries) {
      final problem =
          BoardText.labelProblem(words.label) ??
          BoardText.phraseProblem(words.phrase);
      if (problem != null) {
        throw BoardException(
          problem,
          'choice "$id" (${language.code}): ${problem.name}',
        );
      }
      _check(
        words.recording == null || words.recording!.kind == MediaKind.recording,
        BoardProblem.invalidMedia,
        'choice "$id": recording is not a recording',
      );
    }
    switch (choice.picture) {
      case IconPicture(:final iconId):
        _check(
          ChoiceVisualCatalog.iconById(iconId) != null,
          BoardProblem.unknownIcon,
          'choice "$id": unknown icon "$iconId"',
        );
      case SymbolPicture(:final symbol):
        _check(
          BoardText.isOneSymbol(symbol),
          BoardProblem.invalidSymbol,
          'choice "$id": picture is not one character',
        );
      case PhotoPicture(:final photo):
        _check(
          photo.kind == MediaKind.photo,
          BoardProblem.invalidMedia,
          'choice "$id": photo is not a photo',
        );
      case NoPicture():
        break;
    }
    _check(
      ChoiceVisualCatalog.colorById(choice.colorId) != null,
      BoardProblem.unknownColor,
      'choice "$id": unknown color "${choice.colorId}"',
    );
  }

  static void _check(bool isFine, BoardProblem problem, String detail) {
    if (!isFine) throw BoardException(problem, detail);
  }

  @override
  bool operator ==(Object other) =>
      other is Board &&
      other.id == id &&
      other.name == name &&
      other.languages == languages &&
      other.options == options &&
      other.vietnameseSelf == vietnameseSelf &&
      listEquals(other.favoriteIds, favoriteIds) &&
      listEquals(other.quickAnswers, quickAnswers) &&
      listEquals(other.choices, choices);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    languages,
    options,
    vietnameseSelf,
    Object.hashAll(favoriteIds),
    Object.hashAll(quickAnswers),
    Object.hashAll(choices),
  );
}
