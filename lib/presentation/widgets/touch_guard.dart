import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../domain/preferences/preferences.dart';

/// Takes no touches for a moment after it appears, so the second tap of a
/// double tap never lands on what has just come up under the finger.
class TouchGuard extends StatefulWidget {
  const TouchGuard({required this.child, super.key});
  final Widget child;

  @override
  State<TouchGuard> createState() => _TouchGuardState();
}

class _TouchGuardState extends State<TouchGuard> {
  bool _isNew = true;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      RepeatPause.standard.duration,
      () => setState(() => _isNew = false),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      AbsorbPointer(absorbing: _isNew, child: widget.child);
}
