import 'package:flutter/services.dart';

import '../../../domain/board/media_ref.dart';
import '../../../services/media_store.dart';
import '../../../services/photo_source.dart';

/// How asking for a photograph ended.
enum PhotoEnd {
  kept,
  cancelled,

  /// The camera may not be used.
  notAllowed,

  /// It could not be taken or read.
  failed,

  /// The device could not keep it.
  notStored,
}

/// How it ended, and the photograph if there is one.
typedef PhotoResult = ({PhotoEnd end, MediaRef? photo});

/// Lets the caregiver take or pick a photograph, and keeps it on the device.
Future<PhotoResult> askForPhoto(
  PhotoOrigin origin, {
  required PhotoSource photos,
  required MediaStore media,
}) async {
  final Uint8List? bytes;
  try {
    bytes = await photos.pick(origin);
  } on PlatformException catch (error) {
    return (
      end: error.code.startsWith('camera_access')
          ? PhotoEnd.notAllowed
          : PhotoEnd.failed,
      photo: null,
    );
  } catch (_) {
    return (end: PhotoEnd.failed, photo: null);
  }
  if (bytes == null) return (end: PhotoEnd.cancelled, photo: null);
  try {
    return (end: PhotoEnd.kept, photo: await media.add(MediaKind.photo, bytes));
  } catch (_) {
    return (end: PhotoEnd.notStored, photo: null);
  }
}
