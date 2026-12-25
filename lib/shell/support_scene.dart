import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'old_house.dart';
import 'scene_shapes.dart';

/// Where the Support picture is shown: a phone's panel, the panel of a phone on
/// its side, or the page on a PC.
enum SupportSceneShape { up, side, wide }

/// The picture behind the Support page: the old house at night under the moon.
/// It moves in slowly while the lights flicker on, then only petals fall. With
/// animations off it is still, lit, and without petals.
class SupportScene extends StatefulWidget {
  const SupportScene({super.key, required this.shape});

  final SupportSceneShape shape;

  @override
  State<SupportScene> createState() => _SupportSceneState();
}

class _SupportSceneState extends State<SupportScene>
    with TickerProviderStateMixin {
  late final _open = AnimationController(
    vsync: this,
    duration: Tokens.nightOpen,
  );
  late final _nearness = CurvedAnimation(
    parent: _open,
    curve: const Cubic(0.2, 0.7, 0.2, 1),
  );
  late final _distance = Tween(begin: 1.12, end: 1.0).animate(_nearness);
  late final _light = _open.drive(_flicker);
  late final _fall = createTicker(
    (elapsed) => _seconds.value =
        _start + elapsed.inMicroseconds / Duration.microsecondsPerSecond,
  );
  late final _seconds = ValueNotifier(_start);
  // the petals are somewhere else on every visit
  final _start = Random().nextDouble() * 1000;

  // what the lights do once their wait is over
  static final _flicker =
      TweenSequence([
        _step(0, 0.7, 18),
        _step(0.7, 0.15, 8),
        _step(0.15, 0.9, 19),
        _step(0.9, 0.6, 10),
        _step(0.6, 1, 45),
      ]).chain(
        CurveTween(
          curve: Interval(
            Tokens.nightLampWait.inMilliseconds /
                Tokens.nightOpen.inMilliseconds,
            (Tokens.nightLampWait + Tokens.nightLampTime).inMilliseconds /
                Tokens.nightOpen.inMilliseconds,
          ),
        ),
      );

  static TweenSequenceItem<double> _step(
    double from,
    double to,
    double share,
  ) => TweenSequenceItem(
    tween: Tween(begin: from, end: to).chain(CurveTween(curve: Curves.ease)),
    weight: share,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _open.value = 1;
      _fall.stop();
    } else if (!_fall.isActive) {
      _open.forward();
      _fall.start();
    }
  }

  @override
  void dispose() {
    _fall.dispose();
    _seconds.dispose();
    _nearness.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final layout = _layouts[widget.shape]!;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ScaleTransition(
            scale: _distance,
            // near the house's feet
            alignment: const Alignment(0.4, 0.5),
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: CustomPaint(
                    isComplex: true,
                    painter: _NightPainter(layout),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    isComplex: true,
                    painter: _HousePainter(layout, _light),
                  ),
                ),
              ],
            ),
          ),
          if (!MediaQuery.disableAnimationsOf(context))
            RepaintBoundary(
              child: CustomPaint(painter: _PetalPainter(layout, _seconds)),
            ),
        ],
      ),
    );
  }
}

/// Where everything is at the size a shape was drawn at: [wide] by [tall], the
/// moon, the ground's line, the house's left foot and the sizes of both.
class _Layout {
  const _Layout({
    required this.wide,
    required this.tall,
    required this.moon,
    required this.moonRadius,
    required this.ground,
    required this.house,
    required this.houseScale,
    required this.branchScale,
    required this.petals,
    this.fall,
  });

  final double wide;
  final double tall;
  final Offset moon;
  final double moonRadius;
  final double ground;
  final double house;
  final double houseScale;
  final double branchScale;
  final int petals;

  /// How far down the petals go when that is not the whole picture. Such a
  /// picture has its words under it, so it is never scaled and its ground
  /// stays where they begin.
  final double? fall;

  _Place placeIn(Size size) {
    final fixed = fall != null;
    final scale = fixed ? 1.0 : min(size.width / wide, size.height / tall);
    final width = size.width / scale;
    final height = size.height / scale;
    // the house keeps its share of the width, and the moon its place over it
    final middle = house + 36 * houseScale;
    final along = (width - wide) * middle / wide;
    final down = fixed ? 1.0 : height / tall;
    return (
      scale: scale,
      size: Size(width, height),
      moon: Offset(moon.dx + along, moon.dy * down),
      ground: ground * down,
      house: house + along,
    );
  }
}

typedef _Place = ({
  double scale,
  Size size,
  Offset moon,
  double ground,
  double house,
});

const _layouts = {
  SupportSceneShape.up: _Layout(
    wide: 360,
    tall: 736,
    moon: Offset(276, 84),
    moonRadius: 26,
    ground: Tokens.supportWordsTop,
    house: 96,
    houseScale: 2.3,
    branchScale: 1.25,
    petals: 12,
    fall: 420,
  ),
  // drawn 336 high, but a phone 360 high shows 316 of it under its top
  SupportSceneShape.side: _Layout(
    wide: 780,
    tall: 316,
    moon: Offset(650, 64),
    moonRadius: 24,
    ground: 262,
    house: 530,
    houseScale: 2.6,
    branchScale: 1,
    petals: 14,
  ),
  SupportSceneShape.wide: _Layout(
    wide: 1232,
    tall: 756,
    moon: Offset(960, 150),
    moonRadius: 54,
    ground: 610,
    house: 700,
    houseScale: 5.4,
    branchScale: 2.6,
    petals: 22,
  ),
};

