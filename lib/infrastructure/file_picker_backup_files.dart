import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import '../domain/backup/backup_format.dart';
import '../services/backup_files.dart';

/// Saves and opens backups with the platform's own document dialogs (the
/// Storage Access Framework on Android, the document picker on iOS). Needs
/// no storage or network permission: the caregiver picks each location.
class FilePickerBackupFiles implements BackupFiles {
  const FilePickerBackupFiles();

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
  }) async {
    // The complete file is handed to the platform in one call, which writes
    // it to the chosen location.
    final saved = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: BackupFormat.mediaType,
      dialogTitle: 'Save CareBridge backup',
    );
    return saved != null;
  }

  @override
  Future<Uint8List?> open({required int maxBytes}) async {
    try {
      // Any file: before Android 10, asking for certain kinds would leave out
      // the JSON files of earlier versions. The import says when a chosen
      // file is no backup.
      final file = await FilePicker.pickFile(
        dialogTitle: 'Choose a CareBridge backup',
      );
      if (file == null) return null;
      final known = file.lengthSync();
      if (known != null && known > maxBytes) {
        throw const FileTooLargeException();
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in file.readAsByteStream()) {
        bytes.add(chunk);
        if (bytes.length > maxBytes) throw const FileTooLargeException();
      }
      return bytes.takeBytes();
    } finally {
      // Some platforms copy the chosen file into the app's cache first.
      try {
        await FilePicker.clearTemporaryFiles();
      } catch (_) {}
    }
  }
}
