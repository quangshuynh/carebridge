import 'dart:async';
import 'dart:convert';

import 'package:carebridge/domain/board/board_json.dart';
import 'package:carebridge/domain/board/board_library.dart';
import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/services/board_library_store.dart';

/// Keeps the saved text itself, so a test reads back what a restart would.
class FakeBoardLibraryStore implements BoardLibraryStore {
  FakeBoardLibraryStore([BoardLibrary? library])
    : savedText = library == null ? null : _encode(library);

  String? savedText;
  LibraryCondition condition = LibraryCondition.fine;
  final kept = <LibraryVersion>[];
  int saveCount = 0;
  Object? loadError;
  Object? saveError;

  /// Fails after everything else is saved, as the very last step.
  Object? replaceError;
  Object? keepError;
  Object? mediaError;
  Object? eraseError;

  /// While set, loading, or saving and erasing, waits for it.
  Completer<void>? pendingLoad;
  Completer<void>? pendingSave;

  static String _encode(BoardLibrary library) =>
      jsonEncode(BoardJson.encodeLibrary(library));

  BoardLibrary? get saved => savedText == null
      ? null
      : BoardJson.decodeLibrary(jsonDecode(savedText!));

  @override
  Future<SavedLibrary> load() async {
    await pendingLoad?.future;
    if (loadError != null) throw loadError!;
    return SavedLibrary(saved, condition);
  }

  @override
  Future<void> save(
    BoardLibrary library, {
    Future<void> Function()? alongside,
  }) async {
    await pendingSave?.future;
    if (saveError != null) throw saveError!;
    await alongside?.call();
    if (replaceError != null) throw replaceError!;
    saveCount++;
    savedText = _encode(library);
  }

  @override
  Future<List<LibraryVersion>> versions() async => kept.reversed.toList();

  @override
  Future<void> keepVersion(
    BoardLibrary library, {
    required VersionReason reason,
    required DateTime at,
  }) async {
    if (keepError != null) throw keepError!;
    kept.add(
      LibraryVersion(
        id: 'version-${kept.length + 1}',
        savedAt: at,
        reason: reason,
        library: library,
      ),
    );
  }

  @override
  Future<Set<MediaRef>> mediaInUse() async {
    if (mediaError != null) throw mediaError!;
    return {
      ...?saved?.media,
      for (final version in kept) ...version.library.media,
    };
  }

  @override
  Future<void> erase() async {
    await pendingSave?.future;
    if (eraseError != null) throw eraseError!;
    savedText = null;
    kept.clear();
  }
}
