import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'scene_shapes.dart';

/// The still picture behind the title bar and the rail: the Nekomimi's pole
/// with its lamp, one wire, a short cherry branch, and a house. Greys, but for
/// the blossoms and one warm light, which the lamp and the house's window
/// share while [lit].
class ShellScene extends StatelessWidget {
  const ShellScene({super.key, this.lit = true});

  final bool lit;

  // drawn once and kept: nothing in it moves, so a page that scrolls beside it
  // never draws it again
  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      isComplex: true,
      painter: _ScenePainter(lit: lit),
      child: const SizedBox.expand(),
    ),
  );
}

/// The same picture behind a phone's heading, from the screen's top edge down:
/// the pole, one wire, the cherry branch at [branch], and with [house] the
/// old house at the right.
class PhoneScene extends StatelessWidget {
  const PhoneScene({
    super.key,
    this.lit = true,
    this.house = true,
    this.branch = Tokens.scenePhoneBranchLeft,
  });

  final bool lit;
  final bool house;
  final double branch;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      isComplex: true,
      painter: _PhoneScenePainter(lit: lit, house: house, branch: branch),
      child: const SizedBox.expand(),
    ),
  );
}

const _bar = Tokens.barHeight;
// what everything in the bar stands on
const _floor = _bar - 3;

Paint _fill(Color color) => Paint()..color = color;

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

final _roof = _fill(Tokens.sceneRoof);
final _roofEdge = _fill(Tokens.sceneRoofLine);
final _roofLine = _line(Tokens.sceneRoofLine, 0.8);
final _wall = _fill(Tokens.sceneWall);
final _beam = _fill(Tokens.sceneBeam);
final _dark = _fill(Tokens.sceneDark);
final _pole = _fill(Tokens.scenePole);
final _wire = _line(Tokens.sceneWire, 1);
final _wood = _fill(Tokens.sceneWood);

const _lampY = _bar + 106;

const _blossoms = [
  Blossom(BlossomKind.open, 23, 20, 6.2, 12, Tokens.scenePetal, (21, 6)),
  Blossom(BlossomKind.open, 49, 28, 7.4, -14, Tokens.scenePetalLight, (47, 16)),
  Blossom(BlossomKind.side, 72, 21, 5.8, 165, Tokens.scenePetal, (69, 8)),
  Blossom(BlossomKind.bud, 91, 19, 3.9, 155, Tokens.scenePetalLight, (84, 9)),
];

/// What both pictures are made of.
abstract class _SceneParts extends CustomPainter {
  const _SceneParts({required this.lit});

  final bool lit;

  void _paintWire(Canvas canvas, Offset from, Offset to, double sag) {
    final middle = (from + to) / 2;
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(middle.dx, middle.dy + sag, to.dx, to.dy),
      _wire,
    );
  }

  static final _branch = [
    buildBranch(
      const [
        Offset(-18, -7),
        Offset(4, 3),
        Offset(28, 7),
        Offset(56, 7.5),
        Offset(84, 9),
      ],
      5.5,
      1.3,
    ),
    buildBranch(const [Offset(32, 7), Offset(42, 12), Offset(47, 17)], 2, 1),
  ];

  static final _leanRoof = buildPath('M64,-12L85,-7.6V-5.8H64Z');
  static final _front = buildPath('M7,-13.5H65V0H7Z');
  static final _curtain = buildPath(
    'M42,-11.5H53V-7.2L50.3,-7.8L47.5,-7.2L44.7,-7.8L42,-7.2Z',
  );
  static final _mainRoof = buildPath(
    'M-1,-14.8C8,-16.5 15,-23 19,-31H53C57,-23 64,-16.5 73,-14.8V-12.8H-1Z',
  );
  static final _ridge = buildPath(
    'M16,-33.4H56V-30.6H16Z'
    'M16,-33.4L13.5,-36L19,-33.4ZM56,-33.4L58.5,-36L53,-33.4Z',
  );

  void _paintBranch(Canvas canvas) {
    for (final branch in _branch) {
      canvas.drawPath(branch, _wood);
    }
    drawBlossoms(canvas, _blossoms);
  }

  void _paintHouse(Canvas canvas) {
    void box(double x, double y, double width, double height, Paint paint) =>
        canvas.drawRect(Rect.fromLTWH(x, y, width, height), paint);

    canvas.drawPath(_leanRoof, _roof);
    box(81, -6, 1.7, 6, _beam);
    box(66, -5.8, 14, 5.8, _dark);
    canvas.drawPath(_front, _wall);
    box(12, -11, 26, 8.6, lit ? _fill(Tokens.sceneLit) : _dark);
    if (lit) {
      for (final x in const [18.2, 24.6, 31.0]) {
        box(x, -11, 1.1, 8.6, _wall);
      }
      box(12, -7, 26, 0.9, _wall);
    }
    box(43, -11, 9, 11, _dark);
    canvas.drawPath(_curtain, _roofEdge);
    box(56, -10, 5.5, 5, _dark);
    canvas.drawPath(_mainRoof, _roof);
    for (final (a, b) in const [
      (25.0, 17.0),
      (31.0, 26.5),
      (37.0, 36.0),
      (43.0, 45.5),
      (49.0, 55.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(a, -30)
          ..cubicTo(a - 1, -23, b + 2, -18, b, -15.2),
        _roofLine,
      );
    }
    canvas.drawPath(_ridge, _roofEdge);
    box(3, -2.4, 66, 1.7, _beam);
    for (final x in const [8.0, 39.5, 63.0]) {
      box(x, -13, 1.5, 13, _beam);
    }
    box(-1, -1, 3, 1.5, _beam);
  }
}

