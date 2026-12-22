import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/choice_visual_catalog.dart';
import '../../../l10n/app_localizations.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import 'pick_tile.dart';

/// The pictures that ship with CareBridge, in groups, with a button to go
/// straight to each group.
class DrawnPictures extends StatefulWidget {
  const DrawnPictures({required this.iconId, required this.onPick, super.key});

  /// Null while none is picked.
  final String? iconId;
  final ValueChanged<String> onPick;

  static const tileSize = 72.0;

  @override
  State<DrawnPictures> createState() => _DrawnPicturesState();
}

class _DrawnPicturesState extends State<DrawnPictures> {
  final _headings = {
    for (final group in PictureGroup.values) group: GlobalKey(),
  };
  final _firstTiles = {
    for (final group in PictureGroup.values) group: FocusNode(),
  };

  @override
  void dispose() {
    for (final tile in _firstTiles.values) {
      tile.dispose();
    }
    super.dispose();
  }

  void _goTo(PictureGroup group) {
    final heading = _headings[group]!.currentContext!;
    Scrollable.ensureVisible(heading);
    // A keyboard, a switch, and a screen reader go on from there as well.
    if (FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      _firstTiles[group]!.requestFocus();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!heading.mounted) return;
      heading.findRenderObject()!.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.messages;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(messages.pictureGoTo, style: caregiverBodyStyle(context)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: group, value: ids)
                in ChoiceVisualCatalog.iconGroups.entries)
              CaregiverSmallButton(
                key: Key('picture-group-${group.name}'),
                icon: ChoiceVisualCatalog.iconById(ids.first)!.icon,
                label: _nameOf(group, messages),
                onPressed: () => _goTo(group),
              ),
          ],
        ),
        for (final MapEntry(key: group, value: ids)
            in ChoiceVisualCatalog.iconGroups.entries) ...[
          Semantics(
            key: _headings[group],
            container: true,
            header: true,
            child: Padding(
              padding: const EdgeInsets.only(top: 24, bottom: 12),
              child: Text(
                _nameOf(group, messages),
                style: TextStyle(
                  color: CareBridgePalette.of(context).ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in ids)
                _tile(
                  ChoiceVisualCatalog.iconById(id)!,
                  focusNode: id == ids.first ? _firstTiles[group] : null,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _tile(ChoiceIconOption option, {required FocusNode? focusNode}) {
    final palette = CareBridgePalette.of(context);
    final isPicked = option.id == widget.iconId;
    return PickTile(
      name: 'choice-icon-${option.id}',
      label: option.nameIn(context.menuLanguage),
      isPicked: isPicked,
      pickedColor: palette.selectedSurface,
      focusNode: focusNode,
      onPick: () => widget.onPick(option.id),
      child: SizedBox.square(
        dimension: DrawnPictures.tileSize,
        child: Icon(
          option.icon,
          size: DrawnPictures.tileSize * 0.6,
          color: isPicked ? palette.onSelectedSurface : palette.ink,
        ),
      ),
    );
  }

  static String _nameOf(PictureGroup group, AppLocalizations messages) =>
      switch (group) {
        PictureGroup.food => messages.pictureGroupFood,
        PictureGroup.home => messages.pictureGroupHome,
        PictureGroup.outside => messages.pictureGroupOutside,
        PictureGroup.play => messages.pictureGroupPlay,
        PictureGroup.people => messages.pictureGroupPeople,
        PictureGroup.signs => messages.pictureGroupSigns,
      };
}
