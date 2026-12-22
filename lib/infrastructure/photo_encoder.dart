import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// The longest side of a kept photograph in pixels: sharp on a tablet's
/// largest card, yet small enough for many of them to fit in one backup.
const maxPhotoSide = 768;

/// Turns a picture from a camera or photo library into one that is safe and
/// small enough to keep: upright, no longer than [maxPhotoSide], and a new
/// JPEG made from its pixels alone, so nothing is left about where, when, or
/// with what it was taken.
///
/// Throws when [original] is not a picture this device can read.
Future<Uint8List> encodePhoto(Uint8List original) async {
  // The system's decoder turns the picture the way it was held, and reads a
  // large JPEG at a fraction of its size, so a photograph of 50 megapixels
  // never has to fit in memory whole. It skips pixels to shrink the rest of
  // the way, which loses thin lines, so the last step is left to [_encode].
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(original),
    getTargetSize: (width, height) {
      final size = _fit(width, height, 2 * maxPhotoSide);
      return ui.TargetImageSize(width: size.width, height: size.height);
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final pixels = (await image.toByteData())!;
      return await compute(_encode, (
        rgba: Uint8List.sublistView(pixels),
        width: image.width,
        height: image.height,
      ));
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

/// The same shape with no side longer than [side]: only ever smaller, and
/// never without any width or height.
({int width, int height}) _fit(int width, int height, int side) {
  final scale = min(1, side / max(width, height));
  return (
    width: max(1, (width * scale).round()),
    height: max(1, (height * scale).round()),
  );
}

Uint8List _encode(({Uint8List rgba, int width, int height}) pixels) {
  final (:rgba, :width, :height) = pixels;
  // A JPEG has no transparency, so white goes behind. The colors are already
  // multiplied by their opacity: only the white showing through is missing.
  final rgb = Uint8ClampedList(width * height * 3);
  for (var from = 0, to = 0; to < rgb.length; from += 4) {
    final white = 255 - rgba[from + 3];
    rgb[to++] = rgba[from] + white;
    rgb[to++] = rgba[from + 1] + white;
    rgb[to++] = rgba[from + 2] + white;
  }
  final kept = _fit(width, height, maxPhotoSide);
  final photo = img.copyResize(
    img.Image.fromBytes(width: width, height: height, bytes: rgb.buffer),
    width: kept.width,
    height: kept.height,
    interpolation: img.Interpolation.average,
  );
  return img.encodeJpg(photo, quality: 85);
}
