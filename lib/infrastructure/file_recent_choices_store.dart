import 'dart:convert';
import 'dart:io';

import '../domain/board/board_text.dart';
import '../services/recent_choices_store.dart';
import 'app_folder.dart';

/// Keeps the recent choices of every board in one small file of ids, apart
/// from the boards so it is never part of a backup or an earlier version.
class FileRecentChoicesStore implements RecentChoicesStore {
  FileRecentChoicesStore({Future<Directory> Function()? folder})
    : _folder = folder ?? careBridgeFolder;
  final Future<Directory> Function() _folder;

  /// Saves one after another, so none writes over what another just saved.
  Future<void> _lastSave = Future.value();

  Future<File> get _file async => File('${(await _folder()).path}/recent.json');

  /// What cannot be read is as good as nothing: these are only shortcuts.
  Future<Map<String, List<String>>> _read() async {
    try {
      final json = jsonDecode(await (await _file).readAsString());
      return {
        for (final MapEntry(key: boardId, value: ids)
            in (json as Map<String, Object?>).entries)
          boardId: [
            for (final id in ids! as List<Object?>)
              if (id is String && id.length <= BoardLimits.maxIdLength) id,
          ],
      };
    } on Object {
      return {};
    }
  }

  @override
  Future<List<String>> load(String boardId) async =>
      (await _read())[boardId] ?? const [];

  @override
  Future<void> save(String boardId, List<String> choiceIds) =>
      _afterLastSave(() async {
        final all = await _read();
        choiceIds.isEmpty ? all.remove(boardId) : all[boardId] = choiceIds;
        await replaceFile(await _file, utf8.encode(jsonEncode(all)));
      });

  @override
  Future<void> erase() => _afterLastSave(() async {
    final file = await _file;
    // The second is left when CareBridge was closed in the middle of a save.
    for (final file in [file, File('${file.path}.new')]) {
      if (await file.exists()) await file.delete();
    }
  });

  Future<void> _afterLastSave(Future<void> Function() action) {
    final next = _lastSave.then((_) => action());
    _lastSave = next.catchError((_) {});
    return next;
  }
}
