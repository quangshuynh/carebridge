import 'dart:io';

import 'package:carebridge/infrastructure/image_picker_photo_source.dart';
import 'package:carebridge/services/photo_source.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import '../support/temporary_folder.dart';

/// Behaves like the plugin, which answers with the path of a file.
class _FakePicker implements ImagePicker {
  File? picked;
  Object? failure;

  /// Taken while CareBridge was closed. Null on platforms that never do that.
  List<File>? lost = [];

  final requests = <String>[];

  @override
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    bool requestFullMetadata = true,
  }) async {
    requests.add(
      [
        source.name,
        if (requestFullMetadata) 'with metadata',
        // The plugin would save another copy, which nobody deletes.
        if ((maxWidth ?? maxHeight ?? imageQuality) != null) 'changed',
      ].join(' '),
    );
    if (failure case final failure?) throw failure;
    return picked == null ? null : XFile(picked!.path);
  }

  @override
  Future<LostDataResponse> retrieveLostData() async {
    final lost = this.lost;
    if (lost == null) throw UnimplementedError();
    this.lost = [];
    if (lost.isEmpty) return LostDataResponse.empty();
    return LostDataResponse(
      type: RetrieveType.image,
      files: [for (final file in lost) XFile(file.path)],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakePicker picker;
  late Directory device;
  late Directory cache;
  late ImagePickerPhotoSource source;
  setUp(() async {
    picker = _FakePicker();
    device = await temporaryFolder();
    cache = await Directory('${device.path}/cache').create();
    source = ImagePickerPhotoSource(
      picker: picker,
      temporaryFolder: () async => cache,
    );
  });

  Future<File> save(String name, [List<int>? bytes]) async {
    final file = await File('${device.path}/$name').create(recursive: true);
    return file.writeAsBytes(bytes ?? _photograph);
  }

  test('opens the system camera or photo library, and asks no more', () async {
    await source.pick(PhotoOrigin.camera);
    await source.pick(PhotoOrigin.library);
    expect(picker.requests, ['camera', 'gallery']);
  });

  test('older Android versions show photographs too, not a list of '
      'files', () async {
    final before = ImagePickerPlatform.instance;
    addTearDown(() => ImagePickerPlatform.instance = before);
    final android = ImagePickerAndroid();
    ImagePickerPlatform.instance = android;
    await source.pick(PhotoOrigin.library);
    expect(android.useAndroidPhotoPicker, isTrue);
  });

  test('cancelling gives no photograph', () async {
    expect(await source.pick(PhotoOrigin.library), isNull);
  });

  test('hands over a photograph ready to keep, and deletes the copy', () async {
    final other = await save('cache/something else.jpg');
    final copy = picker.picked = await save('cache/12ab.jpg');

    final photo = img.decodeJpg((await source.pick(PhotoOrigin.camera))!)!;

    expect((photo.width, photo.height), (768, 384));
    expect(await copy.exists(), isFalse);
    expect(await other.exists(), isTrue);
  });

  test('a copy in a folder of its own is deleted with the folder', () async {
    final copy = picker.picked = await save('cache/12ab/Ngoại ở biển.jpg');
    expect(await source.pick(PhotoOrigin.library), isNotNull);
    expect(await copy.parent.exists(), isFalse);
    expect(await cache.exists(), isTrue);
  });

  test('a folder with something else in it is kept', () async {
    final copy = picker.picked = await save('cache/shared/photo.jpg');
    final other = await save('cache/shared/other.jpg');
    expect(await source.pick(PhotoOrigin.library), isNotNull);
    expect(await copy.exists(), isFalse);
    expect(await other.exists(), isTrue);
  });

  test('a copy that cannot be read as a picture is deleted too', () async {
    final copy = picker.picked = await save('cache/12ab/photo.heic', [1, 2, 3]);
    await expectLater(source.pick(PhotoOrigin.library), throwsA(anything));
    expect(await copy.exists(), isFalse);
  });

  for (final path in [
    'Pictures/original.jpg',
    'cache of another app/original.jpg',
    'cache/../original.jpg',
  ]) {
    test('$path may be the only original, and is never deleted', () async {
      final original = picker.picked = await save(path);
      expect(await source.pick(PhotoOrigin.library), isNotNull);
      expect(await original.readAsBytes(), _photograph);
    });
  }

  test('a photograph that is missing is a failure', () async {
    picker.picked = File('${cache.path}/missing.jpg');
    await expectLater(
      source.pick(PhotoOrigin.camera),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('a camera that may not be used is a failure', () async {
    picker.failure = PlatformException(code: 'camera_access_denied');
    await expectLater(
      source.pick(PhotoOrigin.camera),
      throwsA(isA<PlatformException>()),
    );
  });

  test('a photograph nobody waits for any more is deleted', () async {
    final lost = await save('cache/lost.jpg');
    picker.lost = [lost];
    expect(await source.pick(PhotoOrigin.camera), isNull);
    expect(await lost.exists(), isFalse);
  });

  test('works where photographs are never lost', () async {
    picker
      ..lost = null
      ..picked = await save('cache/12ab.jpg');
    expect(await source.pick(PhotoOrigin.camera), isNotNull);
  });
}

final Uint8List _photograph = img.encodeJpg(
  img.Image(width: 1000, height: 500),
);
