import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// The app-private folder holding boards, earlier versions, photographs, and
/// recordings. `ios/Runner/AppDelegate.swift` refers to it by this name to
/// keep it out of cloud backups; on Android nothing at all goes into one.
Future<Directory> careBridgeFolder() async {
  final support = await getApplicationSupportDirectory();
  return Directory('${support.path}/carebridge');
}

/// Replaces [file] with [bytes], or leaves it exactly as it was if anything
/// goes wrong: the new content is written completely beside it first.
/// [onceWritten] is called in between, and is one of the things that can.
Future<void> replaceFile(
  File file,
  List<int> bytes, {
  Future<void> Function()? onceWritten,
}) async {
  await file.parent.create(recursive: true);
  final draft = File('${file.path}.new');
  await draft.writeAsBytes(bytes, flush: true);
  await onceWritten?.call();
  await draft.rename(file.path);
}
