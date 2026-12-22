import 'dart:typed_data';

import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/services/media_store.dart';

/// Photographs and recordings in memory.
class FakeMediaStore implements MediaStore {
  FakeMediaStore([List<(MediaKind, Uint8List)> files = const []]) {
    for (final (kind, bytes) in files) {
      this.files[MediaRef.of(kind, bytes)] = bytes;
    }
  }
  final Map<MediaRef, Uint8List> files = {};
  Object? addError;

  @override
  Future<MediaRef> add(MediaKind kind, Uint8List bytes) async {
    if (addError != null) throw addError!;
    final ref = MediaRef.of(kind, bytes);
    files[ref] = bytes;
    return ref;
  }

  @override
  Future<Uint8List?> read(MediaRef ref) async => files[ref];

  @override
  Future<int> totalBytes() async =>
      files.values.fold<int>(0, (total, bytes) => total + bytes.length);

  @override
  Future<void> keepOnly(Set<MediaRef> used, {DateTime? olderThan}) async =>
      files.removeWhere((ref, _) => !used.contains(ref));
}
