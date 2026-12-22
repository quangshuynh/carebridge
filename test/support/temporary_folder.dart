import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A real folder for the test, deleted afterwards.
Future<Directory> temporaryFolder() async {
  final folder = await Directory.systemTemp.createTemp('carebridge-test-');
  addTearDown(() async {
    if (await folder.exists()) await folder.delete(recursive: true);
  });
  return folder;
}
