import 'dart:typed_data';

enum PhotoOrigin { camera, library }

/// Where a familiar photograph comes from: the system's own camera or photo
/// picker, opened by the caregiver.
abstract interface class PhotoSource {
  /// The photograph the caregiver takes or picks, upright, small enough to
  /// keep, and without where or when it was taken. Null when they cancel;
  /// throws when it cannot be read.
  Future<Uint8List?> pick(PhotoOrigin origin);
}
