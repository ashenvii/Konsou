import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../components/in_front.dart';
import '../design/tokens.dart';
import 'old_house.dart';
import 'scene_shapes.dart';
import 'season_air.dart';
import 'season_tones.dart';

/// Where the Support picture is shown: a phone's panel, the panel of a phone on
/// its side, or the page on a PC.
enum SupportSceneShape { up, side, wide }

/// The picture behind the Support page: the old house at night under the moon.
/// It moves in slowly while the lights flicker on, then only what the season
/// has in the air moves. With animations off it is still, lit, and the air is
/// empty.
class SupportScene extends StatefulWidget {
  const SupportScene({
    super.key,
    required this.shape,
    this.season = SceneSeason.spring,
  });

  final SupportSceneShape shape;
  final SceneSeason season;

  @override
  State<SupportScene> createState() => _SupportSceneState();
}

class _SupportSceneState extends State<SupportScene>
    with TickerProviderStateMixin, InFront<SupportScene> {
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
        _from + elapsed.inMicroseconds / Duration.microsecondsPerSecond,
  );
  late final _seconds = ValueNotifier(_from);
  // where the air goes on from: somewhere else on every visit
  var _from = Random().nextDouble() * 1000;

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
  void onFrontChange() => _run();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _open.value = 1;
    } else if (_open.isDismissed) {
      _open.forward();
    }
    _run();
  }

  // the air waits while another window is in front, and goes on from there
  void _run() {
    final runs = isInFront && !MediaQuery.disableAnimationsOf(context);
    if (runs == _fall.isActive) return;
    if (runs) {
      _from = _seconds.value;
      _fall.start();
    } else {
      _fall.stop();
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
    final season = widget.season;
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
                    painter: _NightPainter(layout, season),
                  ),
                ),
                RepaintBoundary(
                  child: CustomPaint(
                    isComplex: true,
                    painter: _HousePainter(layout, season, _light),
                  ),
                ),
              ],
            ),
          ),
          if (!MediaQuery.disableAnimationsOf(context))
            RepaintBoundary(
              child: CustomPaint(
                painter: _AirPainter(layout, season, _seconds),
              ),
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
    required this.pieces,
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

  /// How many petals, leaves, flakes or fireflies are in the air.
  final int pieces;

  /// How far down the air goes when that is not the whole picture. Such a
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
    pieces: 12,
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
    pieces: 14,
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
    pieces: 22,
  ),
};

const _haze = [0.0, 0.45, 1.0];
const _unit = Rect.fromLTWH(0, 0, 1, 1);

// one unit large and stretched on the canvas, so no size needs its own
Paint _unitGlow(List<Color> colors, List<double> stops) =>
    Paint()..shader = ui.Gradient.radial(Offset.zero, 1, colors, stops);

// the paints of one season's night, built once
class _NightPaints {
  _NightPaints._(this.tones);

  factory _NightPaints.of(SceneSeason season) => _all[season]!;

  static final _all = {
    for (final season in SceneSeason.values)
      season: _NightPaints._(NightTones.of(season)),
  };

  final NightTones tones;

  late final sky = Paint()
    ..shader = ui.Gradient.linear(
      Offset.zero,
      const Offset(0, 1),
      tones.sky,
      const [0, 0.55, 1],
    );
  late final moonGlow = _unitGlow(tones.moonGlow, _haze);
  late final houseGlow = _unitGlow(tones.glow, const [0, 0.4, 1]);
  late final windowLight = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(0, -11),
      const Offset(0, -2.4),
      tones.window,
    );
}

// snow on the ground, bright at its edge and gone a little under it
final _snowGround = Paint()
  ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 1), [
    Tokens.nightFirSnow,
    Tokens.nightFirSnow.withValues(alpha: 0),
  ]);

/// Sky, stars, moon, hills and ground.
class _NightPainter extends CustomPainter {
  const _NightPainter(this.layout, this.season);

  final _Layout layout;
  final SceneSeason season;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final paints = _NightPaints.of(season);
    final tones = paints.tones;
    final moonFill = buildFill(tones.moon);
    final moonMark = buildFill(tones.moonMark);
    final groundFill = buildFill(tones.ground);
    final place = layout.placeIn(size);
    final (:scale, size: Size(:width, :height), :moon, :ground, house: _) =
        place;
    canvas
      ..save()
      ..scale(scale)
      ..save()
      ..scale(width, ground + 40)
      ..drawRect(_unit, paints.sky)
      ..restore();
    for (var i = 0; i < (width * ground / 5200).round(); i++) {
      canvas.drawCircle(
        Offset(readLuck(i + 1) * width, readLuck(i + 99) * ground * 0.8),
        0.4 + readLuck(i + 7) * 0.9,
        buildFill(
          Tokens.onPicture.withValues(alpha: 0.2 + readLuck(i + 31) * 0.6),
        ),
      );
    }

    drawAt(canvas, moon.dx, moon.dy, scale: layout.moonRadius, () {
      canvas
        ..save()
        ..scale(4)
        ..drawCircle(Offset.zero, 1, paints.moonGlow)
        ..restore()
        ..drawCircle(Offset.zero, 1, moonFill)
        ..drawCircle(const Offset(-0.35, -0.2), 0.2, moonMark)
        ..drawCircle(const Offset(0.25, 0.35), 0.28, moonMark)
        ..drawCircle(const Offset(0.3, -0.45), 0.12, moonMark);
    });

