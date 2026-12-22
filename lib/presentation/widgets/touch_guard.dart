import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../domain/preferences/preferences.dart';
import 'touch_gate.dart';

/// Takes no touches for a moment after [child] appears and after another page
/// or question comes up in front of [pages] or goes away. The second tap of a
/// double tap then never lands on what is suddenly under the finger. Screen
/// readers, keys, and switches do not wait.
class TouchGuard extends StatefulWidget {
  const TouchGuard({required this.child, this.pages, super.key});
  final Widget child;
  final PageChanges? pages;

  @override
  State<TouchGuard> createState() => _TouchGuardState();
}

class _TouchGuardState extends State<TouchGuard>
    with SingleTickerProviderStateMixin {
  /// Runs while no touches are taken.
  late final Ticker _pause;

  @override
  void initState() {
    super.initState();
    _pause = createTicker((elapsed) {
      if (elapsed >= RepeatPause.standard.duration) _pause.stop();
    });
    // What is there from the start takes no one by surprise.
    if (widget.pages case final pages?) {
      pages._onChange = _start;
    } else {
      _start();
    }
  }

  void _start() => _pause
    ..stop()
    ..start();

  @override
  void dispose() {
    widget.pages?._onChange = null;
    _pause.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TouchGate(isClosed: () => _pause.isActive, child: widget.child);
}

/// Tells a [TouchGuard] around a navigator that another page or question is
/// in front.
class PageChanges extends NavigatorObserver {
  VoidCallback? _onChange;

  @override
  void didChangeTop(Route<Object?> topRoute, Route<Object?>? previousTopRoute) {
    if (previousTopRoute != null) _onChange?.call();
  }
}
