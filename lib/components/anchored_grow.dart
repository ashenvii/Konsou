import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'layer_fade.dart';
import 'popover_placement.dart';
import 'touch_target.dart';

/// Lays a popover out next to its anchor by [place], as [AnchoredLayout] does,
/// and grows it out of the anchor as [shown] runs from 0 to 1: it scales up
/// from [Tokens.popoverGrowScale] about the point of its edge nearest the
/// anchor, and fades in over the first [Tokens.popoverFadeShare] of the way.
/// Leaving runs the same path back. Under a finger its words do not change
/// size: it fades in as it moves [_step] away from the anchor. One that
/// [slides] comes up from under the area's foot instead. Only the layer moves
/// and fades; nothing is laid out or painted again per frame. It keeps clear of
/// [bars] at the area's edges and is never taller than what they leave.
class AnchoredGrow extends SingleChildRenderObjectWidget {
  const AnchoredGrow({
    super.key,
    required this.anchor,
    required this.gap,
    required this.place,
    this.bars = EdgeInsets.zero,
    this.slides = false,
    required this.pixelRatio,
    required this.shown,
    required super.child,
  });

  /// Device pixels a point: it rests on whole ones, so its edges and pictures
  /// are sharp.
  final double pixelRatio;

  final bool slides;

  final Rect anchor;
  final double gap;
  final Placer place;
  final EdgeInsets bars;

  /// 0 gone, 1 shown; a spring, so it can run a little past either end.
  final Animation<double> shown;

  @override
  RenderAnchoredGrow createRenderObject(BuildContext context) =>
      RenderAnchoredGrow(
        anchor: anchor,
        gap: gap,
        place: place,
        bars: bars,
        slides: slides,
        pixelRatio: pixelRatio,
        shown: shown,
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
      ..bars = bars
      ..slides = slides
      ..pixelRatio = pixelRatio
      ..shown = shown;
  }
}

/// The render side of [AnchoredGrow].
class RenderAnchoredGrow extends RenderShiftedBox {
  RenderAnchoredGrow({
    required this._anchor,
    required this._gap,
    required this._place,
    required this._bars,
    required this._slides,
    required this._pixelRatio,
    required this._shown,
  }) : super(null);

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

  EdgeInsets _bars;
  set bars(EdgeInsets value) {
    if (value == _bars) return;
    _bars = value;
    markNeedsLayout();
  }

  bool _slides;
  set slides(bool value) {
    if (value == _slides) return;
    _slides = value;
    markNeedsLayout();
  }

  double _pixelRatio;
  set pixelRatio(double value) {
    if (value == _pixelRatio) return;
    _pixelRatio = value;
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

  // and which way it moves from the anchor under a finger; nowhere when it
  // lies over it
  Offset _away = Offset.zero;
  static const _step = Tokens.space2;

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
    child.layout(
      BoxConstraints.loose(_bars.deflateSize(size)),
      parentUsesSize: true,
    );
    final spot = placeWithin(_bars, _place)(
      anchor: _anchor,
      child: child.size,
      area: size,
      gap: _gap,
    );
    // on whole pixels, so its edges and lines are sharp wherever the anchor
    // is. A sheet goes down to the next one, so no gap shows at the window's
    // foot; a hair over a whole one is only rounding
    final at =
        Offset(
          (spot.dx * _pixelRatio).roundToDouble(),
          _slides
              ? (spot.dy * _pixelRatio - 0.01).ceilToDouble()
              : (spot.dy * _pixelRatio).roundToDouble(),
        ) /
        _pixelRatio;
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
    _away = _anchor.bottom < box.top + 1
        ? const Offset(0, 1)
        : _anchor.top > box.bottom - 1
        ? const Offset(0, -1)
        : _anchor.right < box.left + 1
        ? const Offset(1, 0)
        : _anchor.left > box.right - 1
        ? const Offset(-1, 0)
        : Offset.zero;
  }

  Matrix4 _matrix() {
    if (_slides) {
      final under = 1 - _shown.value.clamp(0.0, 1.0);
      return Matrix4.translationValues(0, under * child!.size.height, 0);
    }
    if (TouchTarget.active) {
      final back = _away * (_step * (_shown.value - 1));
      return Matrix4.translationValues(back.dx, back.dy, 0);
    }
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
    final alpha = _slides
        ? 1.0
        : (_shown.value / Tokens.popoverFadeShare).clamp(0.0, 1.0);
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
        (context, offset) => context.paintChild(child, offset),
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
