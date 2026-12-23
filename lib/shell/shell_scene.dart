import 'dart:math' show min;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'scene_shapes.dart';

/// The still picture behind the title bar and the rail: the Nekomimi's pole
/// with its lamp, wires, a cherry branch, and the house whose tree holds the
/// heart. The lamp and the house's window are lit while [lit].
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

const _bar = Tokens.barHeight;
// what everything in the bar stands on
const _floor = _bar - 3;
const _light = Tokens.scenePetalLight;
const _middle = Tokens.scenePetal;
const _deep = Tokens.scenePetalDeep;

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
final _wireEnd = _fill(Tokens.sceneWire);
final _wire = _line(Tokens.sceneWire, 1);
final _wood = _fill(Tokens.sceneWood);

final _sky = Paint()
  ..shader = ui.Gradient.linear(
    Offset.zero,
    const Offset(0, _bar),
    const [Tokens.railFill, Tokens.sceneSky, Tokens.sceneSkyLow],
    const [0, 0.45, 1],
  );

// the window's light on the wall, a circle of 1 stretched where it is drawn
final _glow = Paint()
  ..shader = ui.Gradient.radial(Offset.zero, 1, [
    Tokens.sceneLit.withValues(alpha: 0.5),
    Tokens.sceneLit.withValues(alpha: 0),
  ]);

const _lampY = _bar + 106;
final _lampLight = Paint()
  ..shader = ui.Gradient.linear(
    const Offset(0, _lampY + 4),
    const Offset(0, _lampY + 125),
    [
      Tokens.sceneLamp.withValues(alpha: 0.13),
      Tokens.sceneLamp.withValues(alpha: 0),
    ],
  );

