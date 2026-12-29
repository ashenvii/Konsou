import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'saturation.dart';
import 'touch_target.dart';

/// What shows through glass over the page: blurred, then a little more
/// saturated. The Detail page's stuck bar and the keys floating over its top
/// stand on it.
final ImageFilter barGlassFilter = buildBarGlass(1);

/// [barGlassFilter] part of the way in, from 0 to 1. Only how much of it shows
/// changes: a blur that grows is worked out anew on every frame.
ImageFilter buildBarGlass(double share) => ImageFilter.compose(
  outer: buildSaturation(Tokens.barSaturate, alpha: share),
  inner: _barBlur,
);

final _barBlur = ImageFilter.blur(
  sigmaX: Tokens.barBlur,
  sigmaY: Tokens.barBlur,
  tileMode: TileMode.clamp,
);

/// A key's ground of the stuck bar's glass, for a key floating over the
/// page's art: the page blurred under the rail fill, a faint light edge
/// round it, so the key reads over any cover. On a touch screen it is as big as
/// the key is drawn, not as what a finger can hit. [share] below 1 takes the
/// ground away under the key, which stays.
class GlassKeyGround extends StatelessWidget {
  const GlassKeyGround({super.key, required this.child, this.share = 1});

  final double share;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (share > 0)
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.all(TouchTarget.overhang),
            child: ClipRRect(
              borderRadius: Tokens.keyCorners,
              child: BackdropFilter(
                filter: share == 1 ? barGlassFilter : buildBarGlass(share),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Tokens.railFill.withValues(
                      alpha: Tokens.barGlassAlpha * share,
                    ),
                    borderRadius: Tokens.keyCorners,
                    border: Border.all(
                      color: Tokens.glassEdge.withValues(
                        alpha: Tokens.glassEdge.a * share,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      KeyedSubtree(key: const ValueKey('key'), child: child),
    ],
  );
}
