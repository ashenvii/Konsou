import 'dart:math' show max, min, pi;
import 'dart:ui';

import '../components/build_path.dart';
import '../design/palette.dart';
import '../design/tokens.dart';
import 'season_tones.dart';

export '../components/build_path.dart';

/// How a cherry blossom is drawn: open with or without its threads, from the
/// side, or still a bud.
enum BlossomKind { open, plain, side, bud }

/// One cherry blossom: where it is, how large, its turn in degrees and its
/// tone. It hangs from [stem], or sits on the branch without one. The stem
/// leans a little, or bends toward [bend].
class Blossom {
  const Blossom(
    this.kind,
    this.x,
    this.y,
    this.size,
    this.turn,
    this.tone, [
    this.stem,
    this.bend,
  ]);

  final BlossomKind kind;
  final double x;
  final double y;
  final double size;
  final double turn;
  final Color tone;
  final (double, double)? stem;
  final (double, double)? bend;
}

/// A maple leaf, its stem down, one across from its middle to its tips.
final mapleLeaf = buildPath(
  'M0,.55L-.08,.1L-.55,.25L-.42,-.02L-1,-.3L-.62,-.38L-.72,-.85L-.32,-.62'
  'L0,-1.25L.32,-.62L.72,-.85L.62,-.38L1,-.3L.42,-.02L.55,.25L.08,.1Z',
);
final _greenLeaf = buildPath(
  'M0,.1C-.55,-.25 -.5,-.95 0,-1.5C.5,-.95 .55,-.25 0,.1Z',
);

/// A flat fill of [color].
Paint buildFill(Color color) => Paint()..color = color;

/// A round-ended line of [color], [width] thick.
Paint buildLine(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

/// A branch through [points], [from] thick at its start and [to] at its end.
Path buildBranch(List<Offset> points, double from, double to) {
  final middle = <Offset>[];
  for (var i = 0; i < points.length - 1; i++) {
    final a = points[max(0, i - 1)];
    final b = points[i];
    final c = points[i + 1];
    final d = points[min(points.length - 1, i + 2)];
    for (var step = 0; step < 8; step++) {
      final t = step / 8;
      middle.add(
        (b * 2 +
                (c - a) * t +
                (a * 2 - b * 5 + c * 4 - d) * t * t +
                (b * 3 - a - c * 3 + d) * t * t * t) *
            0.5,
      );
    }
  }
  middle.add(points.last);
  final left = <Offset>[];
  final right = <Offset>[];
  for (final (i, point) in middle.indexed) {
    final along = middle[min(middle.length - 1, i + 1)] - middle[max(0, i - 1)];
    final half = (from + (to - from) * i / middle.length) / 2;
    final out = Offset(-along.dy, along.dx) / along.distance * half;
    left.add(point + out);
    right.add(point - out);
  }
  return Path()..addPolygon([...left, ...right.reversed], true);
}

final _petal = buildPath(
  'M0,0C-.26,-.14 -.6,-.5 -.42,-.86C-.35,-1 -.17,-1.03 -.08,-.99L0,-.85'
  'L.08,-.99C.17,-1.03 .35,-1 .42,-.86C.6,-.5 .26,-.14 0,0Z',
);
final _cup = buildPath('M-.2,-.08C-.2,.22 .2,.22 .2,-.08L0,-.32Z');
final _bud = buildPath('M0,.1C-.62,-.1 -.5,-.8 0,-1.05C.5,-.8 .62,-.1 0,.1Z');
final _budCup = buildPath('M-.32,-.1C-.3,.34 .3,.34 .32,-.1L0,-.34Z');

const _fifths = [0.0, 72.0, 144.0, 216.0, 288.0];

// kept from one picture to the next, and made again when the palette is another
class _Paints {
  _Paints(this.palette);

  final Palette palette;

  static var _last = _Paints(Tokens.palette);
  static _Paints get now =>
      _last.palette == Tokens.palette ? _last : _last = _Paints(Tokens.palette);

  late final core = buildFill(Tokens.sceneCore);
  late final stem = buildLine(Tokens.sceneCore, 0.9);
  late final greenStem = buildLine(Tokens.sceneStemSummer, 0.9);
  late final thread = Paint()
    ..color = Tokens.sceneCore
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.07;
  // the thin line in the bar's color that parts one petal from the next
  late final gap = Paint()
    ..color = Tokens.railFill
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.07;
}

/// Runs [draw] with the canvas moved to a point, turned by degrees and scaled.
void drawAt(
  Canvas canvas,
  double x,
  double y,
  VoidCallback draw, {
  double turn = 0,
  double scale = 1,
}) {
  canvas
    ..save()
    ..translate(x, y)
    ..rotate(turn * pi / 180)
    ..scale(scale);
  draw();
  canvas.restore();
}

/// Draws [blossoms], every stem under every flower.
void _drawBlossoms(Canvas canvas, Iterable<Blossom> blossoms) {
  _drawStems(canvas, blossoms, _Paints.now.stem);
  for (final blossom in blossoms) {
    final tone = Paint()..color = blossom.tone;
    void shape(Path path) => canvas
      ..drawPath(path, tone)
      ..drawPath(path, _Paints.now.gap);
    void petals(List<double> turns) {
      for (final turn in turns) {
        drawAt(canvas, 0, 0, turn: turn, () => shape(_petal));
      }
    }

    drawAt(
      canvas,
      blossom.x,
      blossom.y,
      turn: blossom.turn,
      scale: blossom.size,
      () {
        switch (blossom.kind) {
          case BlossomKind.open || BlossomKind.plain:
            petals(_fifths);
            canvas.drawCircle(Offset.zero, 0.17, _Paints.now.core);
            if (blossom.kind == BlossomKind.plain) return;
            for (final turn in const [20.0, 95.0, 165.0, 240.0, 310.0]) {
              drawAt(canvas, 0, 0, turn: turn, () {
                canvas
                  ..drawLine(
                    const Offset(0, -0.1),
                    const Offset(0, -0.42),
                    _Paints.now.thread,
                  )
                  ..drawCircle(const Offset(0, -0.44), 0.07, _Paints.now.core);
              });
            }
          case BlossomKind.side:
            petals(const [-58, 58, -22, 24]);
            canvas.drawPath(_cup, _Paints.now.core);
          case BlossomKind.bud:
            shape(_bud);
            canvas.drawPath(_budCup, _Paints.now.core);
        }
      },
    );
  }
}

void _drawStems(Canvas canvas, Iterable<Blossom> blossoms, Paint stem) {
  for (final blossom in blossoms) {
    if (blossom.stem case (final x, final y)) {
      final (bendX, bendY) =
          blossom.bend ?? ((x + blossom.x) / 2 + 1.5, (y + blossom.y) / 2 - 1);
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(bendX, bendY, blossom.x, blossom.y),
        stem,
      );
    }
  }
}

