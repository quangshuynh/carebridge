import 'package:material_ui/material_ui.dart';

import '../care_bridge_theme.dart';

/// Cuts off what scrolls at the edges of its space, though not the ring
/// around something there. For a [child] that does not cut it off itself.
class RingClip extends StatelessWidget {
  const RingClip({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ClipRect(clipper: const _AroundRings(), child: child);
}

class _AroundRings extends CustomClipper<Rect> {
  const _AroundRings();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(FocusRing.extent);

  @override
  Rect getApproximateClipRect(Size size) => getClip(size);

  @override
  bool shouldReclip(_AroundRings oldClipper) => false;
}

/// A ring around [child] while a keyboard or switch is on it or inside it.
///
/// It is drawn outside the child, a little apart from it, so that it covers
/// nothing and cannot be taken for the border of something selected. It takes
/// no space of its own.
class FocusRing extends StatefulWidget {
  const FocusRing({
    required this.child,
    this.radius = 20,
    this.ringKey = const Key('focus-ring'),
    super.key,
  });
  final Widget child;

  /// The corner radius of the child.
  final double radius;

  /// On the ring itself, which is only there while it shows.
  final Key ringKey;

  static const _gap = 2.0;
  static const _width = 4.0;

  /// How far the ring reaches beyond the child.
  static const extent = _gap + _width;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _hasFocus = false;

  void _onFocusChange(bool hasFocus) {
    setState(() => _hasFocus = hasFocus);
    if (!hasFocus) return;
    // Flutter scrolls ahead to what a keyboard reaches next, but not back,
    // and leaves the ring cut off at the edge.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_hasFocus) return;
      final child = context.findRenderObject()! as RenderBox;
      child.showOnScreen(
        rect: (Offset.zero & child.size).inflate(FocusRing.extent),
      );
    });
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: _onFocusChange,
    child: Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (_hasFocus)
          Positioned(
            left: -FocusRing.extent,
            top: -FocusRing.extent,
            right: -FocusRing.extent,
            bottom: -FocusRing.extent,
            child: IgnorePointer(
              child: DecoratedBox(
                key: widget.ringKey,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(
                    widget.radius + FocusRing.extent,
                  ),
                  border: Border.all(
                    color: CareBridgePalette.of(context).focus,
                    width: FocusRing._width,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
