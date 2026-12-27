import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'old_house.dart';
import 'scene_shapes.dart';
import 'season_air.dart';
import 'season_tones.dart';

export 'season_tones.dart' show SceneSeason, readSceneSeason;

/// How the picture behind the bar looks: its [season], whether the lamp and the
/// house are [lit], and whether what the season has in the air [moves].
@immutable
class SceneLook {
  const SceneLook({
    this.season = SceneSeason.spring,
    this.lit = true,
    this.moves = false,
  });

  final SceneSeason season;
  final bool lit;
  final bool moves;

  @override
  bool operator ==(Object other) =>
      other is SceneLook &&
      other.season == season &&
      other.lit == lit &&
      other.moves == moves;

  @override
  int get hashCode => Object.hash(season, lit, moves);
}

/// The picture behind the title bar and the rail: the Nekomimi's pole with its
/// lamp, one wire, a short cherry branch, and a house. Greys, but for what the
/// branch carries and one warm light, which the lamp and the house's window
/// share while [SceneLook.lit]. Only the air in the bar moves.
class ShellScene extends StatelessWidget {
  const ShellScene({super.key, this.look = const SceneLook()});

  /// The top of the beam in the title bar, which the Nekomimi holds on to.
  static const double beam = _bar / 2 + 11.5;

  final SceneLook look;

  @override
  Widget build(BuildContext context) =>
      _StillUnderAir(look: look, airHeight: _bar, painter: _ScenePainter(look));
}

// the picture is drawn once and kept: nothing in it moves, so neither the air
// nor a page that scrolls beside it ever draws it again
class _StillUnderAir extends StatelessWidget {
  const _StillUnderAir({
    required this.look,
    required this.painter,
    this.airHeight,
  });

  final SceneLook look;
  final CustomPainter painter;
  final double? airHeight;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          painter: painter,
          child: const SizedBox.expand(),
        ),
      ),
      if (look.moves)
        Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            height: airHeight,
            child: SeasonAir(season: look.season),
          ),
        ),
    ],
  );
}

/// The same picture behind a phone's heading, from the screen's top edge down:
/// the pole, one wire, the cherry branch at [branch], and with [house] the
/// old house at the right.
class PhoneScene extends StatelessWidget {
  const PhoneScene({
    super.key,
    this.look = const SceneLook(),
    this.house = true,
    this.branch = Tokens.scenePhoneBranchLeft,
  });

  final SceneLook look;
  final bool house;
  final double branch;

  @override
  Widget build(BuildContext context) => _StillUnderAir(
    look: look,
    painter: _PhoneScenePainter(look, house: house, branch: branch),
  );
}

const _bar = Tokens.barHeight;
// what everything in the bar stands on
const _floor = _bar - 3;

// under the rail's last place, Discover
const _lampY = _bar + 150;

List<Blossom> get _blossoms => [
  Blossom(BlossomKind.open, 23, 20, 6.2, 12, Tokens.scenePetal, (21, 6)),
  Blossom(BlossomKind.open, 49, 28, 7.4, -14, Tokens.scenePetalLight, (47, 16)),
  Blossom(BlossomKind.side, 72, 21, 5.8, 165, Tokens.scenePetal, (69, 8)),
  Blossom(BlossomKind.bud, 91, 19, 3.9, 155, Tokens.scenePetalLight, (84, 9)),
];

/// What both pictures are made of.
abstract class _SceneParts extends CustomPainter {
  const _SceneParts(this.look);

  final SceneLook look;

  SceneTones get _tones => SceneTones.of(look.season, Tokens.palette);
  Paint get _pole => buildFill(_tones.roof);

