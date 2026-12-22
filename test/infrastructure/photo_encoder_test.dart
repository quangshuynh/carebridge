import 'dart:convert';
import 'dart:typed_data';

import 'package:carebridge/infrastructure/photo_encoder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  Future<img.Image> kept(Uint8List original) async =>
      img.decodeJpg(await encodePhoto(original))!;

  test('a photograph taken with an upright phone is kept upright', () async {
    // Phones store it lying on its side, with a note to turn it clockwise.
    final stored = _quarters(80, 40)..exif.imageIfd.orientation = 6;

    final photo = await kept(img.encodeJpg(stored));

    expect((photo.width, photo.height), (40, 80));
    expect(_colorAt(photo, 10, 20), _isAbout(_blue));
    expect(_colorAt(photo, 30, 20), _isAbout(_red));
    expect(_colorAt(photo, 10, 60), _isAbout(_yellow));
    expect(_colorAt(photo, 30, 60), _isAbout(_green));
  });

  for (var orientation = 1; orientation <= 8; orientation++) {
    test('a picture stored with orientation $orientation is upright', () async {
      final stored = _quarters(80, 40)..exif.imageIfd.orientation = orientation;
      final upright = img.bakeOrientation(stored);

      final photo = await kept(img.encodeJpg(stored));

      expect((photo.width, photo.height), (upright.width, upright.height));
      for (final x in [upright.width ~/ 4, upright.width * 3 ~/ 4]) {
        for (final y in [upright.height ~/ 4, upright.height * 3 ~/ 4]) {
          expect(
            _colorAt(photo, x, y),
            _isAbout(_colorAt(upright, x, y)),
            reason: 'at $x, $y',
          );
        }
      }
    });
  }

  test(
    'nothing about where, when, or with what it was taken is kept',
    () async {
      final taken = _quarters(60, 40);
      taken.exif.imageIfd
        ..make = 'Phone maker'
        ..['DateTime'] = '2026:12:20 10:11:12';
      taken.exif.gpsIfd.setGpsLocation(latitude: 10.7769, longitude: 106.7009);
      final original = img.encodeJpg(taken);
      expect(
        img.decodeJpgExif(original)!.gpsIfd.gpsLatitude,
        closeTo(10.7769, 0.001),
        reason: 'the original says where it was taken',
      );

      final photo = await encodePhoto(original);

      // Only the JPEG header, quantization, size, Huffman tables, and pixels.
      expect(_segments(photo), {0xE0, 0xDB, 0xC0, 0xC4, 0xDA});
      expect(img.decodeJpg(photo)!.exif.isEmpty, isTrue);
      expect(latin1.decode(photo), isNot(contains('Phone maker')));
    },
  );

  group('size', () {
    const sizes = [
      // A large photograph becomes smaller in the same shape.
      ((2400, 1600), (768, 512)),
      ((1600, 2400), (512, 768)),
      ((769, 769), (768, 768)),
      // A very wide or tall one never disappears.
      ((4000, 1), (768, 1)),
      ((1, 4000), (1, 768)),
      // A small one is never enlarged.
      ((768, 500), (768, 500)),
      ((3, 2), (3, 2)),
      ((1, 1), (1, 1)),
    ];
    for (final ((width, height), expected) in sizes) {
      test('$width x $height is kept as $expected', () async {
        final original = img.encodeJpg(_quarters(width, height));
        final photo = await kept(original);
        expect((photo.width, photo.height), expected);
      });
    }

    test('a large photograph is measured the way it was held', () async {
      final stored = _quarters(1600, 1200)..exif.imageIfd.orientation = 6;
      final photo = await kept(img.encodeJpg(stored));
      expect((photo.width, photo.height), (576, 768));
      expect(_colorAt(photo, 140, 190), _isAbout(_blue));
      expect(_colorAt(photo, 430, 570), _isAbout(_green));
    });
  });

  test('what was transparent becomes white', () async {
    final drawing = img.Image(width: 48, height: 16, numChannels: 4);
    img.fillRect(
      drawing,
      x1: 16,
      y1: 0,
      x2: 31,
      y2: 15,
      color: img.ColorRgba8(0, 0, 0, 128),
      alphaBlend: false,
    );
    img.fillRect(
      drawing,
      x1: 32,
      y1: 0,
      x2: 47,
      y2: 15,
      color: img.ColorRgba8(0, 0, 200, 255),
      alphaBlend: false,
    );

    final photo = await kept(img.encodePng(drawing));

    expect(_colorAt(photo, 8, 8), _isAbout((255, 255, 255)));
    expect(_colorAt(photo, 24, 8), _isAbout((127, 127, 127)));
    expect(_colorAt(photo, 40, 8), _isAbout((0, 0, 200)));
  });

  test('thin lines do not disappear as a drawing becomes smaller', () async {
    final drawing = _plain(3072, 64, (255, 255, 255));
    for (final pixel in drawing) {
      if (pixel.x % 4 == 0) pixel.setRgb(0, 0, 0);
    }
    final photo = await kept(img.encodePng(drawing));
    expect((photo.width, photo.height), (768, 16));
    expect(_colorAt(photo, 384, 8), _isAbout((191, 191, 191)));
  });

  test('of a moving picture, the first one is kept, small enough', () async {
    final moving = _plain(1000, 500, _blue)..addFrame(_plain(1000, 500, _red));
    final photo = await kept(img.encodeGif(moving));
    expect((photo.width, photo.height), (768, 384));
    expect(_colorAt(photo, 384, 192), _isAbout(_blue));
  });

  for (final (name, bytes) in [
    ('nothing', Uint8List(0)),
    ('a text file', utf8.encode('This is not a picture.')),
    ('the beginning of a photograph', _beginning(_quarters(80, 40))),
  ]) {
    test('$name is not a photograph', () async {
      await expectLater(encodePhoto(bytes), throwsA(anything));
    });
  }
}

