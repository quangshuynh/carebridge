import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Tells when a finger presses what [builder] draws: as it is lifted from it
/// or, with a [hold], once it has rested there that long.
///
/// Hands tremble and slide, so all that matters is that the finger stays on
/// it. Every finger counts on its own: a palm that rests on it does not keep
/// a finger from pressing it, and is not a press itself when it is lifted
/// after something else was pressed.
class PressDetector extends StatefulWidget {
  const PressDetector({
    required this.onPressed,
    required this.builder,
    this.hold = Duration.zero,
    super.key,
  });

  /// Null while touches have nothing to do here.
  final VoidCallback? onPressed;
  final Duration hold;

  /// [progress] runs from 0 to 1 while a finger is held, and is 0 otherwise.
  final Widget Function(BuildContext context, Animation<double> progress)
  builder;

  /// Counts a key or switch that was pressed, so that a hand which rested
  /// somewhere meanwhile is no press when it is lifted.
  static void noteKey() => PressGestureRecognizer._presses++;

  @override
  State<PressDetector> createState() => _PressDetectorState();
}

class _PressDetectorState extends State<PressDetector>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);

  /// How far [_progress] was when each finger that is held came down, the
  /// first of them first. Progress is always that of the first one.
  final _held = <int, double>{};

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  bool _isInside(Offset position) {
    final box = context.findRenderObject()! as RenderBox;
    return (Offset.zero & box.size).contains(box.globalToLocal(position));
  }

  void _onDown(int finger) {
    if (widget.hold == Duration.zero) return;
    if (_held.isEmpty) {
      _progress
        ..duration = widget.hold
        ..forward(from: 0);
    }
    _held[finger] = _progress.value;
  }

  void _onGone(int finger) {
    final wasFirst = _held.keys.firstOrNull == finger;
    _held.remove(finger);
    if (!wasFirst) return;
    if (_held.isEmpty) {
      _progress.value = 0;
      return;
    }
    // Another one has been held for less long.
    final start = _held.values.first;
    _held.updateAll((_, itsStart) => itsStart - start);
    _progress.forward(from: _progress.value - start);
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      if (widget.onPressed != null)
        PressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<PressGestureRecognizer>(
              PressGestureRecognizer.new,
              (recognizer) => recognizer
                ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
                ..hold = widget.hold
                ..isInside = _isInside
                ..onDown = _onDown
                ..onGone = _onGone
                ..onPressed = () => widget.onPressed?.call(),
            ),
    },
    child: widget.builder(context, _progress),
  );
}

/// Recognizes the presses of a [PressDetector].
class PressGestureRecognizer extends OneSequenceGestureRecognizer {
  PressGestureRecognizer()
    : super(allowedButtonsFilter: (buttons) => buttons == kPrimaryButton);

  /// How long a finger is held to press. Zero when it presses as it is lifted.
  Duration hold = Duration.zero;

  /// Whether a place on the screen is on the button.
  bool Function(Offset position)? isInside;
  VoidCallback? onPressed;
  ValueChanged<int>? onDown;

  /// A finger was lifted, left the button, or pressed it.
  ValueChanged<int>? onGone;

  /// How many presses there have been, on any button and by any key.
  static int _presses = 0;

  /// Each finger that may still press: how many presses there had been when it
  /// came down, and what waits for it to have been held long enough.
  final _fingers = <int, (int, Timer?)>{};

  @override
  String get debugDescription => 'press';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    final finger = event.pointer;
    _fingers[finger] = (
      _presses,
      hold == Duration.zero ? null : Timer(hold, () => _onHeld(finger)),
    );
    // Where a finger may move without end, it is never meant to scroll.
    if (gestureSettings?.touchSlop == double.infinity) {
      resolvePointer(finger, GestureDisposition.accepted);
    }
    invokeCallback<void>('onDown', () => onDown!(finger));
  }

  /// Another button of a mouse changes nothing for the fingers.
  @override
  void handleNonAllowedPointer(PointerDownEvent event) {}

  @override
  void handleEvent(PointerEvent event) {
    final finger = event.pointer;
    switch (event) {
      case PointerMoveEvent():
        if (!isInside!(event.position)) _drop(finger);
      case PointerUpEvent():
        final (pressesBefore, timer) = _fingers[finger]!;
        _drop(finger);
        // Whatever was pressed since it came down was pressed by a finger
        // that meant to. This one only rested, or held the device.
        if (timer == null &&
            pressesBefore == _presses &&
            isInside!(event.position)) {
          _press();
        }
      case PointerCancelEvent():
        _drop(finger);
    }
  }

  void _onHeld(int finger) {
    // It has done what it is there for, and does not begin to scroll.
    resolvePointer(finger, GestureDisposition.accepted);
    _press();
  }

  void _press() {
    _presses++;
    // One press for the whole hand.
    [..._fingers.keys].forEach(_drop);
    invokeCallback<void>('onPressed', onPressed!);
  }

  void _drop(int finger) {
    final (_, timer) = _fingers.remove(finger) ?? (0, null);
    timer?.cancel();
    stopTrackingPointer(finger);
    resolvePointer(finger, GestureDisposition.rejected);
    invokeCallback<void>('onGone', () => onGone!(finger));
  }

  /// Something else, such as scrolling, took the finger over.
  @override
  void rejectGesture(int pointer) {
    if (_fingers.containsKey(pointer)) _drop(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  void dispose() {
    for (final (_, timer) in _fingers.values) {
      timer?.cancel();
    }
    _fingers.clear();
    super.dispose();
  }
}