/// Draws what hangs from a branch in [season]: [blossoms] in spring, and in
/// their places leaves in the tones of [green] or [red]. Bare in winter.
void drawSeasonBranch(
  Canvas canvas,
  SceneSeason season,
  Iterable<Blossom> blossoms, {
  required List<Color> green,
  required List<Color> red,
}) => switch (season) {
  SceneSeason.winter => null,
  SceneSeason.spring => _drawBlossoms(canvas, blossoms),
  SceneSeason.summer => _drawLeaves(canvas, blossoms, green, maple: false),
  SceneSeason.fall => _drawLeaves(canvas, blossoms, red, maple: true),
};

// one maple leaf to a blossom, or three green ones, in turn in each tone
void _drawLeaves(
  Canvas canvas,
  Iterable<Blossom> blossoms,
  List<Color> tones, {
  required bool maple,
}) {
  _drawStems(
    canvas,
    blossoms,
    maple ? _Paints.now.stem : _Paints.now.greenStem,
  );
  for (final (i, blossom) in blossoms.indexed) {
    // a side blossom and a bud are drawn from their stem, a leaf is not
    final turn = blossom.turn > 90 ? blossom.turn - 120 : blossom.turn;
    void leaf(Path path, double turn, double scale, Color tone) => drawAt(
      canvas,
      blossom.x,
      blossom.y,
      turn: turn,
      scale: scale,
      () => canvas
        ..drawPath(path, buildFill(tone))
        ..drawPath(path, _Paints.now.gap),
    );
    if (maple) {
      leaf(mapleLeaf, 160 + turn, blossom.size * 1.15, tones[i % tones.length]);
      continue;
    }
    for (final (j, lean) in const [-62.0, -8.0, 48.0].indexed) {
      leaf(
        _greenLeaf,
        180 + lean + turn / 2,
        blossom.size * 0.95,
        tones[(i + j) % tones.length],
      );
    }
  }
}
