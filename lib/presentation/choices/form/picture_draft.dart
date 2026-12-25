import 'package:flutter/widgets.dart';

import '../../../domain/board/board_choice.dart';
import '../../../domain/board/board_text.dart';
import '../../../domain/board/media_ref.dart';
import 'photo_result.dart';

/// The kinds of picture a choice can have.
enum PictureKind { drawn, photo, symbol, none }

/// The picture of a choice while it is being changed. What was picked for
/// one kind is remembered while another is tried.
class PictureDraft {
  PictureDraft(this._saved)
    : kind = switch (_saved) {
        null || IconPicture() => PictureKind.drawn,
        PhotoPicture() => PictureKind.photo,
        SymbolPicture() => PictureKind.symbol,
        NoPicture() => PictureKind.none,
      },
      iconId = _saved is IconPicture ? _saved.iconId : null,
      photo = _photoOf(_saved),
      hasRoomForPhoto = _saved is PhotoPicture,
      showsWholePhoto = _saved is PhotoPicture && _saved.showsWhole,
      symbol = TextEditingController(
        text: _saved is SymbolPicture ? _saved.symbol : null,
      );

  /// Null for a new choice.
  final ChoicePicture? _saved;

  PictureKind kind;
  String? iconId;
  MediaRef? photo;
  bool showsWholePhoto;
  final TextEditingController symbol;

  /// A photograph is being taken, picked, or prepared.
  bool isWaitingForPhoto = false;

  /// Whether the page has room for a photograph. It has from the moment one is
  /// asked for, so that nothing moves when it arrives.
  bool hasRoomForPhoto;

  /// Null while nothing is picked for this kind: CareBridge never guesses
  /// what a choice should look like.
  ChoicePicture? get picture => switch (kind) {
    PictureKind.drawn => switch (iconId) {
      null => null,
      final id => IconPicture(id),
    },
    PictureKind.photo => switch (photo) {
      null => null,
      final photo => PhotoPicture(photo, showsWhole: showsWholePhoto),
    },
    PictureKind.symbol =>
      BoardText.isOneSymbol(symbol.text) ? SymbolPicture(symbol.text) : null,
    PictureKind.none => const NoPicture(),
  };

  /// Also when a photograph is only remembered: one just taken exists nowhere
  /// else.
  bool get hasChanges =>
      isWaitingForPhoto || picture != _saved || photo != _photoOf(_saved);

  /// A photograph was asked for.
  void expectPhoto() => isWaitingForPhoto = hasRoomForPhoto = true;

  /// What came of it. Without a new photograph the earlier one stays.
  void receivePhoto(PhotoResult result) {
    isWaitingForPhoto = false;
    photo = result.photo ?? photo;
    // The camera or the library covered the page until now, so nothing on it
    // can move under a finger.
    if (result.end case PhotoEnd.cancelled || PhotoEnd.notAllowed) {
      hasRoomForPhoto = photo != null;
    }
  }

  static MediaRef? _photoOf(ChoicePicture? picture) =>
      picture is PhotoPicture ? picture.photo : null;

  void dispose() => symbol.dispose();
}