/// The same number from 0 to 1 for the same [n], every time.
double _luck(double n) {
  final value = sin(n * 127.1) * 43758.5;
  return value - value.floor();
}

const _haze = [0.0, 0.45, 1.0];
const _unit = Rect.fromLTWH(0, 0, 1, 1);

// one unit large and stretched on the canvas, so no size needs its own
Paint _unitGlow(List<Color> colors, List<double> stops) =>
    Paint()..shader = ui.Gradient.radial(Offset.zero, 1, colors, stops);

final _sky = Paint()
  ..shader = ui.Gradient.linear(
    Offset.zero,
    const Offset(0, 1),
    const [Tokens.nightSkyTop, Tokens.nightSkyMiddle, Tokens.nightSkyLow],
    const [0, 0.55, 1],
  );
final _moonGlow = _unitGlow(const [
  Tokens.nightMoonGlow,
  Tokens.nightMoonHaze,
  Tokens.nightMoonEdge,
], _haze);
final _moon = buildFill(Tokens.nightMoon);
final _moonMark = buildFill(Tokens.nightMoonMark);
final _ground = buildFill(Tokens.nightGround);

/// Sky, stars, moon, hills and ground.
class _NightPainter extends CustomPainter {
  const _NightPainter(this.layout);

  final _Layout layout;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final place = layout.placeIn(size);
    final (:scale, size: Size(:width, :height), :moon, :ground, house: _) =
        place;
    canvas
      ..save()
      ..scale(scale)
      ..save()
      ..scale(width, ground + 40)
      ..drawRect(_unit, _sky)
      ..restore();
    for (var i = 0; i < (width * ground / 5200).round(); i++) {
      canvas.drawCircle(
        Offset(_luck(i + 1) * width, _luck(i + 99) * ground * 0.8),
        0.4 + _luck(i + 7) * 0.9,
        buildFill(Tokens.ink.withValues(alpha: 0.2 + _luck(i + 31) * 0.6)),
      );
    }

    drawAt(canvas, moon.dx, moon.dy, scale: layout.moonRadius, () {
      canvas
        ..save()
        ..scale(4)
        ..drawCircle(Offset.zero, 1, _moonGlow)
        ..restore()
        ..drawCircle(Offset.zero, 1, _moon)
        ..drawCircle(const Offset(-0.35, -0.2), 0.2, _moonMark)
        ..drawCircle(const Offset(0.25, 0.35), 0.28, _moonMark)
        ..drawCircle(const Offset(0.3, -0.45), 0.12, _moonMark);
    });

    _paintHill(canvas, place, 16, 7, width / 7, Tokens.nightHillFar);
    _paintHill(canvas, place, 6, 4, width / 11, Tokens.nightHillMiddle, 7);
    _paintHill(canvas, place, 1, 1.5, width / 9, Tokens.nightHillNear, 11);
    canvas
      ..drawRect(Rect.fromLTRB(0, ground - 2, width, height), _ground)
      ..restore();
  }

  /// A hill [rise] over the ground that rolls by [swell], a roll [length]
  /// long, with firs about [trees] high on it. The three heights are in the
  /// house's own measure.
  void _paintHill(
    Canvas canvas,
    _Place place,
    double rise,
    double swell,
    double length,
    Color color, [
    double trees = 0,
  ]) {
    final step = layout.houseScale;
    final width = place.size.width;
    final top = place.ground - step * rise;
    // the same firs at every size, or they would jump as the window is pulled
    final seed = layout.ground - step * rise;
    final hill = Path()..moveTo(0, place.ground);
    final firs = Path();
    for (var x = 0.0; x <= width + 20; x += 10) {
      final y =
          top -
          step * swell * (sin(x / length) + 0.5 * sin(x / length * 2.3 + 1));
      hill.lineTo(x, y);
      if (trees == 0 || _luck(x + seed) <= 0.35) continue;
      final fir = step * trees * (0.6 + _luck(x * 3 + seed) * 0.9);
      for (var i = 0; i < 3; i++) {
        final half = fir * (0.32 - 0.06 * i);
        final foot = y + 2 - fir * i * 0.42;
        firs
          ..moveTo(x - half, foot)
          ..lineTo(x, y - fir * (0.85 + i * 0.38))
          ..lineTo(x + half, foot)
          ..close();
      }
    }
    hill
      ..lineTo(width + 20, place.ground)
      ..close()
      ..addPath(firs, Offset.zero);
    canvas.drawPath(hill, buildFill(color));
  }

  @override
  bool shouldRepaint(_NightPainter old) => old.layout != layout;
}

