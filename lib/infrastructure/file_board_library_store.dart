import 'dart:convert';
import 'dart:io';

import '../domain/board/board_json.dart';
import '../domain/board/board_library.dart';
import '../domain/board/board_problem.dart';
import '../domain/board/media_ref.dart';
import '../domain/strict_json.dart';
import '../services/board_library_store.dart';
import 'app_folder.dart';

/// Keeps the boards as one JSON file, replaced whole at every save, with
/// earlier versions as separate files beside it.
class FileBoardLibraryStore implements BoardLibraryStore {
  FileBoardLibraryStore({
    Future<Directory> Function()? folder,
    this.earlierBoard,
    this.eraseEarlierBoard,
  }) : _folder = folder ?? careBridgeFolder;

  final Future<Directory> Function() _folder;

  /// Reads the board an earlier CareBridge saved elsewhere, used until
  /// something is saved here. It is only read: the earlier board stays where
  /// it was. Null, or a null result, when there is none.
  final Future<BoardLibrary?> Function()? earlierBoard;

  /// Deletes that board, which would come back once nothing is saved here.
  final Future<void> Function()? eraseEarlierBoard;

  static const format = 'carebridge.boards';

  /// The version of the saved file, separate from the backup file's.
  static const schemaVersion = 1;
  static const maxVersions = BoardLibraryStore.maxVersions;

  static const _fileName = 'boards.json';
  static const _unreadableFileName = 'boards-unreadable.json';

  /// A number that says which was kept after which, then when and why. The
  /// clock alone would not do: it may be set back between two versions.
  static final _versionName = RegExp(r'^(\d{8})-(\d{8}T\d{9})-([a-z]+)\.json$');

  Future<File> _file(String name) async =>
      File('${(await _folder()).path}/$name');

  Future<Directory> get _versionsFolder async =>
      Directory('${(await _folder()).path}/versions');

  static List<int> encode(BoardLibrary library) => utf8.encode(
    jsonEncode({
      'format': format,
      'schemaVersion': schemaVersion,
      'library': BoardJson.encodeLibrary(library),
    }),
  );

  /// Throws [BoardException] unless [bytes] are a valid saved library.
  static BoardLibrary decode(List<int> bytes) {
    try {
      final object = StrictJsonObject(jsonDecode(utf8.decode(bytes)), 'boards');
      if (object.read<String>('format') != format ||
          object.read<int>('schemaVersion') != schemaVersion) {
        throw const FormatException('unknown format or version');
      }
      final library = BoardJson.decodeLibrary(object.raw('library'));
      object.finish();
      return library;
    } on FormatException catch (error) {
      throw BoardException(BoardProblem.invalidFormat, error.message);
    }
  }

  @override
  Future<SavedLibrary> load() async {
    final file = await _file(_fileName);
    if (!await file.exists()) return SavedLibrary(await earlierBoard?.call());
    try {
      return SavedLibrary(decode(await file.readAsBytes()));
    } on Exception {
      // Falls through to the newest thing that can be read.
    }
    if ((await versions()).firstOrNull case final version?) {
      return SavedLibrary(version.library, LibraryCondition.recovered);
    }
    try {
      if (await earlierBoard?.call() case final library?) {
        return SavedLibrary(library, LibraryCondition.recovered);
      }
    } on Exception {
      // The earlier board is no better.
    }
    return const SavedLibrary(null, LibraryCondition.unreadable);
  }

  @override
  Future<void> save(
    BoardLibrary library, {
    Future<void> Function()? alongside,
  }) async {
    library.validate();
    final file = await _file(_fileName);
    await _keepUnreadable(file);
    await replaceFile(file, encode(library), onceWritten: alongside);
  }

  /// Saved boards that could not be read may still be recoverable by hand,
  /// so the first save after that puts a copy aside. They stay in place until
  /// the new ones are written: were they gone after a save that failed, it
  /// would look as if nothing had ever been saved.
  Future<void> _keepUnreadable(File file) async {
    if (!await file.exists()) return;
    try {
      decode(await file.readAsBytes());
    } on Exception {
      await file.copy((await _file(_unreadableFileName)).path);
    }
  }

  @override
  Future<List<LibraryVersion>> versions() async {
    final folder = await _versionsFolder;
    if (!await folder.exists()) return const [];
    final versions = <LibraryVersion>[];
    await for (final entry in folder.list()) {
      final version = entry is File ? await _readVersion(entry) : null;
      if (version != null) versions.add(version);
    }
    versions.sort((a, b) => b.id.compareTo(a.id));
    return versions;
  }

  static Future<LibraryVersion?> _readVersion(File file) async {
    final name = file.uri.pathSegments.last;
    final match = _versionName.firstMatch(name);
    if (match == null) return null;
    final reason = VersionReason.values
        .where((reason) => reason.id == match[3])
        .firstOrNull;
    if (reason == null) return null;
    try {
      return LibraryVersion(
        id: name,
        savedAt: _parseTime(match[2]!),
        reason: reason,
        library: decode(await file.readAsBytes()),
      );
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> keepVersion(
    BoardLibrary library, {
    required VersionReason reason,
    required DateTime at,
  }) async {
    library.validate();
    final folder = await _versionsFolder;
    final before = await _versionNames(folder);
    final last = before.isEmpty
        ? 0
        : int.parse(_versionName.firstMatch(before.last)![1]!);
    final number = '${last + 1}'.padLeft(8, '0');
    await replaceFile(
      File('${folder.path}/$number-${_formatTime(at)}-${reason.id}.json'),
      encode(library),
    );
    for (final name in before.reversed.skip(maxVersions - 1)) {
      await File('${folder.path}/$name').delete();
    }
  }

  /// Oldest first, also those that cannot be read any more.
  static Future<List<String>> _versionNames(Directory folder) async => [
    if (await folder.exists())
      await for (final entry in folder.list())
        if (entry is File && _versionName.hasMatch(entry.uri.pathSegments.last))
          entry.uri.pathSegments.last,
  ]..sort();

  /// Looks for names instead of reading boards, so whatever may still be
  /// recovered by hand keeps its photographs and recordings.
  @override
  Future<Set<MediaRef>> mediaInUse() async {
    final versions = await _versionsFolder;
    final files = [
      for (final name in [_fileName, _unreadableFileName]) await _file(name),
      if (await versions.exists())
        await for (final entry in versions.list())
          if (entry is File) entry,
    ];
    return {
      for (final file in files)
        if (await file.exists())
          ...MediaRef.mentionedIn(latin1.decode(await file.readAsBytes())),
    };
  }

  @override
  Future<void> erase() async {
    await eraseEarlierBoard?.call();
    for (final name in [_fileName, '$_fileName.new', _unreadableFileName]) {
      final file = await _file(name);
      if (await file.exists()) await file.delete();
    }
    final folder = await _versionsFolder;
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  /// UTC with milliseconds, without characters a file system refuses.
  static String _formatTime(DateTime time) => time
      .toUtc()
      .toIso8601String()
      .replaceAll(RegExp(r'[-:.Z]'), '')
      .padRight(18, '0')
      .substring(0, 18);

  static DateTime _parseTime(String text) => DateTime.utc(
    int.parse(text.substring(0, 4)),
    int.parse(text.substring(4, 6)),
    int.parse(text.substring(6, 8)),
    int.parse(text.substring(9, 11)),
    int.parse(text.substring(11, 13)),
    int.parse(text.substring(13, 15)),
    int.parse(text.substring(15, 18)),
  );
}
