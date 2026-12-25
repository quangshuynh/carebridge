import 'package:carebridge/domain/board/media_ref.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the same content always has the same name', () {
    final first = MediaRef.of(MediaKind.photo, [1, 2, 3]);
    expect(MediaRef.of(MediaKind.photo, [1, 2, 3]), first);
    expect(MediaRef.of(MediaKind.photo, [1, 2, 4]), isNot(first));
    expect(first.name, matches(RegExp(r'^[0-9a-f]{32}\.jpg$')));
  });

  test('a changed file no longer matches its name', () {
    final ref = MediaRef.of(MediaKind.recording, [9, 9]);
    expect(ref.matches([9, 9]), isTrue);
    expect(ref.matches([9, 8]), isFalse);
  });

  test('reads its own names and nothing else', () {
    final ref = MediaRef.of(MediaKind.recording, [1]);
    expect(MediaRef.parse(ref.name), ref);
    for (final name in [
      '',
      ref.digest,
      '${ref.digest}.exe',
      '../${ref.name}',
      'a/${ref.name}',
      '${ref.digest.toUpperCase()}.m4a',
      '${ref.name}.jpg',
      '${ref.name}\n',
    ]) {
      expect(MediaRef.parse(name), isNull, reason: '"$name"');
    }
  });

  test('finds every name in a text that is not complete', () {
    final photo = MediaRef.of(MediaKind.photo, [1]);
    final recording = MediaRef.of(MediaKind.recording, [1]);
    expect(
      MediaRef.mentionedIn(
        '{"file":"${photo.name}"},{"recording":"${recording.name}","fil'
        '"${photo.name}" "${photo.digest}.png" "${'0' * 31}.jpg"',
      ),
      {photo, recording},
    );
    expect(MediaRef.mentionedIn(''), isEmpty);
  });
}
