import 'dart:io';
import 'dart:typed_data';

import '../domain/board/media_ref.dart';
import '../services/media_store.dart';
import 'app_folder.dart';

/// Keeps photographs and recordings as files named after their content.
class FileMediaStore implements MediaStore {
  FileMediaStore({Future<Directory> Function()? folder})
    : _folder = folder ?? careBridgeFolder;
  final Future<Directory> Function() _folder;

  Future<Directory> get _media async =>
      Directory('${(await _folder()).path}/media');

  /// Where [ref] is kept, for players that need a file. It may not exist.
  Future<File> fileOf(MediaRef ref) async =>
      File('${(await _media).path}/${ref.name}');

  @override
  Future<MediaRef> add(MediaKind kind, Uint8List bytes) async {
    final ref = MediaRef.of(kind, bytes);
    // The same content again replaces a file that may have been damaged.
    await replaceFile(await fileOf(ref), bytes);
    return ref;
  }

  @override
  Future<Uint8List?> read(MediaRef ref) async {
    try {
      final bytes = await (await fileOf(ref)).readAsBytes();
      return ref.matches(bytes) ? bytes : null;
    } on FileSystemException {
      return null;
    }
  }

  @override
  Future<int> totalBytes() async {
    final folder = await _media;
    if (!await folder.exists()) return 0;
    var total = 0;
    await for (final entry in folder.list()) {
      if (entry is File) total += await entry.length();
    }
    return total;
  }

  @override
  Future<void> keepOnly(Set<MediaRef> used, {DateTime? olderThan}) async {
    final folder = await _media;
    if (!await folder.exists()) return;
    final names = {for (final ref in used) ref.name};
    await for (final entry in folder.list()) {
      if (entry is! File || names.contains(entry.uri.pathSegments.last)) {
        continue;
      }
      if (olderThan == null ||
          (await entry.lastModified()).isBefore(olderThan)) {
        await entry.delete();
      }
    }
  }
}
