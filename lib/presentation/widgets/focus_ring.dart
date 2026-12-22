import 'package:material_ui/material_ui.dart';

import '../care_bridge_theme.dart';

/// A ring around [child] while a keyboard or switch is on it or inside it.
/// It is drawn outside the child and takes no space of its own.
class FocusRing extends StatefulWidget {
  const FocusRing({required this.child, this.radius = 20, super.key});
  final Widget child;

  /// The corner radius of the child.
  final double radius;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  static const _width = 4.0;
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: _hasFocus
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                color: CareBridgePalette.of(context).focus,
                width: _width,
                strokeAlign: BorderSide.strokeAlignOutside,
              ),
            )
          : const BoxDecoration(),
      child: widget.child,
    ),
  );
}
