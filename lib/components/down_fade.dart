import 'package:flutter/widgets.dart';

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
