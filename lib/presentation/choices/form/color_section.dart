import 'package:material_ui/material_ui.dart';

import '../../../domain/choice_visual_catalog.dart';
import '../../care_bridge_theme.dart';
import '../../messages.dart';
import '../../widgets/caregiver_widgets.dart';
import 'pick_tile.dart';

/// The background color of a choice.
class ColorSection extends StatelessWidget {
  const ColorSection({required this.colorId, required this.onPick, super.key});
  final String colorId;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => CaregiverSection(
    title: context.messages.formColor,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final option in ChoiceVisualCatalog.colors)
            PickTile(
              name: 'choice-color-${option.id}',
              label: option.nameIn(context.menuLanguage),
              isPicked: option.id == colorId,
              onPick: () => onPick(option.id),
              child: _Color(option: option, isPicked: option.id == colorId),
            ),
        ],
      ),
    ],
  );
}

class _Color extends StatelessWidget {
  const _Color({required this.option, required this.isPicked});
  final ChoiceColorOption option;
  final bool isPicked;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 96),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: option.color,
                shape: BoxShape.circle,
                border: Border.all(color: palette.outline, width: 2),
              ),
              // The picked color is marked by more than its border.
              child: isPicked
                  ? Icon(
                      Icons.check_rounded,
                      color: palette.colorfulCard.picture,
                      size: 32,
                    )
                  : null,
            ),
            const SizedBox(height: 4),
            Text(
              option.nameIn(context.menuLanguage),
              style: caregiverBodyStyle(context)
                  .copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}
