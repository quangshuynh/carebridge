import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A real folder for the test, deleted afterwards.
Future<Directory> temporaryFolder() async {
  final folder = await Directory.systemTemp.createTemp('carebridge-test-');
  addTearDown(() => _delete(folder));
  return folder;
}

/// Tries again when something else, such as a virus scanner, still has a file
/// open. Windows then refuses to delete it.
Future<void> _delete(Directory folder, {int attempts = 10}) async {
  if (!await folder.exists()) return;
  try {
    await folder.delete(recursive: true);
  } on FileSystemException {
    if (attempts == 1) rethrow;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await _delete(folder, attempts: attempts - 1);
  }
}
