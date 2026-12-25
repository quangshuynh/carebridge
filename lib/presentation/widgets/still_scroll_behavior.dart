import 'package:material_ui/material_ui.dart';

/// How a long page scrolls whose parts come and go: only when someone
/// scrolls it.
class StillScrollBehavior extends MaterialScrollBehavior {
  const StillScrollBehavior();

  // A keyboard on the screen would go on hiding half of the page.
  @override
  ScrollViewKeyboardDismissBehavior getKeyboardDismissBehavior(
    BuildContext context,
  ) => ScrollViewKeyboardDismissBehavior.onDrag;

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      _StillScrollPhysics(parent: super.getScrollPhysics(context));
}

/// Leaves a page that got shorter where it is, with empty space below it
/// until it is scrolled. Otherwise all of it would move under the finger.
class _StillScrollPhysics extends ScrollPhysics {
  const _StillScrollPhysics({super.parent});

  /// How much of the screen may be left empty. It is more only when the
  /// device was turned, and then the end of the page is shown instead.
  static const _mostEmpty = 2 / 3;

  @override
  _StillScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      _StillScrollPhysics(parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final empty = newPosition.pixels - newPosition.maxScrollExtent;
    return empty > newPosition.viewportDimension * _mostEmpty
        ? newPosition.maxScrollExtent
        : newPosition.pixels;
  }

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) => position is ScrollPosition && !position.isScrollingNotifier.value
      ? null
      : super.createBallisticSimulation(position, velocity);
}
