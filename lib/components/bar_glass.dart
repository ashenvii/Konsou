import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// What shows through glass over the page: blurred, then a little more
/// saturated, as CSS's saturate() does it. The Detail page's stuck bar and
/// the keys floating over its top stand on it.
final ImageFilter barGlassFilter = () {
  const s = Tokens.barSaturate;
  return ImageFilter.compose(
    outer: const ColorFilter.matrix([
      0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, 0, 0, //
      0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s, 0, 0, //
      0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s, 0, 0, //
      0, 0, 0, 1, 0,
    ]),
    inner: ImageFilter.blur(
      sigmaX: Tokens.barBlur,
      sigmaY: Tokens.barBlur,
      tileMode: TileMode.clamp,
    ),
  );
}();

/// A key's ground of the stuck bar's glass, for a key floating over the
/// page's art: the page blurred under the rail fill, a faint light edge
/// round it, so the key reads over any cover. On a touch screen it is as big as
/// the key is drawn, not as what a finger can hit.
class GlassKeyGround extends StatelessWidget {
  const GlassKeyGround({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(
        child: Padding(
          padding: EdgeInsets.all(TouchTarget.overhang),
          child: ClipRRect(
            borderRadius: Tokens.keyCorners,
            child: BackdropFilter(
              filter: barGlassFilter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Tokens.railFill.withValues(
                    alpha: Tokens.barGlassAlpha,
                  ),
                  borderRadius: Tokens.keyCorners,
                  border: Border.all(color: Tokens.glassEdge),
                ),
              ),
            ),
          ),
        ),
      ),
      child,
    ],
  );
}
