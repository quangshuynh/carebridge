import 'package:material_ui/material_ui.dart';

import '../../care_bridge_theme.dart';
import '../../widgets/focus_ring.dart';

/// One of many pictures or colors to pick from. The picked one has a heavy
/// border, and what is inside shows it in one more way.
class PickTile extends StatelessWidget {
  const PickTile({
    required this.name,
    required this.label,
    required this.isPicked,
    required this.onPick,
    required this.child,
    this.pickedColor,
    this.focusNode,
    super.key,
  });

  /// Its key.
  final String name;

  /// What a screen reader says.
  final String label;
  final bool isPicked;
  final VoidCallback onPick;
  final Widget child;

  /// Behind [child] when picked. Null keeps the color it has otherwise.
  final Color? pickedColor;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final palette = CareBridgePalette.of(context);
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: isPicked,
      label: label,
      onTap: onPick,
      excludeSemantics: true,
      child: FocusRing(
        radius: 16,
        child: Material(
          color: isPicked ? pickedColor ?? palette.surface : palette.surface,
          animationDuration: Duration.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: isPicked || palette.isHighContrast
                  ? palette.outline
                  : palette.idleBorder,
              width: isPicked ? 4 : palette.idleBorderWidth,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: Key(name),
            focusNode: focusNode,
            onTap: onPick,
            child: child,
          ),
        ),
      ),
    );
  }
}
