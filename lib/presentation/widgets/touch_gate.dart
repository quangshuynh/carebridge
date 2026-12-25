import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Lets no touch through that begins while [isClosed], however late the
/// finger is lifted. It is asked as the finger comes down.
class TouchGate extends SingleChildRenderObjectWidget {
  const TouchGate({required this.isClosed, super.child, super.key});
  final ValueGetter<bool> isClosed;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTouchGate(isClosed);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTouchGate).isClosed = isClosed;
}

class _RenderTouchGate extends RenderProxyBox {
  _RenderTouchGate(this.isClosed);
  ValueGetter<bool> isClosed;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      !isClosed() && super.hitTest(result, position: position);
}