  void _paintWire(Canvas canvas, Offset from, Offset to, double sag) {
    final middle = (from + to) / 2;
    canvas.drawPath(
      Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(middle.dx, middle.dy + sag, to.dx, to.dy),
      buildLine(_tones.beam, 1),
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

  // along the top of both
  static final _branchSnow = buildPath(
    'M-10,-5.5C-4.67,-2.83 0.33,-0.8 5,0.6C12.33,2.2 20,3.4 28,4.2'
    'C37.33,4.87 46.67,5.2 56,5.2C65.33,5.2 74.33,5.8 83,7L82,8.4'
    'C74,7.73 65.33,7.4 56,7.4C46.67,7.4 37,7.2 27,6.8'
    'C18.33,5.87 10.33,4.53 3,2.8C-3,1.33 -7.67,-0.6 -11,-3Z'
    'M33,6.6C37,7.93 41.83,10.9 47.5,15.5L46.5,16.6C42.17,13.2 37.67,10.67 33,9Z',
  );

  void _paintBranch(Canvas canvas) {
    final wood = buildFill(_tones.wood);
    for (final branch in _branch) {
      canvas.drawPath(branch, wood);
    }
    if (look.season == SceneSeason.winter) {
      canvas.drawPath(_branchSnow, buildFill(Tokens.sceneBranchSnow));
    }
    drawSeasonBranch(
      canvas,
      look.season,
      _blossoms,
      green: Tokens.sceneLeafSummer,
      red: Tokens.sceneLeafFall,
    );
  }
}

class _ScenePainter extends _SceneParts {
  const _ScenePainter(super.look);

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
    drawAt(
      canvas,
      house,
      _floor,
      () => drawOldHouse(canvas, season: look.season, lit: look.lit),
    );
    drawAt(canvas, Tokens.sceneBranchLeft, 0, () => _paintBranch(canvas));
    _paintRail(canvas, size.height);
    canvas.restore();
  }

  static final _lampArm = buildPath(
    'M8,${_lampY - 3}C18,${_lampY - 12} 28,${_lampY - 11} 31,${_lampY - 4}'
    'L29.3,${_lampY - 3}C26,${_lampY - 9} 18,${_lampY - 9} 8,${_lampY + 1}Z',
  );
  static final _lampShade = buildPath(
    'M27.5,${_lampY - 4}H33.5L39,${_lampY + 4}H22Z',
  );
  static final _lampSnow = buildPath(
    'M26,${_lampY - 3}C28.67,${_lampY - 6.33} 31.67,${_lampY - 6.33} '
    '35,${_lampY - 3}L36.5,${_lampY - 1}H24.5Z',
  );
  static final _bulb = buildPath(
    'M25.5,${_lampY + 4}C26,${_lampY + 8} 35,${_lampY + 8} '
    '35.5,${_lampY + 4}Z',
  );

  // the pole the Nekomimi hangs on, its lamp, and the line over Settings
  void _paintRail(Canvas canvas, double height) {
    final foot =
        height - Tokens.railItemSize - Tokens.space2 * 2 - Tokens.space1;
    canvas
      ..drawRect(Rect.fromLTWH(3, 2, 5, foot), _pole)
      ..drawRect(const Rect.fromLTWH(0, ShellScene.beam, 47, 2.8), _pole)
      ..drawPath(_lampArm, _pole)
      ..drawPath(_lampShade, buildFill(_tones.roof))
      ..drawPath(_bulb, buildFill(look.lit ? _tones.lit : Tokens.sceneDark))
      ..drawRect(
        Rect.fromLTWH(0, foot, Tokens.railWidth, 1.6),
        buildFill(_tones.beam),
      );
    if (look.season == SceneSeason.winter) {
      canvas.drawPath(_lampSnow, buildFill(Tokens.sceneSnow));
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) => old.look != look;
}

class _PhoneScenePainter extends _SceneParts {
  const _PhoneScenePainter(
    super.look, {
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
      drawAt(
        canvas,
        left,
        floor,
        () => drawOldHouse(canvas, season: look.season, lit: look.lit),
      );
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
      old.look != look || old.house != house || old.branch != branch;
}