const _red = (210, 40, 40);
const _green = (40, 160, 60);
const _blue = (40, 60, 200);
const _yellow = (230, 210, 50);

img.Image _plain(int width, int height, (int, int, int) color) =>
    img.Image(width: width, height: height)
      ..clear(img.ColorRgb8(color.$1, color.$2, color.$3));

/// Red and green above blue and yellow, so any turning or mirroring shows.
img.Image _quarters(int width, int height) {
  final picture = img.Image(width: width, height: height);
  for (final pixel in picture) {
    final isLeft = pixel.x < width / 2;
    final (r, g, b) = pixel.y < height / 2
        ? (isLeft ? _red : _green)
        : (isLeft ? _blue : _yellow);
    pixel.setRgb(r, g, b);
  }
  return picture;
}

(int, int, int) _colorAt(img.Image picture, int x, int y) {
  final pixel = picture.getPixel(x, y);
  return (pixel.r.toInt(), pixel.g.toInt(), pixel.b.toInt());
}

/// A JPEG changes colors slightly.
Matcher _isAbout((int, int, int) color) => predicate<(int, int, int)>(
  (other) =>
      (color.$1 - other.$1).abs() <= 8 &&
      (color.$2 - other.$2).abs() <= 8 &&
      (color.$3 - other.$3).abs() <= 8,
  'is about $color',
);

/// The kinds of segments a JPEG has up to and including its pixels.
Set<int> _segments(Uint8List jpeg) {
  final view = ByteData.sublistView(jpeg);
  final found = <int>{};
  var at = 2;
  while (!found.contains(0xDA)) {
    expect(jpeg[at], 0xFF, reason: 'a segment begins at $at');
    found.add(jpeg[at + 1]);
    at += 2 + view.getUint16(at + 2);
  }
  return found;
}

Uint8List _beginning(img.Image picture) =>
    Uint8List.sublistView(img.encodeJpg(picture), 0, 100);
