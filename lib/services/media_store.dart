import 'dart:typed_data';

import '../domain/board/media_ref.dart';

/// Where photographs and recordings are kept, on this device only.
abstract interface class MediaStore {
  /// Keeps [bytes] and returns the name to find them by.
  Future<MediaRef> add(MediaKind kind, Uint8List bytes);

  /// The file's content, or null when it is missing or damaged.
  Future<Uint8List?> read(MediaRef ref);

  /// The space every kept file takes.
  Future<int> totalBytes();

  /// Deletes every file that is not in [used]. With [olderThan], those added
  /// since then stay as well, because a board may be about to use them.
  Future<void> keepOnly(Set<MediaRef> used, {DateTime? olderThan});
}
