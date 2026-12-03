import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Fades [child] by [opacity], as a [FadeTransition] does, but through a
/// colour filter on its layer rather than an opacity layer. Impeller hands an
/// opacity layer's alpha down to the shapes inside it, and a blurred shadow
/// cannot take it (it logs an error on every frame of the fade); a filtered
/// layer draws the child whole first and fades the result. At full opacity
/// there is no layer at all.
class LayerFade extends SingleChildRenderObjectWidget {
  const LayerFade({super.key, required this.opacity, super.child});

  final Animation<double> opacity;

  /// The filter that leaves each pixel at [alpha] of its own alpha.
  static ColorFilter filter(double alpha) =>
      ColorFilter.mode(Color.fromRGBO(0, 0, 0, alpha), BlendMode.dstIn);

  @override
  RenderLayerFade createRenderObject(BuildContext context) =>
      RenderLayerFade(opacity);

  @override
  void updateRenderObject(BuildContext context, RenderLayerFade renderObject) =>
      renderObject.opacity = opacity;
}

/// The render side of [LayerFade].
class RenderLayerFade extends RenderProxyBox {
  RenderLayerFade(this._opacity);

  Animation<double> _opacity;
  set opacity(Animation<double> value) {
    if (value == _opacity) return;
    if (attached) {
      _opacity.removeListener(_changed);
      value.addListener(_changed);
    }
    _opacity = value;
    _changed();
  }

  double get _alpha => _opacity.value.clamp(0.0, 1.0);

  // whether the last paint went through a layer
  bool _filtered = false;

  void _changed() {
    if (_filtered != (_alpha < 1)) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _opacity.addListener(_changed);
  }

  @override
  void detach() {
    _opacity.removeListener(_changed);
    super.detach();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _alpha < 1;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final alpha = _alpha;
    _filtered = alpha < 1;
    if (child == null || alpha == 0) {
      layer = null;
      return;
    }
    if (alpha == 1) {
      layer = null;
      context.paintChild(child, offset);
      return;
    }
    layer = context.pushColorFilter(
      offset,
      LayerFade.filter(alpha),
      super.paint,
      oldLayer: layer is ColorFilterLayer ? layer! as ColorFilterLayer : null,
    );
  }
}
