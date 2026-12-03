import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'spring_to.dart';

/// A picture with its colour taken out and dimmed to half while [on], back to
/// full colour when it turns off, on the same spring as the quick panel and
/// its dim, so they come and go together.
class Faded extends StatelessWidget {
  const Faded({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  // the share of each channel in a grey of the same lightness
  static const _redShare = 0.2126;
  static const _greenShare = 0.7152;
  static const _blueShare = 0.0722;
  static const _dim = 0.5;

  static List<double> _matrix(double fade) {
    double mix(double from, double to) => from + (to - from) * fade;
    List<double> channel(int index) {
      final keep = [0.0, 0.0, 0.0]..[index] = 1.0;
      return [
        mix(keep[0], _redShare * _dim),
        mix(keep[1], _greenShare * _dim),
        mix(keep[2], _blueShare * _dim),
        0,
        0,
      ];
    }

    return [...channel(0), ...channel(1), ...channel(2), 0, 0, 0, 1, 0];
  }

  @override
  Widget build(BuildContext context) {
    return SpringTo(
      value: on ? 1 : 0,
      response: on ? Tokens.popoverOpenResponse : Tokens.popoverCloseResponse,
      child: child,
      // one widget at every fade, so the cover is not remounted on every
      // hover; at no fade it draws with no layer of its own
      builder: (context, fade, child) =>
          _FadeFilter(fade: fade.clamp(0.0, 1.0), child: child),
    );
  }
}

// a colour filter that is not there at no fade: a filtered layer costs an
// offscreen pass per cover per frame, and every grid card has one
class _FadeFilter extends SingleChildRenderObjectWidget {
  const _FadeFilter({required this.fade, super.child});

  final double fade;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFadeFilter(fade);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderFadeFilter).fade = fade;
}

class _RenderFadeFilter extends RenderProxyBox {
  _RenderFadeFilter(this._fade);

  double _fade;
  set fade(double value) {
    if (value == _fade) return;
    final filtered = _fade > 0;
    _fade = value;
    if (filtered != (value > 0)) markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => child != null && _fade > 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_fade <= 0) {
      layer = null;
      context.paintChild(child, offset);
      return;
    }
    layer = context.pushColorFilter(
      offset,
      ColorFilter.matrix(Faded._matrix(_fade)),
      super.paint,
      oldLayer: layer is ColorFilterLayer ? layer! as ColorFilterLayer : null,
    );
  }
}
