import '../strict_json.dart';
import 'board.dart';
import 'board_choice.dart';
import 'board_language.dart';
import 'board_library.dart';
import 'board_problem.dart';
import 'board_text.dart';
import 'media_ref.dart';
import 'vietnamese_self.dart';

/// Boards as JSON data in a fixed field order, shared by the saved boards
/// and by backups. Decoding is strict: unknown or missing fields, and any
/// board that breaks a rule, are a [BoardException].
abstract final class BoardJson {
  static Map<String, Object> encodeLibrary(BoardLibrary library) => {
    'active': library.activeId,
    'boards': [for (final board in library.boards) encodeBoard(board)],
  };

  static BoardLibrary decodeLibrary(Object? json) => _reading(() {
    final object = StrictJsonObject(json, 'library');
    final library = BoardLibrary(
      activeId: object.read<String>('active'),
      boards: _list(
        object.read<List<Object?>>('boards'),
        BoardLimits.maxBoards,
        BoardProblem.tooManyBoards,
        _decodeBoard,
      ),
    );
    object.finish();
    return library..validate();
  });

  static Map<String, Object> encodeBoard(Board board) => {
    'id': board.id,
    'name': board.name,
    'languages': {
      'shown': [for (final language in board.languages.shown) language.code],
      'spoken': [for (final language in board.languages.spoken) language.code],
      'vietnameseSelf': board.vietnameseSelf.id,
    },
    'layout': {
      'perPage': board.options.choicesPerPage ?? 'all',
      'keepPlaces': board.options.keepsPlaces,
      'favorites': board.options.showsFavorites,
      'recent': board.options.showsRecent,
      'clear': board.options.showsClear,
    },
    'favorites': [...board.favoriteIds],
    'quickAnswers': [
      for (final choice in board.quickAnswers) _encodeChoice(choice),
    ],
    'choices': [for (final choice in board.choices) _encodeChoice(choice)],
  };

  static Board decodeBoard(Object? json) =>
      _reading(() => _decodeBoard(json)..validate());

  static Board _decodeBoard(Object? json) {
    final object = StrictJsonObject(json, 'board');
    final languages = object.object('languages');
    final layout = object.object('layout');
    final self = VietnameseSelf.byId(languages.read<String>('vietnameseSelf'));
    if (self == null) throw const FormatException('unknown "vietnameseSelf"');
    final board = Board(
      id: object.read<String>('id'),
      name: object.read<String>('name'),
      languages: BoardLanguages(
        shown: _languages(languages.read<List<Object?>>('shown')),
        spoken: _languages(languages.read<List<Object?>>('spoken')),
      ),
      vietnameseSelf: self,
      options: BoardOptions(
        choicesPerPage: switch (layout.raw('perPage')) {
          'all' => null,
          final int perPage => perPage,
          _ => throw const FormatException('"perPage" must be a number'),
        },
        keepsPlaces: layout.read<bool>('keepPlaces'),
        showsFavorites: layout.read<bool>('favorites'),
        showsRecent: layout.read<bool>('recent'),
        showsClear: layout.read<bool>('clear'),
      ),
      favoriteIds: _list(
        object.read<List<Object?>>('favorites'),
        BoardLimits.maxChoicesInPlace,
        BoardProblem.invalidOptions,
        (id) => id is String
            ? id
            : throw const FormatException('a favorite must be text'),
      ),
      quickAnswers: _list(
        object.read<List<Object?>>('quickAnswers'),
        BoardLimits.maxQuickAnswers,
        BoardProblem.tooManyQuickAnswers,
        (choice) => _decodeChoice(choice, depth: 0),
      ),
      choices: _choices(object.read<List<Object?>>('choices'), depth: 0),
    );
    languages.finish();
    layout.finish();
    object.finish();
    return board;
  }

