import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import 'nekomimi_puppet.dart';

/// Something an act puts on the page beside the Nekomimi on the key.
sealed class StageProp {
  void paint(Canvas canvas);
}

/// The red light he chases, a point with a glow round it.
class LaserDot extends StageProp {
  LaserDot(StageClock clock, Offset at)
    : _at = Eased(clock, [at.dx, at.dy], time: 350, curve: Curves.easeIn);

  final Eased _at;
  bool shown = true;

  void put(Offset at) => _at.set([at.dx, at.dy]);

  void send(Offset at) => _at.to([at.dx, at.dy]);

  static const _radius = 7.0;
  static final _core = Paint()..color = Tokens.laser;
  static final _near = Paint()
    ..color = Tokens.laser.withValues(alpha: 0.6)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
  static final _far = Paint()
    ..color = Tokens.laser.withValues(alpha: 0.33)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 13);

  @override
  void paint(Canvas canvas) {
    if (!shown) return;
    final [x, y] = _at.value;
    final at = Offset(x, y);
    canvas.drawCircle(at, _radius + 10, _far);
    canvas.drawCircle(at, _radius + 3, _near);
    canvas.drawCircle(at, _radius, _core);
  }
}

/// Another Nekomimi who looks out from an edge: [width] wide, the middle of
/// what shows of him at [at], his ears turned [turn] quarters from up.
class PeekingNekomimi extends StageProp {
  PeekingNekomimi(
    StageClock clock, {
    required this.at,
    required this.width,
    this.turn = 0,
  }) : cat = NekomimiPuppet(clock),
       _up = Eased(clock, const [0], time: 320);

  /// The big one: everything about him takes its time.
  PeekingNekomimi.huge(
    StageClock clock, {
    required this.at,
    required this.width,
  }) : turn = 0,
       cat = NekomimiPuppet(
         clock,
         faceTime: 700,
         faceCurve: Curves.ease,
         eyeTime: 600,
       ),
       _up = Eased(
         clock,
         const [0],
         time: 3400,
         curve: const Cubic(0.3, 0, 0.2, 1),
       );

  final Offset at;
  final double width;
  final int turn;
  final NekomimiPuppet cat;
  final Eased _up;

  /// How much of him shows at most, as a share of his width.
  static const showing = 0.86;
  // a little more than his whole height, as a share of his width
  static const _away = 1.092;
  static const _columns = 42.0;

  void show(bool up) => _up.to([up ? 1 : 0]);

  /// The middle of his whole head and neck once he is up.
  Offset get middle => at + Offset(0, width * (24 / _columns - showing / 2));

  @override
  void paint(Canvas canvas) {
    final away = 1 - _up.value.single;
    if (away >= 1) return;
    final tall = width * showing;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.rotate(turn * math.pi / 2);
    canvas.translate(-width / 2, -tall / 2);
    canvas.clipRect(Rect.fromLTWH(0, 0, width, tall));
    canvas.translate(0, away * width * _away);
    canvas.scale(width / _columns);
    canvas.translate(1, 0);
    cat.draw(canvas);
    canvas.restore();
  }
}

/// Two eyes that open in the dark.
class NightEyes extends StageProp {
  NightEyes(StageClock clock, {required this.at, required this.size})
    : _lid = Eased(clock, const [0], time: 160, curve: Curves.ease),
      _look = Eased(clock, const [0, 0], time: 160, curve: Curves.ease);

  final Offset at;
  final double size;
  final Eased _lid;
  final Eased _look;

  void open(double share) => _lid.to([share]);

  void look(double x, double y) => _look.to([x * 2.8, y * 2.4]);

  static final _eye = Paint()..color = Tokens.nekomimi;
  static final _pupil = Paint()..color = Tokens.supportGround;

  @override
  void paint(Canvas canvas) {
    final lid = _lid.value.single;
    if (lid <= 0) return;
    final [x, y] = _look.value;
    canvas.save();
    canvas.translate(at.dx, at.dy);
    canvas.scale(size / 40, size / 40 * lid);
    for (final middle in const [-9.0, 9.0]) {
      canvas.drawRect(Rect.fromLTWH(middle - 5, -6, 10, 12), _eye);
      canvas.drawRect(Rect.fromLTWH(middle - 2 + x, -3.5 + y, 4, 7), _pupil);
    }
    canvas.restore();
  }
}

/// A head that drops from over the page and lands with a squash, one of the
/// many that fill it. Its top left corner ends at [at].
class FallingHead extends StageProp {
  FallingHead(
    this._clock, {
    required this.at,
    required this.width,
    required this.color,
    required NekomimiFace face,
  }) : cat = NekomimiPuppet(_clock, face: face),
       _start = _clock.now,
       _time = 260 + math.sqrt(math.max(0, at.dy + width * tall)) * 14,
       _gone = Eased(
         _clock,
         const [0],
         time: 500,
         curve: const Cubic(0.5, 0, 0.8, 0.6),
       ) {
    _clock.movingUntil = math.max(_clock.movingUntil, _start + _time);
  }

  /// A head's height, as a share of its width.
  static const tall = 1.05;
  static const _fall = Cubic(0.5, 0, 0.9, 0.7);

  final StageClock _clock;
  final Offset at;
  final double width;
  final Color color;
  final NekomimiPuppet cat;
  final double _start;
  final double _time;
  final Eased _gone;

  /// Falls on, off a page [height] tall, after [wait].
  void drop(double height, double wait) =>
      _gone.to([height + width * tall], wait: wait);

  @override
  void paint(Canvas canvas) {
    final high = width * tall;
    final share = ((_clock.now - _start) / _time).clamp(0.0, 1.0);
    var down = _gone.value.single;
    var squash = 0.0;
    if (share < 0.8) {
      down -= (at.dy + high * 1.5) * (1 - _fall.transform(share / 0.8));
    } else if (share < 0.88) {
      squash = Curves.easeOut.transform((share - 0.8) / 0.08);
    } else {
      squash = (1 - share) / 0.12;
    }
    canvas.save();
    canvas.translate(
      at.dx + width / 2,
      at.dy + high / 2 + down + squash * 0.04 * high,
    );
    canvas.scale(1 + 0.07 * squash, 1 - 0.1 * squash);
    canvas.translate(-width / 2, -high / 2);
    canvas.scale(width / 40);
    cat.draw(canvas, color: color, short: true);
    canvas.restore();
  }
}
