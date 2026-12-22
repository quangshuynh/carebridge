import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// The ring around what a keyboard or switch is on.
final focusRing = find.byWidgetPredicate(
  (widget) => switch (widget.key) {
    ValueKey<String>(:final value) => const {
      'focus-ring',
      'choice-focus-ring',
      'stop-focus-ring',
    }.contains(value),
    _ => false,
  },
);

/// The part of the screen in which [box] is painted.
Rect _paintedArea(WidgetTester tester, RenderObject box) {
  var area =
      Offset.zero & (tester.view.physicalSize / tester.view.devicePixelRatio);
  var child = box;
  while (child.parent != null) {
    final parent = child.parent!;
    final clip = parent.describeApproximatePaintClip(child);
    if (clip != null) {
      area = area.intersect(
        MatrixUtils.transformRect(parent.getTransformTo(null), clip),
      );
    }
    child = parent;
  }
  return area.inflate(0.01);
}

/// Checks that there is one ring, that no part of it is cut off, and returns
/// where it is.
Rect expectWholeRing(WidgetTester tester, String where) {
  expect(focusRing, findsOneWidget, reason: '$where shows where it is');
  final ring = tester.getRect(focusRing);
  expect(
    _paintedArea(tester, tester.renderObject(focusRing)).intersect(ring),
    ring,
    reason: '$where: the ring at $ring is whole',
  );
  return ring;
}

/// Goes on to the next control with a keyboard. False once it has left the
/// app after the last one.
Future<bool> pressTab(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.pumpAndSettle();
  return FocusManager.instance.primaryFocus is! FocusScopeNode;
}
