import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// On a touch screen, gives a control lower than [Tokens.touchTarget] that
/// much to be hit over, up and down, where the layout has no room for it to
/// be that tall: a slider, the clear key of a field. A tap just over or under
/// it lands on its edge. Nothing looks bigger or moves, and on desktop it
/// does nothing.
///
/// A box asks its children only about taps on itself. Where one between the
/// control and the room around it is as low as the control is, a
/// [TapRoom.around] on that box lets the tap in; it takes only those meant for
/// a control inside.
class TapRoom extends SingleChildRenderObjectWidget {
  const TapRoom({super.key, required Widget super.child}) : _around = false;

  const TapRoom.around({super.key, required Widget super.child})
    : _around = true;

  final bool _around;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapRoom(_around);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderTapRoom).around = _around;
}

class _RenderTapRoom extends RenderProxyBox {
  _RenderTapRoom(this.around);

  bool around;

  // inside the box, but on it
  static const _edge = 0.01;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final over = position.dy < 0;
    final reaches =
        TouchTarget.active &&
        (over || position.dy >= size.height) &&
        position.dx >= 0 &&
        position.dx < size.width;
    if (!reaches) return super.hitTest(result, position: position);
    final onEdge = Offset(position.dx, over ? 0 : size.height - _edge);
    final control = around ? _controlAt(onEdge) : this;
    if (control == null) return false;
    final middle = control
        .localToGlobal(control.size.center(Offset.zero), ancestor: this)
        .dy;
    if ((position.dy - middle).abs() > Tokens.touchTarget / 2) return false;
    return super.hitTest(result, position: onEdge);
  }

  // the control a tap at [onEdge] of this one lands on
  _RenderTapRoom? _controlAt(Offset onEdge) {
    final found = BoxHitTestResult();
    super.hitTest(found, position: onEdge);
    for (final entry in found.path) {
      if (entry.target case final _RenderTapRoom room when !room.around) {
        return room;
      }
    }
    return null;
  }
}
