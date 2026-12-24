import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// On a touch screen, sends a tap near a small key at the start or the end of
/// [child] to that key, over at least [Tokens.touchTarget] square, where a
/// line too low for the finger holds it. Nothing looks bigger, and on desktop
/// it does nothing.
class TapReach extends SingleChildRenderObjectWidget {
  const TapReach({
    super.key,
    required this.fromFoot,
    this.start,
    this.end,
    required Widget super.child,
  });

  /// How far the keys' middle stands above [child]'s foot.
  final double fromFoot;

  /// How far the first key's middle stands from the left edge; null for none.
  final double? start;

  /// How far the last key's middle stands from the right edge; null for none.
  final double? end;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderTapReach(fromFoot, start, end);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderTapReach)
      ..fromFoot = fromFoot
      ..start = start
      ..end = end;
  }
}

class _RenderTapReach extends RenderProxyBox {
  _RenderTapReach(this.fromFoot, this.start, this.end);

  double fromFoot;
  double? start;
  double? end;

  Offset _reach(Offset at) {
    if (!TouchTarget.active) return at;
    final y = size.height - fromFoot;
    for (final x in [?start, if (end case final end?) size.width - end]) {
      final key = Offset(x, y);
      final zone = Rect.fromCenter(
        center: key,
        width: Tokens.touchTarget,
        height: Tokens.touchTarget,
      );
      // past the edge there is nothing to hit, so the zone moves in
      final within = zone.shift(
        Offset(
          x < zone.width / 2
              ? -zone.left
              : zone.right > size.width
              ? size.width - zone.right
              : 0,
          zone.bottom > size.height ? size.height - zone.bottom : 0,
        ),
      );
      if (within.contains(at)) return key;
    }
    return at;
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      super.hitTest(result, position: _reach(position));
}
