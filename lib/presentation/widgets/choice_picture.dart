import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/board/board_choice.dart';
import '../../domain/board/board_text.dart';
import '../../domain/board/media_ref.dart';
import '../../domain/choice_visual_catalog.dart';
import '../../services/media_store.dart';
import '../care_bridge_theme.dart';

/// Where the photographs shown below it are kept.
class MediaScope extends InheritedWidget {
  const MediaScope({required this.store, required super.child, super.key});
  final MediaStore? store;

  static MediaStore? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MediaScope>()?.store;

  @override
  bool updateShouldNotify(MediaScope oldWidget) => store != oldWidget.store;
}

/// A photograph read from the device's [MediaStore].
@immutable
class StoredPhoto extends ImageProvider<StoredPhoto> {
  const StoredPhoto(this.photo, this.store);
  final MediaRef photo;
  final MediaStore? store;

  @override
  Future<StoredPhoto> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    StoredPhoto key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _read(decode), scale: 1);

  Future<ui.Codec> _read(ImageDecoderCallback decode) async {
    try {
      final bytes = await store?.read(photo);
      if (bytes == null) throw StateError('${photo.name} is not on the device');
      return await decode(
        await ui.ImmutableBuffer.fromUint8List(bytes),
        getTargetSize: _sizeInMemory,
      );
    } on Object {
      // Once it is put back it can be shown, so failing is not remembered.
      // The cache may only learn of this photograph after this.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  /// A backup may hold a photograph far larger than those the app makes.
  static ui.TargetImageSize _sizeInMemory(int width, int height) {
    const longest = BoardLimits.maxPhotoSide;
    return width >= height
        ? ui.TargetImageSize(width: math.min(width, longest))
        : ui.TargetImageSize(height: math.min(height, longest));
  }

  @override
  bool operator ==(Object other) =>
      other is StoredPhoto && other.photo == photo && other.store == store;

  @override
  int get hashCode => Object.hash(photo, store);
}

/// A choice's picture, as large as its space allows and never cut off, other
/// than a photograph the caregiver chose to have fill it.
class ChoicePictureView extends StatelessWidget {
  const ChoicePictureView(
    this.picture, {
    required this.color,
    this.widthShare = 1,
    this.whenMissing,
    super.key,
  });
  final ChoicePicture picture;

  /// For drawn pictures and letters. Photographs and emoji have their own.
  final Color color;

  /// The most of the width a drawn picture takes. A photograph, which shows
  /// less the smaller it is, takes more: usually all of its space.
  final double widthShare;

  /// Shown for a photograph that is no longer on the device. Null shows a
  /// sign, for where the choice's words are beside it.
  final Widget? whenMissing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, area) {
      final size = math.min(area.maxHeight, area.maxWidth * widthShare);
      final photoShare = math.min(1.0, widthShare * 1.65);
      return switch (picture) {
        IconPicture(:final iconId) => Icon(
          ChoiceVisualCatalog.iconById(iconId)?.icon,
          color: color,
          size: size,
        ),
        SymbolPicture(:final symbol) => SizedBox.square(
          dimension: size,
          child: FittedBox(
            child: Text(
              symbol,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
          ),
        ),
        PhotoPicture(:final photo, :final showsWhole) => SizedBox(
          width: area.maxWidth * photoShare,
          height: area.maxHeight * photoShare,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(size * 0.14),
            child: Image(
              image: StoredPhoto(photo, MediaScope.of(context)),
              fit: showsWhole ? BoxFit.contain : BoxFit.cover,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (context, _, _) => Center(
                child:
                    whenMissing ??
                    Icon(
                      Icons.image_not_supported_outlined,
                      key: const Key('photo-missing'),
                      color: color,
                      size: size * 0.6,
                    ),
              ),
            ),
          ),
        ),
        NoPicture() => const SizedBox.shrink(),
      };
    },
  );
}

/// A choice's picture on its color, small, as beside its words in a list.
class ChoiceSwatch extends StatelessWidget {
  const ChoiceSwatch({
    required this.choice,
    required this.size,
    this.border,
    super.key,
  });
  final BoardChoice choice;
  final double size;

  /// Null draws the border cards have.
  final BoxBorder? border;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    final colors = CardColors.of(context, choice);
    final isPhoto = choice.picture is PhotoPicture;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(isPhoto ? 0 : size * 0.17),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(size * 0.22),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.22),
        border:
            border ??
            Border.all(
              color: palette.isHighContrast
                  ? palette.outline
                  : palette.idleBorder,
              width: palette.idleBorderWidth,
            ),
      ),
      child: Center(
        child: ChoicePictureView(choice.picture, color: colors.picture),
      ),
    );
  }
}
