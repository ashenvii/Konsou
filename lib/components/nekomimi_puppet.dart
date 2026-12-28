import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';

/// The time everything on his stage moves by, in milliseconds.
/// Painters listen to it, and [movingUntil] says when the last move is over.
class StageClock extends ChangeNotifier {
  double now = 0;
  double movingUntil = 0;

  void tick() => notifyListeners();
}

/// Numbers that ease from where they are to where they are sent, by a
/// [StageClock]. Sent somewhere else on the way, they turn off from there.
class Eased {
  Eased(this._clock, List<double> at, {this.time = _usual, this.curve = _give})
    : _from = at,
      _to = at;

  static const _usual = 280.0;
  static const _give = Cubic(0.3, 1.3, 0.5, 1);

  final StageClock _clock;

  /// How long a move takes, in milliseconds, and how it goes, unless the move
  /// says otherwise.
  double time;
  Curve curve;

  List<double> _from;
  List<double> _to;
  double _start = 0;
  double _time = 0;
  Curve _curve = _give;

  List<double> get value {
    final gone = _clock.now - _start;
    if (gone >= _time) return _to;
    if (gone <= 0) return _from;
    final share = _curve.transform(gone / _time);
    return [
      for (var i = 0; i < _to.length; i++)
        _from[i] + (_to[i] - _from[i]) * share,
    ];
  }

  void to(List<double> target, {double? time, Curve? curve, double wait = 0}) {
    if (!_same(target, _to)) {
      _from = value;
      _to = target;
      _start = _clock.now + wait;
      _time = time ?? this.time;
      _curve = curve ?? this.curve;
    }
    _clock.movingUntil = math.max(_clock.movingUntil, _start + _time);
  }

  void set(List<double> target) {
    _from = _to = target;
    _time = 0;
  }

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// How the Nekomimi holds his eyes. Happy is the closed smile of the icon.
enum NekomimiFace {
  happy(1, 1),
  open(1, 1),
  wide(1.2, 1.2),
  half(1, 0.4),
  slit(1, 0.26),
  shut(1, 0.1);

  const NekomimiFace(this.across, this.tall);

  final double across;
  final double tall;
}

/// The Nekomimi as he is right now: how he is turned, where he looks, his
/// eyes and his paws. The head, the ears and the smile are the app icon's.
class NekomimiPuppet {
  NekomimiPuppet(
    StageClock clock, {
    double faceTime = 280,
    Curve faceCurve = const Cubic(0.3, 1.3, 0.5, 1),
    double eyeTime = 90,
    NekomimiFace face = NekomimiFace.open,
  }) : _face = face,
       _pose = Eased(clock, _still),
       _look = Eased(clock, const [0, 0], time: faceTime, curve: faceCurve),
       _glint = Eased(clock, const [0, 0]),
       _eyes = [
         for (var i = 0; i < 2; i++)
           Eased(clock, [0, 0, face.across, face.tall], time: eyeTime),
       ],
       _open = Eased(
         clock,
         [face == NekomimiFace.happy ? 0 : 1],
         time: 80,
         curve: Curves.ease,
       ),
       paws = [
         for (var i = 0; i < 2; i++) Eased(clock, const [0, 0]),
       ],
       pawsShown = Eased(clock, const [1], time: 250, curve: Curves.ease),
       hop = Eased(clock, const [0, 0], time: 160, curve: Curves.easeOut),
       rise = Eased(clock, const [0], time: 600);

  // across, down, turn in degrees, wide, tall
  static const _still = [0.0, 0.0, 0.0, 1.0, 1.0];

  final Eased _pose;
  final Eased _look;
  final Eased _glint;
  final List<Eased> _eyes;
  final Eased _open;

  /// Each paw's way down and its turn, in degrees. The way is in pixels of a
  /// room as wide as [Tokens.nekomimiWidth].
  final List<Eased> paws;
  final Eased pawsShown;

  /// How far he is off his place on the key, in pixels.
  final Eased hop;

  /// How far he still is under the key's edge as the page opens, as a share
  /// of his height.
  final Eased rise;

  NekomimiFace _face;
  NekomimiFace get face => _face;

  /// His back is turned, in a spin.
  bool turned = false;

  /// He moves as the act says, frame by frame, with nothing easing between.
  bool raw = false;

  /// He moves as slowly as someone half asleep.
  bool slow = false;

  void pose({
    double x = 0,
    double y = 0,
    double turn = 0,
    double wide = 1,
    double tall = 1,
  }) {
    final target = [x, y, turn, wide, tall];
    if (raw) return _pose.set(target);
    _pose.to(
      target,
      time: slow ? 1600 : null,
      curve: slow ? Curves.easeInOut : null,
    );
  }