class _ScenePainter extends _SceneParts {
  const _ScenePainter({required super.lit});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final bar = Rect.fromLTWH(0, 0, width, _bar);
    final rail = Rect.fromLTWH(0, _bar, Tokens.railWidth, size.height - _bar);
    final ground = _fill(Tokens.railFill);
    canvas
      ..drawRect(bar, ground)
      ..drawRect(rail, ground)
      ..save()
      // the bar and the rail, nothing on the page
      ..clipPath(
        Path()
          ..addRect(bar)
          ..addRect(rail),
      );

    // clear of the heart's key
    final house = width - Tokens.windowButtonWidth * 3.5 - 118;
    final pole = house - 20;
    _paintWire(canvas, const Offset(8, 4), Offset(pole, 7), 9);
    _paintWire(canvas, Offset(pole, 7), Offset(house + 19, _floor - 33), 3);
    canvas
      ..drawRect(Rect.fromLTWH(pole - 1.2, 4, 2.4, _floor - 3), _pole)
      ..drawRect(Rect.fromLTWH(pole - 7, 6.6, 14, 1.7), _pole);
    drawAt(canvas, house, _floor, () => _paintHouse(canvas));
    drawAt(canvas, Tokens.sceneBranchLeft, 0, () => _paintBranch(canvas));
    _paintRail(canvas, size.height);
    canvas.restore();
  }

  static const _seat = _bar / 2 + 11.5;
  static final _lampArm = buildPath(
    'M8,${_lampY - 3}C18,${_lampY - 12} 28,${_lampY - 11} 31,${_lampY - 4}'
    'L29.3,${_lampY - 3}C26,${_lampY - 9} 18,${_lampY - 9} 8,${_lampY + 1}Z',
  );
  static final _lampShade = buildPath(
    'M27.5,${_lampY - 4}H33.5L39,${_lampY + 4}H22Z',
  );
  static final _bulb = buildPath(
    'M25.5,${_lampY + 4}C26,${_lampY + 8} 35,${_lampY + 8} '
    '35.5,${_lampY + 4}Z',
  );

  // the pole the Nekomimi sits on, its lamp, and the line over Settings
  void _paintRail(Canvas canvas, double height) {
    final foot =
        height - Tokens.railItemSize - Tokens.space2 * 2 - Tokens.space1;
    canvas
      ..drawRect(Rect.fromLTWH(3, 2, 5, foot), _pole)
      ..drawRect(const Rect.fromLTWH(0, _seat, 47, 2.8), _pole)
      ..drawPath(_lampArm, _pole)
      ..drawPath(_lampShade, _roof)
      ..drawPath(_bulb, lit ? _fill(Tokens.sceneLit) : _dark)
      ..drawRect(Rect.fromLTWH(0, foot, Tokens.railWidth, 1.6), _beam);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.lit != lit;
}

class _PhoneScenePainter extends _SceneParts {
  const _PhoneScenePainter({
    required super.lit,
    required this.house,
    required this.branch,
  });

  final bool house;
  final double branch;

  @override
  void paint(Canvas canvas, Size size) {
    final floor = size.height - 3;
    final left = size.width - 134;
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, _fill(Tokens.railFill));
    _paintWire(
      canvas,
      const Offset(14, 3),
      house ? Offset(left + 19, floor - 33) : Offset(size.width + 6, 14),
      house ? 10 : 12,
    );
    if (house) drawAt(canvas, left, floor, () => _paintHouse(canvas));
    // in a short row the keys stand where it would hang
    if (house || size.width >= 2 * branch) {
      drawAt(canvas, branch, -3, () => _paintBranch(canvas));
    }
    canvas
      ..drawRect(Rect.fromLTWH(3, 2, 5, size.height), _pole)
      ..restore();
  }

  @override
  bool shouldRepaint(_PhoneScenePainter old) =>
      old.lit != lit || old.house != house || old.branch != branch;
}
