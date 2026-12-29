import 'dart:ui' as ui show Gradient;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// A fill that runs from the first of [colors] at the top to the last at the
/// bottom, at [stops] when given.
class DownFade extends StatelessWidget {
  const DownFade({super.key, required this.colors, this.stops, this.child});

  final List<Color> colors;
  final List<double>? stops;
  final Widget? child;

  /// From nothing to [color] over a few even steps, starting and ending
  /// slowly, so neither end shows as a line.
  static List<Color> easeIn(Color color) => [
    for (var i = 0; i <= _steps; i++)
      color.withValues(alpha: Curves.easeInOutSine.transform(i / _steps)),
  ];

  static const _steps = 12;

  /// [easeIn] as a mask that hides at [clear] and shows [strength] of what is
  /// under it from [full] on. For [BlendMode.dstIn]: only its alpha counts.
  static Shader buildMask(Offset clear, Offset full, {double strength = 1}) =>
      ui.Gradient.linear(
        clear,
        full,
        [
          for (final color in easeIn(Tokens.ground))
            color.withValues(alpha: color.a * strength),
        ],
        [for (var i = 0; i <= _steps; i++) i / _steps],
      );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ),
    ),
    child: child,
  );
}
