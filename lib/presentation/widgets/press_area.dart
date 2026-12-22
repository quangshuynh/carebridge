import 'package:flutter/material.dart';

/// Makes [child] a button of the board, pressed by a touch, a keyboard, or a
/// switch, and by a screen reader through the semantics around it.
class PressArea extends StatefulWidget {
  const PressArea({
    required this.onPressed,
    required this.focusRing,
    required this.child,
    this.canRequestFocus = true,
    this.inkKey,
    super.key,
  });
  final VoidCallback onPressed;

  /// Drawn over [child] while a keyboard or switch is on it.
  final Widget focusRing;
  final Widget child;
  final bool canRequestFocus;
  final Key? inkKey;

  @override
  State<PressArea> createState() => _PressAreaState();
}

class _PressAreaState extends State<PressArea> {
  bool _hasFocus = false;

  @override
  Widget build(BuildContext context) => InkWell(
    key: widget.inkKey,
    // Android would click even for a touch that counts as an accident.
    enableFeedback: false,
    canRequestFocus: widget.canRequestFocus,
    onTap: widget.onPressed,
    onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
    child: Stack(
      fit: StackFit.expand,
      children: [widget.child, if (_hasFocus) widget.focusRing],
    ),
  );
}

/// A line around the inside of a card or button.
class InnerRing extends StatelessWidget {
  const InnerRing({
    required this.inset,
    required this.color,
    this.width = 4,
    super.key,
  });
  final double inset;
  final Color color;
  final double width;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      margin: EdgeInsets.all(inset),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: width),
      ),
    ),
  );
}