final _houseGlow = _unitGlow(
  const [Tokens.nightGlow, Tokens.nightGlowHaze, Tokens.nightGlowEdge],
  const [0, 0.4, 1],
);
final _windowLight = Paint()
  ..shader = ui.Gradient.linear(
    const Offset(0, -11),
    const Offset(0, -2.4),
    const [Tokens.nightWindowTop, Tokens.nightWindowLow],
  );
// between the bars of the large window, and the small one
final _panes = buildPath(
  'M12,-11H18.2V-7H12ZM19.3,-11H24.6V-7H19.3ZM25.7,-11H31V-7H25.7Z'
  'M32.1,-11H38V-7H32.1ZM12,-6.1H18.2V-2.4H12ZM19.3,-6.1H24.6V-2.4H19.3Z'
  'M25.7,-6.1H31V-2.4H25.7ZM32.1,-6.1H38V-2.4H32.1ZM56,-10H61.5V-5H56Z',
);
final _limbs = buildPath(
  'M-6,-4C18,1.333 38.667,7 56,13C73.333,19 94,20.333 118,17'
  'M52,11C66.667,18.333 80,27.333 92,38',
);
final _wood = buildLine(Tokens.nightWood, 4.5);

const _light = Tokens.nightPetalLight;
const _petal = Tokens.nightPetal;
const _dark = Tokens.nightPetalDark;
const _plain = BlossomKind.plain;
const _blossoms = [
  Blossom(_plain, 23, 23, 8, 12, _petal, (21, 2), (24, 12)),
  Blossom(_plain, 49, 31, 9.5, -14, _light, (44, 9), (50, 16)),
  Blossom(_plain, 74, 27, 7, 30, _petal, (70, 15), (76, 18)),
  Blossom(_plain, 107, 27, 6, 60, _light, (104, 17), (108, 20)),
  Blossom(_plain, 90, 48, 7.5, -30, _petal, (90, 36), (92, 42)),
  Blossom(_plain, 36, 12, 5.5, 80, _dark),
  Blossom(_plain, 62, 9, 5, 20, _dark),
];

/// The house, its light on the ground and in the windows, and the branch.
class _HousePainter extends CustomPainter {
  const _HousePainter(this.layout, this.light) : super(repaint: light);

  final _Layout layout;
  final Animation<double> light;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final place = layout.placeIn(size);
    final strength = Tokens.ink.withValues(alpha: light.value);
    _houseGlow.color = strength;
    _windowLight.color = strength;
    void glow(double x, double y, double across, double down) => canvas
      ..save()
      ..translate(x, y)
      ..scale(across, down)
      ..drawCircle(Offset.zero, 1, _houseGlow)
      ..restore();

    canvas
      ..save()
      ..scale(place.scale);
    drawAt(canvas, place.house, place.ground, scale: layout.houseScale, () {
      glow(28.8, -7, 75, 46);
      glow(25.92, 4, 46, 7);
      drawOldHouse(canvas, lit: false, near: true);
      canvas.drawPath(_panes, _windowLight);
    });
    drawAt(canvas, 0, 0, scale: layout.branchScale, () {
      canvas.drawPath(_limbs, _wood);
      drawBlossoms(canvas, _blossoms);
    });
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HousePainter old) =>
      old.layout != layout || old.light != light;
}

// rounded like a petal: pointed at one corner, nearly so at the next
final _petalShape = RRect.fromLTRBAndCorners(
  -4.5,
  -4.5,
  4.5,
  4.5,
  topLeft: const Radius.circular(7.2),
  bottomRight: const Radius.circular(7.2),
  bottomLeft: const Radius.circular(1.8),
);
final _sway = TweenSequence([
  for (final (from, to) in const [
    (0.0, 26.0),
    (26.0, -8.0),
    (-8.0, 34.0),
    (34.0, 0.0),
  ])
    TweenSequenceItem(
      tween: Tween(begin: from, end: to),
      weight: 1,
    ),
]);

/// The petals in the air at this moment.
class _PetalPainter extends CustomPainter {
  const _PetalPainter(this.layout, this.seconds) : super(repaint: seconds);

  final _Layout layout;
  final ValueListenable<double> seconds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final place = layout.placeIn(size);
    final bottom = (layout.fall ?? place.size.height) + 40;
    final paint = Paint();
    canvas
      ..save()
      ..scale(place.scale);
    for (var i = 0; i < layout.petals; i++) {
      final time = 9 + _luck(i + 11) * 8;
      final way = (seconds.value + _luck(i + 13) * 16) / time % 1;
      final scale = 0.6 + _luck(i + 8) * 0.8;
      final left = _luck(i + 3) * place.size.width * 0.9;
      // a small one ends its way over the ground, so it fades there
      final alpha = 0.75 * min(1, (1 - way) / 0.12);
      drawAt(
        canvas,
        left +
            4.5 +
            _sway.transform(way) +
            (60 + _luck(i + 5) * 120) * way * scale,
        4.5 + (-40 + (bottom + 40) * way) * scale,
        turn: 560 * way,
        scale: scale,
        () => canvas.drawRRect(
          _petalShape,
          paint..color = Tokens.nightPetal.withValues(alpha: alpha),
        ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PetalPainter old) =>
      old.layout != layout || old.seconds != seconds;
}
