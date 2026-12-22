import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Calls [onHeld] once a finger has rested on what [builder] draws for
/// [duration].
class HoldDetector extends StatefulWidget {
  const HoldDetector({
    required this.duration,
    required this.onHeld,
    required this.builder,
    super.key,
  });
  final Duration duration;
  final VoidCallback onHeld;

  /// [progress] runs from 0 to 1 while a finger rests on it, and is 0
  /// otherwise.
  final Widget Function(BuildContext context, Animation<double> progress)
  builder;

  @override
  State<HoldDetector> createState() => _HoldDetectorState();
}

class _HoldDetectorState extends State<HoldDetector>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this);

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  bool _isInside(Offset position) {
    final box = context.findRenderObject()! as RenderBox;
    return (Offset.zero & box.size).contains(box.globalToLocal(position));
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    // A recognizer keeps the duration it was made with.
    key: ValueKey(widget.duration),
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      HoldGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<HoldGestureRecognizer>(
            () => HoldGestureRecognizer(duration: widget.duration),
            (recognizer) => recognizer
              ..isInside = _isInside
              ..onStart = (() => _progress
                ..duration = widget.duration
                ..forward(from: 0))
              ..onEnd = (() => _progress.value = 0)
              ..onHeld = () => widget.onHeld(),
          ),
    },
    child: widget.builder(context, _progress),
  );
}

/// Recognizes a finger resting on a button. Unlike a long press it allows the
/// finger to tremble or slide, as long as it does not leave the button.
class HoldGestureRecognizer extends PrimaryPointerGestureRecognizer {
  HoldGestureRecognizer({required Duration duration})
    : super(
        deadline: duration,
        preAcceptSlopTolerance: null,
        postAcceptSlopTolerance: null,
        allowedButtonsFilter: (buttons) => buttons == kPrimaryButton,
      );

  /// Whether a place on the screen is on the button.
  bool Function(Offset position)? isInside;
  VoidCallback? onStart;
  VoidCallback? onHeld;

  /// The finger was lifted or left the button, or was held long enough.
  VoidCallback? onEnd;

  @override
  String get debugDescription => 'hold';

  @override
  void addAllowedPointer(PointerDownEvent event) {
    final isFirst = state == GestureRecognizerState.ready;
    super.addAllowedPointer(event);
    if (isFirst) invokeCallback<void>('onStart', onStart!);
  }

  @override
  void handlePrimaryPointer(PointerEvent event) {
    if (event is PointerDownEvent) return;
    if (event is PointerMoveEvent && isInside!(event.position)) return;
    resolve(GestureDisposition.rejected);
    stopTrackingPointer(primaryPointer!);
  }

  @override
  void didExceedDeadline() {
    resolve(GestureDisposition.accepted);
    stopTrackingPointer(primaryPointer!);
    invokeCallback<void>('onHeld', onHeld!);
  }

  /// Every other recognizer giving up is not enough: only time counts.
  @override
  void acceptGesture(int pointer) {}

  /// Something else, such as scrolling, took over.
  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    if (pointer == primaryPointer) stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    super.didStopTrackingLastPointer(pointer);
    invokeCallback<void>('onEnd', onEnd!);
  }
}
