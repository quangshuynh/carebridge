import 'package:material_ui/material_ui.dart';

import '../../../domain/board/board_choice.dart';
import '../../../services/photo_source.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import 'pick_tile.dart';
import 'picture_draft.dart';

/// Taking or picking a familiar photograph, and how it is shown.
class PhotoPicker extends StatelessWidget {
  const PhotoPicker({
    required this.draft,
    required this.canPick,
    required this.previewOf,
    required this.onPickPhoto,
    required this.onChanged,
    super.key,
  });
  final PictureDraft draft;

  /// Whether this device can take, pick, and keep photographs. One picked on
  /// another device can still be shown.
  final bool canPick;

  /// The choice as it would look with a picture.
  final Widget Function(ChoicePicture picture) previewOf;
  final ValueChanged<PhotoOrigin> onPickPhoto;
  final VoidCallback onChanged;

  /// Two of these fit beside each other on most phones.
  static const _previewSize = 140.0;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (canPick) ...[
          CaregiverButton(
            key: const Key('photo-take'),
            icon: Icons.photo_camera_rounded,
            label: messages.photoTake,
            onPressed: () => onPickPhoto(PhotoOrigin.camera),
          ),
          CaregiverButton(
            key: const Key('photo-choose'),
            icon: Icons.photo_library_rounded,
            label: messages.photoChoose,
            onPressed: () => onPickPhoto(PhotoOrigin.library),
          ),
          IndexedStack(
            index: draft.isWaitingForPhoto ? 1 : 0,
            children: [
              Text(messages.photoPrivate, style: body),
              Semantics(
                liveRegion: true,
                child: Text(
                  messages.photoPreparing,
                  key: const Key('photo-preparing'),
                  style: body.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
        if (draft.hasRoomForPhoto)
          Visibility(
            visible: draft.photo != null,
            maintainState: true,
            maintainAnimation: true,
            maintainSize: true,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final showsWhole in [false, true])
                  _view(context, showsWhole: showsWhole),
              ],
            ),
          ),
      ],
    );
  }

  /// One way to show the photograph, as it looks on the choice.
  Widget _view(BuildContext context, {required bool showsWhole}) {
    final messages = context.messages;
    final label = showsWhole ? messages.photoWhole : messages.photoFills;
    final isPicked = showsWhole == draft.showsWholePhoto;
    return PickTile(
      name: showsWhole ? 'photo-whole' : 'photo-fills',
      label: label,
      isPicked: isPicked,
      onPick: () {
        draft.showsWholePhoto = showsWhole;
        onChanged();
      },
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            SizedBox.square(
              dimension: _previewSize,
              child: switch (draft.photo) {
                null => null,
                final photo => previewOf(
                  PhotoPicture(photo, showsWhole: showsWhole),
                ),
              },
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Icon(
                  isPicked
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: CareBridgePalette.of(context).ink,
                  size: 28,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: caregiverBodyStyle(context)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