  void eyes(NekomimiFace face) {
    _face = face;
    _open.to([face == NekomimiFace.happy ? 0 : 1]);
    for (final eye in _eyes) {
      eye.to([0, 0, face.across, face.tall]);
    }
  }

  void wink() => _eyes[1].to(const [0, 0, 1, 0.1]);

  /// Both eyes on his own forehead.
  void crossEyes() {
    _eyes[0].to(const [2.5, -2, 1.1, 1.1]);
    _eyes[1].to(const [-2.5, -2, 1.1, 1.1]);
  }

  /// Looks to [x], [y], each from -1 to 1.
  void look(double x, double y) {
    _look.to([x * 2.4, y * 1.8]);
    _glint.to([x * -1.2, y * -0.8]);
  }

  /// Paws on the key or gone, at once.
  void showPaws(bool shown) {
    for (final paw in paws) {
      paw.to(const [0, 0]);
    }
    pawsShown.set([shown ? 1 : 0]);
  }

  /// Back to how he always hangs there.
  void rest() {
    pose();
    look(0, 0);
    eyes(NekomimiFace.open);
    showPaws(true);
  }

  static const _icon = AppIcons.nekomimi;

  // on the key and at an edge his neck goes on past the icon's foot, so he
  // can rise a little without showing where he ends
  static const _neck = 48;
  static final _long = _join(_icon.fills, foot: _neck);
  static final _short = _join(_icon.fills);
  static final _ears = _join(_icon.shades);
  static final _smile = _ends(_icon.lines);
  static final _mouth = _ends(_icon.thinLines);

  static Path _join(List<List<GridPoint>> shapes, {int? foot}) {
    final path = Path();
    for (final shape in shapes) {
      path.addPolygon([
        for (final (x, y) in shape)
          Offset(x.toDouble(), (y == _icon.rows ? foot ?? y : y).toDouble()),
      ], true);
    }
    return path;
  }

  static List<Offset> _ends(List<GridLine> lines) => [
    for (final (a, b) in lines)
      for (final (x, y) in [a, b]) Offset(x.toDouble(), y.toDouble()),
  ];

  static const _pivot = Offset(20, 44);
  static const _eyeAt = [Offset(12, 24), Offset(28, 24)];
  // the open eye and the light in it, from the middle of the eye
  static const _eyeBox = Rect.fromLTWH(-3.5, -5, 7, 8.5);
  static const _glintBox = Rect.fromLTWH(0.7, -3.8, 1.8, 2.2);

  static final _fill = Paint();
  static final _stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.square;

  /// Draws him on a grid of the icon's size, his ears at the top. [short]
  /// ends him where the icon ends.
  void draw(
    Canvas canvas, {
    Color color = Tokens.nekomimi,
    bool short = false,
  }) {
    final [x, y, turn, wide, tall] = _pose.value;
    canvas.save();
    canvas.translate(_pivot.dx + x, _pivot.dy + y);
    canvas.rotate(turn * math.pi / 180);
    canvas.scale(wide, tall);
    canvas.translate(-_pivot.dx, -_pivot.dy);
    canvas.drawPath(short ? _short : _long, _fill..color = color);
    canvas.drawPath(_ears, _fill..color = Tokens.nekomimiLine);
    if (!turned) _drawFace(canvas);
    canvas.restore();
  }

  void _drawFace(Canvas canvas) {
    final [x, y] = _look.value;
    final open = _open.value.single.clamp(0.0, 1.0);
    canvas.translate(x, y);
    if (open < 1) {
      _stroke
        ..color = Tokens.nekomimiLine.withValues(alpha: 1 - open)
        ..strokeWidth = _icon.lineWidth;
      canvas.drawPoints(PointMode.lines, _smile, _stroke);
    }
    if (open > 0) {
      final [glintX, glintY] = _glint.value;
      for (var i = 0; i < 2; i++) {
        final [x, y, wide, tall] = _eyes[i].value;
        canvas.save();
        canvas.translate(_eyeAt[i].dx + x, _eyeAt[i].dy + y);
        canvas.scale(wide, tall);
        canvas.drawRect(
          _eyeBox,
          _fill..color = Tokens.nekomimiLine.withValues(alpha: open),
        );
        canvas.drawRect(
          _glintBox.translate(glintX, glintY),
          _fill..color = Tokens.onPicture.withValues(alpha: open),
        );
        canvas.restore();
      }
    }
    _stroke
      ..color = Tokens.nekomimiLine
      ..strokeWidth = _icon.thinWidth;
    canvas.drawPoints(PointMode.lines, _mouth, _stroke);
  }

