import 'dart:typed_data';

import 'package:carebridge/infrastructure/file_picker_backup_files.dart';
import 'package:carebridge/services/backup_files.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';

/// A chosen file, which arrives in [chunks].
final class _File extends PlatformFile {
  _File(this.chunks, {this.knownLength});
  final List<List<int>> chunks;
  final int? knownLength;

  @override
  String get name => 'carebridge-backup-2026-01-02.json';
  @override
  Uri get uri => Uri.parse('content://documents/1');
  @override
  int? lengthSync() => knownLength;
  @override
  Stream<Uint8List> readAsByteStream() =>
      Stream.fromIterable(chunks.map(Uint8List.fromList));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  PlatformFile? file;
  Object? error;
  FileType? type;
  int clearCount = 0;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async {
    this.type = type;
    if (error != null) throw error!;
    return file;
  }

  @override
  Future<void> clearTemporaryFiles() async => clearCount++;
}

void main() {
  const files = FilePickerBackupFiles();
  late _Picker picker;

  setUp(() {
    final original = FilePickerPlatform.instance;
    addTearDown(() => FilePickerPlatform.instance = original);
    FilePickerPlatform.instance = picker = _Picker();
  });

  // Android 7 to 9 do not know what a JSON file is. Asked for ZIP and JSON
  // files, they would not let a backup of an earlier CareBridge be chosen.
  test('lets any file be chosen', () async {
    picker.file = _File([
      [1, 2],
      [3],
    ]);
    expect(await files.open(maxBytes: 3), [1, 2, 3]);
    expect(picker.type, FileType.any);
  });

  test('gives nothing when no file is chosen', () async {
    expect(await files.open(maxBytes: 3), isNull);
  });

  for (final knownLength in [4, null]) {
    test('refuses a file that is too large, '
        '${knownLength == null ? 'known only from reading it' : 'unread'}', () {
      picker.file = _File([
        [1, 2],
        [3, 4],
      ], knownLength: knownLength);
      expect(files.open(maxBytes: 3), throwsA(isA<FileTooLargeException>()));
    });
  }

  test('leaves no copy of the file behind, whatever happens', () async {
    await files.open(maxBytes: 3);
    picker.file = _File([
      [1, 2, 3, 4],
    ]);
    await expectLater(files.open(maxBytes: 3), throwsA(isA<Exception>()));
    picker.error = StateError('no permission');
    await expectLater(files.open(maxBytes: 3), throwsStateError);
    expect(picker.clearCount, 3);
  });
}
