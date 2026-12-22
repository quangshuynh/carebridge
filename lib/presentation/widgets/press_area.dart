import 'package:material_ui/material_ui.dart';

import '../preferences_scope.dart';
import 'hold_detector.dart';

/// Makes [child] a button of the board.
///
/// A touch presses it at once or, when the caregiver asked for it, after
/// resting on it for a while. A keyboard or a switch always presses it at
/// once, and so does a screen reader, through the semantics around it.
class PressArea extends StatefulWidget {
  const PressArea({
    required this.onPressed,
    required this.color,
    required this.focusRing,
    required this.child,
    this.canRequestFocus = true,
    this.inkKey,
    super.key,
  });
  final VoidCallback onPressed;

  /// Fills the button from below, faintly, while a finger is held on it.
  final Color color;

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

  /// Whether the press about to be reported comes from a finger rather than
  /// a key.
  bool _isTouched = false;

  @override
  Widget build(BuildContext context) {
    final hold = PreferencesScope.of(context).touch.hold.duration;
    if (hold == Duration.zero) return _ink(onTap: widget.onPressed);
    final showsProgress = !MediaQuery.disableAnimationsOf(context);
    return HoldDetector(
      duration: hold,
      onHeld: widget.onPressed,
      builder: (context, progress) => _ink(
        onTap: _pressByKey,
        overlay: AnimatedBuilder(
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
      ),
    );
  }

  /// The ink reports a short touch like a key press. Only a held one counts.
  void _pressByKey() {
    if (!_isTouched) widget.onPressed();
    _isTouched = false;
  }

  Widget _ink({required VoidCallback onTap, Widget? overlay}) => InkWell(
    key: widget.inkKey,
    // Android would click even for a touch that counts as an accident.
    enableFeedback: false,
    canRequestFocus: widget.canRequestFocus,
    onTap: onTap,
    onTapDown: (_) => _isTouched = true,
    onTapCancel: () => _isTouched = false,
    onFocusChange: (hasFocus) => setState(() => _hasFocus = hasFocus),
    // While holding, the fill is the only sign, so a short touch does not
    // look like it did something.
    splashFactory: overlay == null ? null : NoSplash.splashFactory,
    highlightColor: overlay == null ? null : Colors.transparent,
    child: Stack(
      fit: StackFit.expand,
      children: [widget.child, ?overlay, if (_hasFocus) widget.focusRing],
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
