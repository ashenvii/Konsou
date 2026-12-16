import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'layer_fade.dart';
import 'popover_placement.dart';

/// Lays a popover out next to its anchor by [place], as [AnchoredLayout]
/// does, and grows it out of the anchor as [shown] runs from 0 to 1: it scales
/// up from [Tokens.popoverGrowScale] about the point of its edge nearest the
/// anchor, and fades in over the first [Tokens.popoverFadeShare] of the way.
/// Leaving runs the same path back. Only the layer moves and fades; nothing
/// is laid out or painted again per frame. With [arrow] it stands
/// [Tokens.popoverArrowHeight] further off and points at the anchor's centre
/// from the edge that faces it, as a popover of controls does.
class AnchoredGrow extends SingleChildRenderObjectWidget {
  const AnchoredGrow({
    super.key,
    required this.anchor,
    required this.gap,
    required this.place,
    required this.shown,
    required super.child,
    this.arrow = false,
  });

  final Rect anchor;
  final bool arrow;
  final double gap;
  final Placer place;

  /// 0 gone, 1 shown; a spring, so it can run a little past either end.
  final Animation<double> shown;

  @override
  RenderAnchoredGrow createRenderObject(BuildContext context) =>
      RenderAnchoredGrow(
        anchor: anchor,
        gap: gap,
        place: place,
        shown: shown,
        arrow: arrow,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderAnchoredGrow renderObject,
  ) {
    renderObject
      ..anchor = anchor
      ..gap = gap
      ..place = place
      ..shown = shown
      ..arrow = arrow;
  }
}

/// The render side of [AnchoredGrow].
class RenderAnchoredGrow extends RenderShiftedBox {
  RenderAnchoredGrow({
    required this._anchor,
    required this._gap,
    required this._place,
    required this._shown,
    this._arrow = false,
  }) : super(null);

  bool _arrow;
  set arrow(bool value) {
    if (value == _arrow) return;
    _arrow = value;
    markNeedsLayout();
  }

  // where the arrow's tip is, in the popover's own coordinates, and whether
  // it points up from the top edge (the popover is under its anchor); null
  // with no arrow, or a popover beside its anchor
  Offset? _tip;
  bool _up = true;

  Rect _anchor;
  set anchor(Rect value) {
    if (value == _anchor) return;
    _anchor = value;
    markNeedsLayout();
  }

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  Placer _place;
  set place(Placer value) {
    if (value == _place) return;
    _place = value;
    markNeedsLayout();
  }

  Animation<double> _shown;
  set shown(Animation<double> value) {
    if (value == _shown) return;
    if (attached) {
      _shown.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _shown = value;
    markNeedsPaint();
  }

  final _fade = LayerHandle<ColorFilterLayer>();
  final _transform = LayerHandle<TransformLayer>();

  // where it grows from, in its own coordinates
  Offset _origin = Offset.zero;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _shown.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _shown.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _fade.layer = null;
    _transform.layer = null;
    super.dispose();
  }

  @override
  bool get alwaysNeedsCompositing => child != null;

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null) return;
    child.layout(constraints.loosen(), parentUsesSize: true);
    final at = _place(
      anchor: _anchor,
      child: child.size,
      area: size,
      gap: _gap + (_arrow ? Tokens.popoverArrowHeight : 0),
    );
    (child.parentData! as BoxParentData).offset = at;
    final box = at & child.size;
    // the anchor's centre held inside the popover: the nearest point of its
    // edge when the anchor is outside it
    _origin =
        Offset(
          _anchor.center.dx.clamp(box.left, box.right),
          _anchor.center.dy.clamp(box.top, box.bottom),
        ) -
        at;
    _tip = null;
    if (!_arrow) return;
    final under = box.top >= _anchor.bottom;
    if (!under && box.bottom > _anchor.top) return;
    _up = under;
    // kept off the rounded corners
    final inset = Tokens.wellRadius + Tokens.popoverArrowWidth / 2;
    final x = _anchor.center.dx.clamp(box.left + inset, box.right - inset);
    _tip = Offset(
      x - at.dx,
      under
          ? -Tokens.popoverArrowHeight
          : box.height + Tokens.popoverArrowHeight,
    );
  }

  // the panel's fill over its own edge where the two meet, and the edge
  // along the two slants
  void _paintArrow(Canvas canvas, Offset offset) {
    final tip = _tip;
    if (tip == null) return;
    final x = offset.dx + tip.dx;
    final half = Tokens.popoverArrowWidth / 2;
    final peak = offset.dy + tip.dy;
    final edge = _up
        ? peak + Tokens.popoverArrowHeight
        : peak - Tokens.popoverArrowHeight;
    // one pixel into the panel, over the edge line under the base
    final base = _up ? edge + 1 : edge - 1;
    canvas
      ..drawPath(
        Path()
          ..moveTo(x - half, base)
          ..lineTo(x, peak)
          ..lineTo(x + half, base)
          ..close(),
        Paint()..color = Tokens.panelFill,
      )
      ..drawPath(
        Path()
          ..moveTo(x - half, edge)
          ..lineTo(x, peak)
          ..lineTo(x + half, edge),
        Paint()
          ..color = Tokens.panelEdge
          ..style = PaintingStyle.stroke,
      );
  }

  Matrix4 _matrix() {
    final scale =
        Tokens.popoverGrowScale + (1 - Tokens.popoverGrowScale) * _shown.value;
    return Matrix4.identity()
      ..translateByDouble(_origin.dx, _origin.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-_origin.dx, -_origin.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    final at = offset + (child.parentData! as BoxParentData).offset;
    final alpha = (_shown.value / Tokens.popoverFadeShare).clamp(0.0, 1.0);
    if (alpha == 0) {
      _fade.layer = null;
      _transform.layer = null;
      return;
    }
    void grown(PaintingContext context, Offset offset) {
      _transform.layer = context.pushTransform(
        needsCompositing,
        offset,
        _matrix(),
        (context, offset) {
          context.paintChild(child, offset);
          _paintArrow(context.canvas, offset);
        },
        oldLayer: _transform.layer,
      );
    }

    if (alpha == 1) {
      _fade.layer = null;
      grown(context, at);
      return;
    }
    // faded through a filter, not an opacity layer: the keys inside cast
    // blurred shadows, which Impeller cannot fade by handing the alpha down
    _fade.layer = context.pushColorFilter(
      at,
      LayerFade.filter(alpha),
      grown,
      oldLayer: _fade.layer,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = (child.parentData! as BoxParentData).offset;
    transform
      ..translateByDouble(offset.dx, offset.dy, 0, 1)
      ..multiply(_matrix());
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    final offset = (child.parentData! as BoxParentData).offset;
    return result.addWithPaintTransform(
      transform: Matrix4.translationValues(offset.dx, offset.dy, 0)
        ..multiply(_matrix()),
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }
}
