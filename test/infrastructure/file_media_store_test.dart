import 'dart:io';
import 'dart:typed_data';

import 'package:carebridge/domain/board/media_ref.dart';
import 'package:carebridge/infrastructure/file_media_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/sample_boards.dart';
import '../support/temporary_folder.dart';

void main() {
  late FileMediaStore store;
  setUp(() async {
    final folder = await temporaryFolder();
    store = FileMediaStore(folder: () async => folder);
  });

  test('keeps a file under a name made from its content', () async {
    final ref = await store.add(MediaKind.photo, samplePhotoBytes);
    expect(ref, samplePhoto);
    expect(await store.read(ref), samplePhotoBytes);
    expect(await store.add(MediaKind.photo, samplePhotoBytes), ref);
    expect(await store.totalBytes(), samplePhotoBytes.length);
  });

  test('a missing or damaged file is noticed, and can be replaced', () async {
    expect(await store.read(samplePhoto), isNull);
    final ref = await store.add(MediaKind.photo, samplePhotoBytes);
    await (await store.fileOf(ref)).writeAsBytes([0]);
    expect(await store.read(ref), isNull);
    await store.add(MediaKind.photo, samplePhotoBytes);
    expect(await store.read(ref), samplePhotoBytes);
  });

  test('clears only files no board uses', () async {
    await store.keepOnly({});
    final photo = await store.add(MediaKind.photo, samplePhotoBytes);
    final unused = await store.add(MediaKind.recording, Uint8List(10));
    await store.keepOnly({photo, sampleRecording});
    expect(await store.read(photo), samplePhotoBytes);
    expect(await store.read(unused), isNull);
    await store.keepOnly({});
    expect(await store.totalBytes(), 0);
  });

  test('a failed write leaves no half-written file to find', () async {
    final file = await store.fileOf(samplePhoto);
    await Directory('${file.path}.new').create(recursive: true);
    await expectLater(
      store.add(MediaKind.photo, samplePhotoBytes),
      throwsA(isA<FileSystemException>()),
    );
    expect(await store.read(samplePhoto), isNull);
  });
}
