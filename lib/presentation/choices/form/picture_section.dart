import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/board/board_choice.dart';
import '../../../services/photo_source.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import '../../widgets/named_field.dart';
import 'drawn_pictures.dart';
import 'photo_picker.dart';
import 'picture_draft.dart';

/// The picture of a choice: first which kind, then the picture itself.
class PictureSection extends StatelessWidget {
  const PictureSection({
    required this.draft,
    required this.isMissing,
    required this.canPickPhotos,
    required this.previewOf,
    required this.onPickKind,
    required this.onPickPhoto,
    required this.onChanged,
    super.key,
  });
  final PictureDraft draft;

  /// Whether the caregiver tried to save without a picture.
  final bool isMissing;

  /// Whether this device can take, pick, and keep photographs.
  final bool canPickPhotos;

  /// The choice as it would look with a picture.
  final Widget Function(ChoicePicture picture) previewOf;
  final ValueChanged<PictureKind> onPickKind;
  final ValueChanged<PhotoOrigin> onPickPhoto;

  /// The picture of the kind picked now was picked or changed.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    final body = caregiverBodyStyle(context);
    return CaregiverSection(
      title: messages.formPicture,
      children: [
        // The space is there either way, so picking a picture, which makes
        // the problem go away, moves nothing under the finger.
        IndexedStack(
          index: isMissing ? 1 : 0,
          children: [
            Text(messages.pictureHelp, style: body),
            FieldProblem(
              messages.formNoPicture,
              key: const Key('choice-icon-error'),
            ),
          ],
        ),
        CaregiverOptions(
          name: 'picture-kind',
          options: [
            CaregiverOption(
              PictureKind.drawn,
              messages.pictureKindDrawn,
              id: 'drawn',
            ),
            if (canPickPhotos || draft.photo != null)
              CaregiverOption(
                PictureKind.photo,
                messages.pictureKindPhoto,
                id: 'photo',
              ),
            CaregiverOption(
              PictureKind.symbol,
              messages.pictureKindSymbol,
              id: 'symbol',
            ),
            CaregiverOption(
              PictureKind.none,
              messages.pictureKindNone,
              id: 'none',
            ),
          ],
          selected: draft.kind,
          onSelect: onPickKind,
        ),
        switch (draft.kind) {
          PictureKind.drawn => DrawnPictures(
            iconId: draft.iconId,
            onPick: (iconId) {
              draft.iconId = iconId;
              onChanged();
            },
          ),
          PictureKind.photo => PhotoPicker(
            draft: draft,
            canPick: canPickPhotos,
            previewOf: previewOf,
            onPickPhoto: onPickPhoto,
            onChanged: onChanged,
          ),
          PictureKind.symbol => _SymbolField(
            symbol: draft.symbol,
            onChanged: onChanged,
          ),
          PictureKind.none => Text(messages.pictureNoneHelp, style: body),
        },
      ],
    );
  }
}

class _SymbolField extends StatelessWidget {
  const _SymbolField({required this.symbol, required this.onChanged});
  final TextEditingController symbol;
  final VoidCallback onChanged;

  static final _noSpaces = FilteringTextInputFormatter.deny(RegExp(r'\s'));

  /// Keeps only the emoji or letter typed last, so another one replaces it.
  static final _onlyLatest = TextInputFormatter.withFunction((_, typed) {
    if (typed.text.characters.length < 2) return typed;
    final cursor = typed.selection.isValid
        ? typed.selection.end
        : typed.text.length;
    final before = typed.text.substring(0, cursor).characters;
    final latest = before.isEmpty ? typed.text.characters.first : before.last;
    return TextEditingValue(
      text: latest,
      selection: TextSelection.collapsed(offset: latest.length),
    );
  });

  @override
  Widget build(BuildContext context) => NamedField(
    name: context.messages.pictureSymbol,
    help: context.messages.pictureSymbolHelp,
    field: TextField(
      key: const Key('picture-symbol-field'),
      controller: symbol,
      onChanged: (_) => onChanged(),
      style: TextStyle(color: CareBridgePalette.of(context).ink, fontSize: 32),
      autocorrect: false,
      inputFormatters: [_noSpaces, _onlyLatest],
      textCapitalization: TextCapitalization.characters,
      textInputAction: TextInputAction.done,
      decoration: formFieldDecoration(context),
    ),
  );
}