  static Map<String, Object> _encodeChoice(BoardChoice choice) => {
    'id': choice.id,
    'words': {
      for (final language in BoardLanguage.values)
        if (choice.words[language] case final words?)
          language.code: {
            'label': words.label,
            'phrase': words.phrase,
            'recording': ?words.recording?.name,
          },
    },
    'picture': switch (choice.picture) {
      IconPicture(:final iconId) => {'icon': iconId},
      SymbolPicture(:final symbol) => {'symbol': symbol},
      PhotoPicture(:final photo, :final showsWhole) => {
        'photo': photo.name,
        'whole': showsWhole,
      },
      NoPicture() => const <String, Object>{},
    },
    'color': choice.colorId,
    'visible': choice.isVisible,
    if (choice.folder case final folder?)
      'folder': {
        'says': folder.saysPhrase,
        'choices': [for (final inside in folder.choices) _encodeChoice(inside)],
      },
  };

  static List<BoardChoice> _choices(List<Object?> json, {required int depth}) {
    // Checked while reading, so data nested without end is refused early.
    if (depth > BoardLimits.maxFolderDepth) {
      throw const BoardException(
        BoardProblem.folderTooDeep,
        'folders are nested too deep',
      );
    }
    return _list(
      json,
      BoardLimits.maxChoicesInPlace,
      BoardProblem.tooMany,
      (choice) => _decodeChoice(choice, depth: depth),
    );
  }

  static BoardChoice _decodeChoice(Object? json, {required int depth}) {
    final object = StrictJsonObject(json, 'choice');
    final words = object.object('words');
    final decodedWords = <BoardLanguage, ChoiceWords>{};
    for (final language in BoardLanguage.values) {
      if (!words.has(language.code)) continue;
      final entry = words.object(language.code);
      decodedWords[language] = ChoiceWords(
        label: entry.read<String>('label'),
        phrase: entry.read<String>('phrase'),
        recording: _media(
          entry.readOptional<String>('recording'),
          MediaKind.recording,
        ),
      );
      entry.finish();
    }
    words.finish();
    final folderJson = object.has('folder') ? object.object('folder') : null;
    final choice = BoardChoice(
      id: object.read<String>('id'),
      words: Map.unmodifiable(decodedWords),
      picture: _decodePicture(object.object('picture')),
      colorId: object.read<String>('color'),
      isVisible: object.read<bool>('visible'),
      folder: folderJson == null
          ? null
          : ChoiceFolder(
              saysPhrase: folderJson.read<bool>('says'),
              choices: _choices(
                folderJson.read<List<Object?>>('choices'),
                depth: depth + 1,
              ),
            ),
    );
    folderJson?.finish();
    object.finish();
    return choice;
  }

  static ChoicePicture _decodePicture(StrictJsonObject object) {
    final ChoicePicture picture;
    if (object.has('icon')) {
      picture = IconPicture(object.read<String>('icon'));
    } else if (object.has('symbol')) {
      picture = SymbolPicture(object.read<String>('symbol'));
    } else if (object.has('photo')) {
      picture = PhotoPicture(
        _media(object.read<String>('photo'), MediaKind.photo)!,
        showsWhole: object.read<bool>('whole'),
      );
    } else {
      picture = const NoPicture();
    }
    object.finish();
    return picture;
  }

  static MediaRef? _media(String? name, MediaKind kind) {
    if (name == null) return null;
    final ref = MediaRef.parse(name);
    if (ref == null || ref.kind != kind) {
      throw BoardException(BoardProblem.invalidMedia, 'invalid file "$name"');
    }
    return ref;
  }

  static List<BoardLanguage> _languages(List<Object?> codes) => _list(
    codes,
    BoardLanguage.values.length,
    BoardProblem.invalidOptions,
    (code) =>
        (code is String ? BoardLanguage.byCode(code) : null) ??
        (throw const FormatException('a language is not known')),
  );

  static List<T> _list<T>(
    List<Object?> json,
    int maxLength,
    BoardProblem tooLong,
    T Function(Object? item) decode,
  ) {
    if (json.length > maxLength) {
      throw BoardException(tooLong, '${json.length} exceeds $maxLength');
    }
    return List.unmodifiable([for (final item in json) decode(item)]);
  }

  static T _reading<T>(T Function() read) {
    try {
      return read();
    } on FormatException catch (error) {
      throw BoardException(BoardProblem.invalidFormat, error.message);
    }
  }
}
