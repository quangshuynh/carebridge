import 'package:material_ui/material_ui.dart';

import '../preferences_scope.dart';
import 'press_detector.dart';

/// Makes [child] a button of the board.
///
/// A touch presses it as the finger is lifted or, when the caregiver asked
/// for it, after resting on it for a while. A keyboard or a switch always
/// presses it at once, and so does a screen reader, through the semantics
/// around it.
class PressArea extends StatefulWidget {
  const PressArea({
    required this.onPressed,
    required this.color,
    required this.child,
    this.canRequestFocus = true,
    this.inkKey,
    super.key,
  });
  final VoidCallback onPressed;

  /// Fills the button from below, faintly, while a finger is held on it.
  final Color color;

  final Widget child;
  final bool canRequestFocus;
  final Key? inkKey;

  @override
  State<PressArea> createState() => _PressAreaState();
}

class _PressAreaState extends State<PressArea> {
  /// Whether the ink is about to report a touch, not a key.
  bool _isTouch = false;

  /// The [PressDetector] decides about touches, and the ink only shows them.
  void _onInkTap() {
    if (!_isTouch) widget.onPressed();
    _isTouch = false;
  }

  @override
  Widget build(BuildContext context) {
    final hold = PreferencesScope.of(context).touch.hold.duration;
    final isHeld = hold > Duration.zero;
    final showsProgress = !MediaQuery.disableAnimationsOf(context);
    return PressDetector(
      hold: hold,
      onPressed: widget.onPressed,
      builder: (context, progress) => InkWell(
        key: widget.inkKey,
        // Android would click even for a touch that counts as an accident.
        enableFeedback: false,
        canRequestFocus: widget.canRequestFocus,
        onTapUp: (_) => _isTouch = true,
        onTap: _onInkTap,
        // While holding, the fill is the only sign, so a short touch does not
        // look like it did something.
        splashFactory: isHeld ? NoSplash.splashFactory : null,
        highlightColor: isHeld ? Colors.transparent : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            widget.child,
            if (isHeld)
              AnimatedBuilder(
                animation: progress,
                builder: (context, _) => FractionallySizedBox(
                  alignment: Alignment.bottomCenter,
                  heightFactor: showsProgress
                      ? progress.value
                      : progress.value.ceilToDouble(),
                  child: ColoredBox(
                    key: const Key('hold-progress'),
                    color: widget.color.withValues(alpha: 0.2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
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