// the near branch, from where it starts
const _nearBlossoms = [
  Blossom(BlossomKind.bud, 4, 24, 4.5, 195, _middle, (8, 8)),
  Blossom(BlossomKind.open, 17, 17, 6.6, 12, _middle, (18, 6)),
  Blossom(BlossomKind.side, 29, 20, 6, 170, _deep, (27, 8)),
  Blossom(BlossomKind.side, 36, 28, 6.4, 200, _middle, (45, 17)),
  Blossom(BlossomKind.open, 49, 29, 7.8, -14, _light, (46, 16)),
  Blossom(BlossomKind.open, 58, 17, 6.4, 30, _middle, (55, 9)),
  Blossom(BlossomKind.bud, 64, 30, 4.2, 165, _light, (52, 18)),
  Blossom(BlossomKind.side, 76, 16, 6, 150, _deep, (73, 7)),
  Blossom(BlossomKind.open, 86, 13, 6.8, 50, _light, (84, 7)),
  Blossom(BlossomKind.side, 95, 33, 5.8, 205, _middle, (99, 22)),
  Blossom(BlossomKind.open, 107, 28, 7.4, 8, _light, (101, 20)),
  Blossom(BlossomKind.open, 113, 16, 5.6, -30, _middle, (109, 11)),
  Blossom(BlossomKind.bud, 119, 33, 4, 160, _middle, (103, 20)),
  Blossom(BlossomKind.open, 132, 20, 6, 24, _middle, (129, 12)),
  Blossom(BlossomKind.bud, 143, 24, 3.8, 150, _light, (137, 14)),
  Blossom(BlossomKind.bud, 150, 17, 3.4, 115, _middle, (142, 14)),
  Blossom(BlossomKind.petal, 74, 37, 3.6, -40, _middle),
];
// its last twig, where the window has room for it
const _farBlossoms = [
  Blossom(BlossomKind.side, 170, 24, 5.6, 185, _deep, (168, 14)),
  Blossom(BlossomKind.open, 182, 21, 6.6, -8, _light, (180, 13)),
  Blossom(BlossomKind.bud, 194, 25, 3.8, 165, _middle, (188, 13)),
  Blossom(BlossomKind.bud, 207, 19, 3.4, 120, _light, (199, 15)),
  Blossom(BlossomKind.petal, 164, 36, 3.2, 20, _middle),
  Blossom(BlossomKind.petal, 252, 37, 3, 40, _middle),
];
// round the heart, from its middle
const _heartBlossoms = [
  Blossom(BlossomKind.side, -13, 14, 5, 200, _middle, (-11, 5)),
  Blossom(BlossomKind.open, 14, 14, 5.4, 16, _light, (13, 5.5)),
  Blossom(BlossomKind.bud, 22, 9, 3.2, 120, _middle, (18, 4.5)),
  Blossom(BlossomKind.open, -4, 4, 4.2, 40, _middle),
  Blossom(BlossomKind.petal, -22, 33, 3.2, 60, _middle),
];

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.lit});

  final bool lit;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    canvas
      ..drawRect(
        Rect.fromLTWH(0, _bar, Tokens.railWidth, size.height - _bar),
        _fill(Tokens.railFill),
      )
      ..save()
      // the bar and the rail, nothing on the page
      ..clipPath(
        Path()
          ..addRect(Rect.fromLTWH(0, 0, width, _bar))
          ..addRect(
            Rect.fromLTWH(0, _bar, Tokens.railWidth, size.height - _bar),
          ),
      )
      ..drawRect(Rect.fromLTWH(0, 0, width, _bar), _sky);

    // the middle of the heart's key, and the search field with room round it
    final heart = width - Tokens.windowButtonWidth * 3.5;
    final search = width / 2 - Tokens.quickSearchWidth / 2 - 10;
    final house = heart - 128;
    final housePole = house - 16;

    _paintWires(canvas, search - 3, housePole, house);
    _paintPole(canvas, search - 3);
    _paintPole(canvas, housePole);
    drawAt(canvas, house, _floor, () => _paintHouse(canvas));
    drawAt(canvas, heart - 36, _floor, () => _paintTree(canvas));
    canvas.drawRect(
      Rect.fromLTWH(0, _floor, width, _bar - _floor),
      _fill(Tokens.railFill),
    );
    drawAt(canvas, heart, 0, () => _paintHeartBranch(canvas));
    drawAt(
      canvas,
      Tokens.sceneBranchLeft,
      0,
      () => _paintNearBranch(canvas, search - Tokens.sceneBranchLeft),
    );
    _paintRail(canvas, size.height);
    canvas.restore();
  }

  // one line of wires, from the Nekomimi's pole to the house
  void _paintWires(Canvas canvas, double first, double second, double house) {
    var from = const Offset(15, 3);
    for (final pole in [first, second]) {
      final to = Offset(pole - 7, 6);
      final sag = 2 + min(5.0, (pole - from.dx) / 110);
      for (final (dx, dy, more) in const [(0.0, 0.0, 1.0), (5.0, 3.6, 1.15)]) {
        canvas.drawPath(
          Path()
            ..moveTo(from.dx - dx, from.dy + dy)
            ..quadraticBezierTo(
              (from.dx + to.dx) / 2,
              (from.dy + to.dy) / 2 + dy + sag * 2 * more,
              to.dx + dx,
              to.dy + dy,
            ),
          _wire,
        );
      }
      from = Offset(pole + 7, 6);
    }
    canvas.drawPath(
      Path()
        ..moveTo(second + 7, 6)
        ..quadraticBezierTo(second + 20, 14, house + 24, _floor - 34),
      _wire,
    );
  }

  void _paintPole(Canvas canvas, double x) {
    canvas
      ..drawRect(Rect.fromLTWH(x - 1.2, 4, 2.4, _floor - 3), _pole)
      ..drawRect(Rect.fromLTWH(x - 8, 6.6, 16, 1.7), _pole)
      ..drawRect(Rect.fromLTWH(x - 5.5, 11, 11, 1.5), _pole);
    for (final dx in const [-7.0, -3.5, 4.0, 7.0]) {
      canvas.drawRect(Rect.fromLTWH(x + dx - 0.7, 4.9, 1.4, 1.7), _wireEnd);
    }
  }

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

  void _paintHouse(Canvas canvas) {
    void box(double x, double y, double width, double height, Paint paint) =>
        canvas.drawRect(Rect.fromLTWH(x, y, width, height), paint);

    canvas.drawPath(_leanRoof, _roof);
    box(81, -6, 1.7, 6, _beam);
    box(66, -5.8, 14, 5.8, _dark);
    canvas.drawPath(_front, _wall);
    if (lit) {
      canvas
        ..save()
        ..translate(25, -6)
        ..scale(30, 15)
        ..drawCircle(Offset.zero, 1, _glow)
        ..restore();
    }
    box(12, -11, 26, 8.6, lit ? _fill(Tokens.sceneLit) : _dark);
    if (lit) {
      for (final x in const [18.2, 24.6, 31.0]) {
        box(x, -11, 1.1, 8.6, _wall);
      }
      box(12, -7, 26, 0.9, _wall);
    }
    box(43, -11, 9, 11, _dark);
    canvas.drawPath(_curtain, _fill(Tokens.sceneCore));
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

  static final _trunk = buildBranch(
    const [Offset(-3, 1), Offset(-1, -9), Offset(-3, -18), Offset(-9, -27)],
    5,
    1.6,
  );
  static final _fork = buildBranch(
    const [Offset(-1, -10), Offset(4, -20), Offset(7, -29)],
    3.2,
    1.2,
  );

  void _paintTree(Canvas canvas) {
    void crown(List<(double, double, double)> puffs, Color color) {
      for (final (x, y, radius) in puffs) {
        canvas.drawCircle(Offset(x, y), radius, _fill(color));
      }
    }

    canvas
      ..drawPath(_trunk, _wood)
      ..drawPath(_fork, _wood);
    crown(const [
      (-15, -24, 7.5),
      (-8, -31, 8),
      (1, -34, 8),
      (8, -28, 7),
      (-3, -25, 7.5),
      (-19, -29, 5),
    ], _deep);
    crown(const [
      (-16, -27, 5),
      (-9, -34, 5.5),
      (1, -36, 5),
      (7, -31, 4.5),
      (-3, -28, 4),
    ], _middle);
    for (final (x, y, size, turn) in const [
      (-18.0, -28.0, 3.0, 10.0),
      (-11.0, -35.0, 3.4, 50.0),
      (-6.0, -28.0, 2.6, -15.0),
      (0.0, -37.0, 3.2, 28.0),
      (4.0, -31.0, 2.8, 60.0),
      (10.0, -31.0, 2.6, 0.0),
      (-13.0, -23.0, 2.4, 35.0),
      (3.0, -25.0, 2.2, 12.0),
    ]) {
      drawSmallBlossom(canvas, x, y, size, turn);
    }
    drawBlossoms(canvas, const [
      Blossom(BlossomKind.petal, -21, -31, 2, 70, _light),
      Blossom(BlossomKind.petal, -4, -34, 1.9, -30, _light),
      Blossom(BlossomKind.petal, 7, -26, 1.9, 140, _light),
      Blossom(BlossomKind.petal, -9, -22, 1.8, 200, _light),
    ]);
  }

  static final _heartBranch = [
    buildBranch(
      const [
        Offset(-33, _floor - 31),
        Offset(-23, 5.5),
        Offset(-4, 4),
        Offset(8, 6),
        Offset(19, 4),
      ],
      2.6,
      1.1,
    ),
    buildBranch(
      const [Offset(-2, 4.4), Offset(1, 8), Offset(0, _bar / 2 - 7)],
      1.6,
      1,
    ),
  ];

  void _paintHeartBranch(Canvas canvas) {
    for (final branch in _heartBranch) {
      canvas.drawPath(branch, _wood);
    }
    drawBlossoms(canvas, _heartBlossoms);
  }

  static final _nearBranch = [
    buildBranch(
      const [
        Offset(-18, -7),
        Offset(4, 3),
        Offset(28, 7),
        Offset(56, 7.5),
        Offset(84, 6),
        Offset(112, 10),
        Offset(142, 14),
      ],
      6.5,
      1.5,
    ),
    buildBranch(const [Offset(34, 7), Offset(43, 13), Offset(47, 18)], 2.4, 1),
    buildBranch(const [Offset(88, 7), Offset(97, 15), Offset(102, 21)], 2.2, 1),
    buildBranch(const [Offset(60, 7), Offset(69, 2), Offset(78, -3)], 2, 1),
  ];
  static final _farTwig = buildBranch(
    const [
      Offset(140, 14),
      Offset(166, 12.5),
      Offset(186, 13),
      Offset(201, 15.5),
    ],
    1.7,
    1,
  );

  // [room] is what is free between it and the search field
  void _paintNearBranch(Canvas canvas, double room) {
    final far = room > 250;
    for (final branch in _nearBranch) {
      canvas.drawPath(branch, _wood);
    }
    if (far) canvas.drawPath(_farTwig, _wood);
    drawBlossoms(
      canvas,
      [
        ..._nearBlossoms,
        if (far) ..._farBlossoms,
      ].where((blossom) => blossom.x + blossom.size < room - 4).toList(),
    );
  }

  static const _seat = _bar / 2 + 11.5;
  static final _brace = buildPath(
    'M8,${_seat + 15}L20,${_seat + 2}H23.5L8,${_seat + 19}Z',
  );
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
  // three cones inside each other, so the light has a soft edge
  static final _cones = [
    for (final (top, foot) in const [(0.0, 0.0), (2.5, 5.0), (4.5, 10.0)])
      buildPath(
        'M${24 + top},${_lampY + 4}L${8 + foot},${_lampY + 125}'
        'H${54 - foot}L${37 - top},${_lampY + 4}Z',
      ),
  ];

  // the pole the Nekomimi sits on, its lamp, and the line over Settings
  void _paintRail(Canvas canvas, double height) {
    final foot =
        height - Tokens.railItemSize - Tokens.space2 * 2 - Tokens.space1;
    canvas
      ..drawRect(Rect.fromLTWH(3, 2, 5, foot), _pole)
      ..drawRect(const Rect.fromLTWH(0, 4.5, 19, 2.4), _pole);
    for (final x in const [2.0, 11.0, 16.5]) {
      canvas.drawRect(Rect.fromLTWH(x - 1, 2, 2, 2.6), _wireEnd);
    }
    canvas
      ..drawPath(_brace, _pole)
      ..drawRect(const Rect.fromLTWH(0, _seat, 47, 2.8), _pole)
      ..drawPath(_lampArm, _pole);
    if (lit) {
      for (final cone in _cones) {
        canvas.drawPath(cone, _lampLight);
      }
    }
    canvas
      ..drawPath(_lampShade, _roof)
      ..drawPath(_bulb, lit ? _fill(Tokens.sceneLamp) : _dark)
      ..drawRect(Rect.fromLTWH(0, foot, Tokens.railWidth, 1.6), _beam);
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.lit != lit;
}
