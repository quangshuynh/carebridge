import 'dart:async';
import 'dart:typed_data';

import 'package:carebridge/services/photo_source.dart';

class FakePhotoSource implements PhotoSource {
  FakePhotoSource([this.photo]);

  /// What is taken or picked. Null when the caregiver changes their mind.
  Uint8List? photo;
  Object? error;

  /// While set, the photograph is being taken and prepared until it is
  /// completed.
  Completer<void>? pendingPick;
  final origins = <PhotoOrigin>[];

  @override
  Future<Uint8List?> pick(PhotoOrigin origin) async {
    origins.add(origin);
    await pendingPick?.future;
    if (error != null) throw error!;
    return photo;
  }
}
