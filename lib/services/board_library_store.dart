import 'package:flutter/foundation.dart';

import '../domain/board/board_library.dart';
import '../domain/board/media_ref.dart';

/// How the saved boards were found when CareBridge opened.
enum LibraryCondition {
  /// They were read, or nothing has been saved yet.
  fine,

  /// They were damaged, so the newest earlier version that could be read is
  /// used instead.
  recovered,

  /// They exist, but neither they nor an earlier version could be read.
  unreadable,
}

@immutable
class SavedLibrary {
  const SavedLibrary(this.library, [this.condition = LibraryCondition.fine]);

  /// Null when there is nothing to show but the original choices.
  final BoardLibrary? library;
  final LibraryCondition condition;
}

/// What a kept version is from before. [id] is part of its file name.
enum VersionReason {
  changes('changes'),
  import('import'),
  restore('restore'),
  reset('reset');

  const VersionReason(this.id);
  final String id;
}

/// The boards as they were at one time, kept so a caregiver can go back.
@immutable
class LibraryVersion {
  const LibraryVersion({
    required this.id,
    required this.savedAt,
    required this.reason,
    required this.library,
  });
  final String id;
  final DateTime savedAt;
  final VersionReason reason;
  final BoardLibrary library;
}

/// Where the caregiver's boards, and earlier versions of them, are kept.
abstract interface class BoardLibraryStore {
  /// The most earlier versions kept.
  static const maxVersions = 20;

  Future<SavedLibrary> load();

  /// Replaces the saved boards with [library] or, when it throws, leaves
  /// them exactly as they were.
  ///
  /// [alongside] saves what has to change together with the boards. It is
  /// called when everything is written and only taking the place of the saved
  /// boards is left to do; when it throws, they stay.
  Future<void> save(BoardLibrary library, {Future<void> Function()? alongside});

  /// Every earlier version that can still be read, newest first.
  Future<List<LibraryVersion>> versions();

  /// Keeps [library] as the newest earlier version, whatever the clock says
  /// now or said before, letting go of the oldest ones.
  Future<void> keepVersion(
    BoardLibrary library, {
    required VersionReason reason,
    required DateTime at,
  });

  /// Every photograph and recording that the saved boards or an earlier
  /// version name, also those that cannot be read. Throws when it cannot
  /// tell.
  Future<Set<MediaRef>> mediaInUse();

  /// Deletes the boards and every earlier version.
  Future<void> erase();
}
