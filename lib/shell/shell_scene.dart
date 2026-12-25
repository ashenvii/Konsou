import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'old_house.dart';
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

final _roof = buildFill(Tokens.sceneRoof);
final _beam = buildFill(Tokens.sceneBeam);
final _dark = buildFill(Tokens.sceneDark);
final _pole = buildFill(Tokens.scenePole);
final _wire = buildLine(Tokens.sceneWire, 1);
final _wood = buildFill(Tokens.sceneWood);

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

  void _paintBranch(Canvas canvas) {
    for (final branch in _branch) {
      canvas.drawPath(branch, _wood);
    }
    drawBlossoms(canvas, _blossoms);
  }
}

class _ScenePainter extends _SceneParts {
  const _ScenePainter({required super.lit});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final bar = Rect.fromLTWH(0, 0, width, _bar);
    final rail = Rect.fromLTWH(0, _bar, Tokens.railWidth, size.height - _bar);
    final ground = buildFill(Tokens.railFill);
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
    drawAt(canvas, house, _floor, () => drawOldHouse(canvas, lit: lit));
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
      ..drawPath(_bulb, lit ? buildFill(Tokens.sceneLit) : _dark)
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
      ..drawRect(Offset.zero & size, buildFill(Tokens.railFill));
    _paintWire(
      canvas,
      const Offset(14, 3),
      house ? Offset(left + 19, floor - 33) : Offset(size.width + 6, 14),
      house ? 10 : 12,
    );
    if (house) {
      drawAt(canvas, left, floor, () => drawOldHouse(canvas, lit: lit));
    }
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
