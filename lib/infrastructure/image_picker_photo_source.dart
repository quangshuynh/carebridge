import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:path_provider/path_provider.dart';

import '../services/photo_source.dart';
import 'photo_encoder.dart';

/// Opens the device's own camera app or photo picker. So CareBridge needs no
/// camera or storage permission on Android, and sees only what is picked.
class ImagePickerPhotoSource implements PhotoSource {
  ImagePickerPhotoSource({
    ImagePicker? picker,
    Future<Directory> Function()? temporaryFolder,
  }) : _picker = picker ?? ImagePicker(),
       _temporaryFolder = temporaryFolder ?? _pickerFolder;

  final ImagePicker _picker;
  final Future<Directory> Function() _temporaryFolder;

  /// Where the plugin puts the copies it makes: the cache on Android, and on
  /// iOS the `tmp` folder, which is not the one path_provider answers with.
  static Future<Directory> _pickerFolder() async =>
      Platform.isIOS ? Directory.systemTemp : await getTemporaryDirectory();

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    await _forgetLost();
    // Android before version 16 would open a file browser instead.
    if (ImagePickerPlatform.instance case final ImagePickerAndroid android) {
      android.useAndroidPhotoPicker = true;
    }
    final picked = await _picker.pickImage(
      source: switch (origin) {
        PhotoOrigin.camera => ImageSource.camera,
        PhotoOrigin.library => ImageSource.gallery,
      },
      // Where and when is not kept anyway, and asking for it would need
      // access to the whole photo library on iOS.
      requestFullMetadata: false,
    );
    if (picked == null) return null;
    final copy = File(picked.path);
    try {
      return await encodePhoto(await copy.readAsBytes());
    } finally {
      await _forget(copy);
    }
  }

  /// Android may close CareBridge to make room for the camera. The photograph
  /// then stays in the cache, although nobody is waiting for it any more.
  Future<void> _forgetLost() async {
    try {
      final lost = await _picker.retrieveLostData();
      for (final file in lost.files ?? const <XFile>[]) {
        await _forget(File(file.path));
      }
    } catch (_) {
      // Other platforms have nothing to look for.
    }
  }

  /// Deletes the plugin's copy, a private photograph with the place it was
  /// taken still in it. A file outside the plugin's folder may be the
  /// caregiver's only original, so it is left alone.
  Future<void> _forget(File copy) async {
    try {
      final file = File(await copy.resolveSymbolicLinks());
      final root = await (await _temporaryFolder()).resolveSymbolicLinks();
      if (!file.path.startsWith('$root${Platform.pathSeparator}')) return;
      await file.delete();
      // On Android a copy from the photo library has a folder of its own.
      if (file.parent.path != root) await file.parent.delete();
    } catch (_) {
      // The system empties the folder itself when it needs the space.
    }
  }
}
