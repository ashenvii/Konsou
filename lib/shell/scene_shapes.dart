import 'dart:math' show max, min, pi;
import 'dart:ui';

import '../design/tokens.dart';

/// How a cherry blossom is drawn.
enum BlossomKind { open, side, bud, petal }

/// One cherry blossom: where it is, how large, its turn in degrees and its
/// tone. A blossom with a [stem] hangs from that point.
class Blossom {
  const Blossom(
    this.kind,
    this.x,
    this.y,
    this.size,
    this.turn,
    this.tone, [
    this.stem,
  ]);

  final BlossomKind kind;
  final double x;
  final double y;
  final double size;
  final double turn;
  final Color tone;
  final (double, double)? stem;
}

/// A path from the commands M, L, H, V, C, Q and Z, all with absolute points.
Path buildPath(String commands) {
  final path = Path();
  var x = 0.0;
  var y = 0.0;
  for (final match in RegExp('([MLHVCQZ])([^MLHVCQZ]*)').allMatches(commands)) {
    final p = [
      for (final number in RegExp(r'-?\d*\.?\d+').allMatches(match[2]!))
        double.parse(number[0]!),
    ];
    switch (match[1]) {
      case 'M':
        path.moveTo(p[0], p[1]);
      case 'L':
        for (var i = 0; i < p.length; i += 2) {
          path.lineTo(p[i], p[i + 1]);
        }
      case 'H':
        path.lineTo(p[0], y);
      case 'V':
        path.lineTo(x, p[0]);
      case 'C':
        for (var i = 0; i < p.length; i += 6) {
          path.cubicTo(p[i], p[i + 1], p[i + 2], p[i + 3], p[i + 4], p[i + 5]);
        }
      case 'Q':
        path.quadraticBezierTo(p[0], p[1], p[2], p[3]);
      case _:
        path.close();
        continue;
    }
    if (match[1] != 'V') x = match[1] == 'H' ? p[0] : p[p.length - 2];
    if (match[1] != 'H') y = p.last;
  }
  return path;
}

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

final _core = Paint()..color = Tokens.sceneCore;
final _stem = Paint()
  ..color = Tokens.sceneCore
  ..style = PaintingStyle.stroke
  ..strokeWidth = 0.9
  ..strokeCap = StrokeCap.round;
final _thread = Paint()
  ..color = Tokens.sceneCore
  ..style = PaintingStyle.stroke
  ..strokeWidth = 0.07;
// the thin dark line that parts one petal from the next
final _gap = Paint()
  ..color = Tokens.railFill
  ..style = PaintingStyle.stroke
  ..strokeWidth = 0.07;

/// Runs [draw] with the canvas moved to a point, turned by degrees and scaled.
void drawAt(
  Canvas canvas,
  double x,
  double y,
  VoidCallback draw, {
  double turn = 0,
  double scale = 1,
  double narrow = 1,
}) {
  canvas
    ..save()
    ..translate(x, y)
    ..rotate(turn * pi / 180)
    ..scale(scale * narrow, scale);
  draw();
  canvas.restore();
}

/// A blossom seen from the front as flat petals with a dark middle, for the
/// tree, where they are too small for more.
void drawSmallBlossom(
  Canvas canvas,
  double x,
  double y,
  double size,
  double turn,
) {
  final paint = Paint()..color = Tokens.scenePetalLight;
  drawAt(canvas, x, y, turn: turn, scale: size, () {
    for (final fifth in _fifths) {
      drawAt(canvas, 0, 0, turn: fifth, () => canvas.drawPath(_petal, paint));
    }
    canvas.drawCircle(Offset.zero, 0.22, _core);
  });
}

/// Draws [blossoms], every stem under every flower.
void drawBlossoms(Canvas canvas, Iterable<Blossom> blossoms) {
  for (final blossom in blossoms) {
    if (blossom.stem case (final x, final y)) {
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..quadraticBezierTo(
            (x + blossom.x) / 2 + 1.5,
            (y + blossom.y) / 2 - 1,
            blossom.x,
            blossom.y,
          ),
        _stem,
      );
    }
  }
  for (final blossom in blossoms) {
    final tone = Paint()..color = blossom.tone;
    void shape(Path path) => canvas
      ..drawPath(path, tone)
      ..drawPath(path, _gap);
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
      narrow: blossom.kind == BlossomKind.petal ? 0.8 : 1,
      () {
        switch (blossom.kind) {
          case BlossomKind.open:
            petals(_fifths);
            canvas.drawCircle(Offset.zero, 0.17, _core);
            for (final turn in const [20.0, 95.0, 165.0, 240.0, 310.0]) {
              drawAt(canvas, 0, 0, turn: turn, () {
                canvas
                  ..drawLine(
                    const Offset(0, -0.1),
                    const Offset(0, -0.42),
                    _thread,
                  )
                  ..drawCircle(const Offset(0, -0.44), 0.07, _core);
              });
            }
          case BlossomKind.side:
            petals(const [-58, 58, -22, 24]);
            canvas.drawPath(_cup, _core);
          case BlossomKind.bud:
            shape(_bud);
            canvas.drawPath(_budCup, _core);
          case BlossomKind.petal:
            shape(_petal);
        }
      },
    );
  }
}