    _paintHill(canvas, place, 16, 7, width / 7, tones.hills[0]);
    _paintHill(canvas, place, 6, 4, width / 11, tones.hills[1], 7);
    _paintHill(canvas, place, 1, 1.5, width / 9, tones.hills[2], 11);
    canvas.drawRect(Rect.fromLTRB(0, ground - 2, width, height), groundFill);
    if (season == SceneSeason.winter) _paintSnow(canvas, place);
    canvas.restore();
  }

  // it rolls a little over the ground's line, and is gone before the words
  // that stand on the ground
  void _paintSnow(Canvas canvas, _Place place) {
    final deep = 9 * layout.houseScale;
    final width = place.size.width;
    final edge = Path()..moveTo(0, 1);
    for (var x = 0.0; x <= width + 20; x += 20) {
      edge.lineTo(x / width, 0.12 + 0.1 * sin(x / 95));
    }
    edge
      ..lineTo(1 + 20 / width, 1)
      ..close();
    canvas
      ..save()
      ..translate(0, place.ground - deep * 0.3)
      ..scale(width, deep)
      ..drawPath(edge, _snowGround)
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
    final snow = Path();
    for (var x = 0.0; x <= width + 20; x += 10) {
      final y =
          top -
          step * swell * (sin(x / length) + 0.5 * sin(x / length * 2.3 + 1));
      hill.lineTo(x, y);
      if (trees == 0 || readLuck(x + seed) <= 0.35) continue;
      final fir = step * trees * (0.6 + readLuck(x * 3 + seed) * 0.9);
      for (var i = 0; i < 3; i++) {
        final half = fir * (0.32 - 0.06 * i);
        final foot = y + 2 - fir * i * 0.42;
        firs
          ..moveTo(x - half, foot)
          ..lineTo(x, y - fir * (0.85 + i * 0.38))
          ..lineTo(x + half, foot)
          ..close();
        if (season != SceneSeason.winter) continue;
        final low = y - fir * (0.5 + i * 0.38);
        snow
          ..moveTo(x - fir * 0.13, low)
          ..lineTo(x, y - fir * (0.85 + i * 0.38))
          ..lineTo(x + fir * 0.13, low)
          ..close();
      }
    }
    hill
      ..lineTo(width + 20, place.ground)
      ..close()
      ..addPath(firs, Offset.zero);
    canvas
      ..drawPath(hill, buildFill(color))
      ..drawPath(snow, buildFill(Tokens.nightFirSnow));
  }

  @override
  bool shouldRepaint(_NightPainter old) =>
      old.layout != layout || old.season != season;
}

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
// a little over the limbs' middle
final _limbSnow = buildPath(
  'M-6,-6C18,-0.67 38.67,5 56,11C73.33,17 94,18.33 118,15'
  'M54,10C68,16.67 80.67,25.33 92,36',
);
final _snowLine = buildLine(Tokens.nightBranchSnow, 2.2);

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
  const _HousePainter(this.layout, this.season, this.light)
    : super(repaint: light);

  final _Layout layout;
  final SceneSeason season;
  final Animation<double> light;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final place = layout.placeIn(size);
    final paints = _NightPaints.of(season);
    final strength = Tokens.onPicture.withValues(alpha: light.value);
    paints.houseGlow.color = strength;
    paints.windowLight.color = strength;
    void glow(double x, double y, double across, double down) => canvas
      ..save()
      ..translate(x, y)
      ..scale(across, down)
      ..drawCircle(Offset.zero, 1, paints.houseGlow)
      ..restore();

    canvas
      ..save()
      ..scale(place.scale);
    drawAt(canvas, place.house, place.ground, scale: layout.houseScale, () {
      glow(28.8, -7, 75, 46);
      glow(25.92, 4, 46, 7);
      drawOldHouse(canvas, season: season, lit: false, near: true);
      canvas.drawPath(_panes, paints.windowLight);
    });
    drawAt(canvas, 0, 0, scale: layout.branchScale, () {
      canvas.drawPath(_limbs, _wood);
      if (season == SceneSeason.winter) {
        canvas.drawPath(_limbSnow, _snowLine);
      }
      drawSeasonBranch(
        canvas,
        season,
        _blossoms,
        green: Tokens.nightLeafSummer,
        red: Tokens.nightLeafFall,
      );
    });
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HousePainter old) =>
      old.layout != layout || old.season != season || old.light != light;
}

/// What is in the air at this moment.
class _AirPainter extends CustomPainter {
  const _AirPainter(this.layout, this.season, this.seconds)
    : super(repaint: seconds);

  final _Layout layout;
  final SceneSeason season;
  final ValueListenable<double> seconds;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final place = layout.placeIn(size);
    canvas
      ..save()
      ..scale(place.scale);
    drawAir(
      canvas,
      season,
      Size(place.size.width, layout.fall ?? place.size.height),
      seconds.value,
      pieces: layout.pieces,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AirPainter old) =>
      old.layout != layout || old.season != season || old.seconds != seconds;
}