  /// The room he has over an edge: its height over its width, and how many
  /// units of his grid it is wide.
  static const roomShare = 62 / 84;
  static const roomGrid = 52.0;
  static const _roomMargin = Offset(6, 6);

  /// The room of a head [wide] pixels wide, its left side over [foot].
  static Rect getRoom(double wide, Offset foot) {
    final unit = wide / _icon.columns;
    final width = roomGrid * unit;
    return Rect.fromLTWH(
      foot.dx - _roomMargin.dx * unit,
      foot.dy - width * roomShare,
      width,
      width * roomShare,
    );
  }

  /// The room of a whole head [wide] pixels wide, its left side at [middle]
  /// and as far above as below it, for where he sits by himself.
  static Rect getSeat(double wide, Offset middle) {
    final unit = wide / _icon.columns;
    final half = _icon.rows / 2 * unit;
    return Rect.fromLTRB(
      middle.dx - _roomMargin.dx * unit,
      middle.dy - half - _roomMargin.dy * unit,
      middle.dx + (roomGrid - _roomMargin.dx) * unit,
      middle.dy + half,
    );
  }

  /// Draws all of him in [seat], his paws in front of him at his foot with a
  /// gap round them, as they have his own color.
  void drawSeated(Canvas canvas, Rect seat) {
    canvas.saveLayer(seat.inflate(seat.width / 4), Paint());
    drawHeadIn(canvas, seat);
    drawPawsOn(canvas, seat, gap: 1);
    canvas.restore();
  }

  /// Draws his head in [room], behind the edge that is the room's foot.
  void drawHeadIn(Canvas canvas, Rect room) {
    canvas.save();
    canvas.clipRect(room);
    canvas.translate(
      room.left,
      room.top + room.height * 1.1 * rise.value.single,
    );
    canvas.scale(room.width / roomGrid);
    canvas.translate(_roomMargin.dx, _roomMargin.dy);
    draw(canvas);
    canvas.restore();
  }

  /// Draws his paws on the edge at the foot of [room]. A [gap] in pixels
  /// round them is cut out of what the layer has under them.
  void drawPawsOn(Canvas canvas, Rect room, {double gap = 0}) {
    final alpha = pawsShown.value.single.clamp(0.0, 1.0);
    if (alpha <= 0) return;
    final unit = room.width / Tokens.nekomimiWidth;
    final wide = 18 * unit;
    final half = pawGrid.center;
    for (final (i, left) in const [12, 54].indexed) {
      final [down, turn] = paws[i].value;
      canvas.save();
      canvas.translate(
        room.left + (left + 9) * unit,
        room.bottom + (1 + down) * unit,
      );
      canvas.rotate(turn * math.pi / 180);
      canvas.scale(wide / pawGrid.width);
      canvas.translate(-half.dx, -half.dy);
      if (gap > 0) {
        canvas.drawPath(
          _paw,
          _cut..strokeWidth = 2 * gap * pawGrid.width / wide,
        );
      }
      drawPaw(canvas, alpha: alpha, toes: wide >= _toesFrom);
      canvas.restore();
    }
  }

  // the lines between the toes are only a smudge on a narrower paw
  static const _toesFrom = 7.0;

  /// A paw's own grid.
  static const pawGrid = Rect.fromLTWH(0, 0, 26, 23);
  static final _paw = Path()
    ..addPolygon(const [
      Offset(3, 0),
      Offset(23, 0),
      Offset(26, 3),
      Offset(26, 19),
      Offset(22, 23),
      Offset(4, 23),
      Offset(0, 19),
      Offset(0, 3),
    ], true);
  static const _toes = [
    Offset(9, 14),
    Offset(9, 22.5),
    Offset(17, 14),
    Offset(17, 22.5),
  ];
  static final _toe = Paint()..strokeWidth = 2;
  static final _cut = Paint()
    ..style = PaintingStyle.stroke
    ..blendMode = BlendMode.clear;

  /// Draws one paw on its own grid.
  static void drawPaw(Canvas canvas, {double alpha = 1, bool toes = true}) {
    canvas.drawPath(
      _paw,
      _fill..color = Tokens.nekomimi.withValues(alpha: alpha),
    );
    if (!toes) return;
    canvas.drawPoints(
      PointMode.lines,
      _toes,
      _toe..color = Tokens.nekomimiLine.withValues(alpha: alpha),
    );
  }
}
