import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design/tokens.dart';
import 'nekomimi_player.dart';
import 'nekomimi_props.dart';
import 'nekomimi_puppet.dart';
import 'nekomimi_set.dart';
import 'shuffle_bag.dart';

/// Everything the Nekomimi does on the Support page.
enum NekomimiAct {
  dot,
  pop,
  bounce,
  spin,
  pat,
  look,
  tilt,
  doze,
  hide,
  wink,
  stare,
  poke,
  dark,
  pile,
  huge,
}

/// What he does next, by chance: one set for when the page opens, one for now
/// and then, one for when he is left alone. Each is shuffled on its own.
class NekomimiLuck {
  NekomimiLuck({math.Random? random}) : random = random ?? math.Random();

  final math.Random random;

  /// What he did last, on this visit to the page or the one before.
  NekomimiAct? last;

  late final ShuffleBag<NekomimiAct> opening = ShuffleBag(const [
    NekomimiAct.dot,
    NekomimiAct.pop,
    NekomimiAct.bounce,
    NekomimiAct.spin,
    NekomimiAct.pat,
  ], random: random);

  late final ShuffleBag<NekomimiAct> between = ShuffleBag(const [
    NekomimiAct.look,
    NekomimiAct.tilt,
    NekomimiAct.doze,
    NekomimiAct.hide,
    NekomimiAct.wink,
    NekomimiAct.stare,
    NekomimiAct.pat,
    NekomimiAct.bounce,
    NekomimiAct.spin,
  ], random: random);

  late final ShuffleBag<NekomimiAct> long = ShuffleBag(const [
    NekomimiAct.dark,
    NekomimiAct.pile,
    NekomimiAct.huge,
  ], random: random);
}

/// The one [NekomimiLuck] of a run of the app, so the next visit to the page
/// goes on where the last one stopped.
final nekomimiLuckProvider = Provider<NekomimiLuck>((ref) => NekomimiLuck());

/// The acts as they were drawn for the page: poses, distances, order, times.
/// Every act starts at rest; whoever plays it puts him back to rest after.
class NekomimiActs {
  NekomimiActs(this._set, this._random);

  final NekomimiSet _set;
  final math.Random _random;

  NekomimiPuppet get _cat => _set.cat;

  Iterable<Beat> play(NekomimiAct act) => switch (act) {
    NekomimiAct.dot => _dot(),
    NekomimiAct.pop => _pop(),
    NekomimiAct.bounce => _bounce(),
    NekomimiAct.spin => _spin(),
    NekomimiAct.pat => _pat(),
    NekomimiAct.look => _look(),
    NekomimiAct.tilt => _tilt(),
    NekomimiAct.doze => _doze(),
    NekomimiAct.hide => _hide(),
    NekomimiAct.wink => _wink(),
    NekomimiAct.stare => _stare(),
    NekomimiAct.poke => _poke(),
    NekomimiAct.dark => _dark(),
    NekomimiAct.pile => _pile(),
    NekomimiAct.huge => _huge(),
  };

  Iterable<Beat> blink([NekomimiPuppet? who]) sync* {
    final cat = who ?? _cat;
    final face = cat.face;
    if (face == NekomimiFace.happy) return;
    cat.eyes(NekomimiFace.shut);
    yield const Beat(130);
    cat.eyes(face);
  }

  // gentle at both ends
  static double _soft(double t) =>
      t < 0.5 ? 2 * t * t : 1 - (2 - 2 * t) * (2 - 2 * t) / 2;

  Beat _jump(
    double from,
    double to,
    double high,
    double time, [
    void Function(double share)? move,
  ]) => Beat(
    time,
    move: (share) {
      _cat.hop.set([
        from + (to - from) * share,
        -4 * high * share * (1 - share),
      ]);
      move?.call(share);
    },
  );

  Iterable<Beat> _land() sync* {
    _set.tapKey();
    _cat.pose(y: 3, wide: 1.08, tall: 0.86);
    yield const Beat(120);
    _cat.pose();
  }

  /// Turned [halves] half circles round himself, flat as a coin.
  void _turn(double halves, {double y = 0}) {
    final side = math.cos(halves * math.pi);
    _cat
      ..turned = side < 0
      ..pose(y: y, wide: math.max(0.1, side.abs()));
  }

  Iterable<Beat> _look() sync* {
    for (final (x, y, time) in const [
      (-1.0, 0.0, 700.0),
      (1.0, -0.3, 800.0),
      (0.0, 1.0, 600.0),
    ]) {
      _cat.look(x, y);
      yield Beat(time);
    }
    _cat.look(0, 0);
    yield const Beat(500);
    yield* blink();
  }

  Iterable<Beat> _stare() sync* {
    _cat
      ..pose(y: -1.5, wide: 1.04, tall: 1.04)
      ..eyes(NekomimiFace.wide);
    yield const Beat(1700);
    yield* blink();
    yield const Beat(1500);
    yield* blink();
    yield const Beat(180);
    yield* blink();
    yield const Beat(1100);
  }

  Iterable<Beat> _tilt() sync* {
    _cat.pose(turn: 9);
    yield const Beat(1100);
    yield* blink();
    yield const Beat(500);
    _cat.pose(turn: -7);
    yield const Beat(1000);
  }

  Iterable<Beat> _wink() sync* {
    yield const Beat(250);
    _cat
      ..wink()
      ..pose(turn: 4);
    yield const Beat(420);
  }

  Iterable<Beat> _doze() sync* {
    _cat.eyes(NekomimiFace.half);
    yield const Beat(900);
    _cat
      ..eyes(NekomimiFace.shut)
      ..slow = true
      ..pose(y: 5, turn: 5);
    yield const Beat(1900);
    _cat
      ..slow = false
      ..pose(y: -3)
      ..eyes(NekomimiFace.wide);
    yield const Beat(700);
    _cat.look(-1, 0);
    yield const Beat(350);
    _cat.look(1, 0);
    yield const Beat(350);
  }

  Iterable<Beat> _hide() sync* {
    _cat.look(0, 0.6);
    yield const Beat(250);
    _cat.pose(y: 30);
    yield const Beat(1500);
    _cat
      ..pose(y: 8)
      ..look(-1, -0.4);
    yield const Beat(900);
    _cat.look(1, -0.4);
    yield const Beat(800);
  }

  Iterable<Beat> _poke() sync* {
    _cat
      ..eyes(NekomimiFace.shut)
      ..pose(y: 4, wide: 1.07, tall: 0.88);
    yield const Beat(150);
    _cat.pose(y: -2, wide: 0.97, tall: 1.05);
    yield const Beat(160);
    _cat
      ..pose()
      ..eyes(NekomimiFace.happy);
    yield const Beat(1300);
  }

  Iterable<Beat> _pat() sync* {
    _cat.look(0.2, 1);
    yield const Beat(450);
    final paw = _cat.paws[1];
    for (var i = 0; i < 3; i++) {
      paw.to(const [-15, -14]);
      yield const Beat(190);
      paw.to(const [7, 0]);
      yield const Beat(90);
      _set.tapKey();
      yield const Beat(130);
    }
    paw.to(const [0, 0]);
    _cat
      ..look(0, 0)
      ..eyes(NekomimiFace.happy);
    yield const Beat(1300);
  }

  Iterable<Beat> _bounce() sync* {
    _cat.pose(y: 4, wide: 1.06, tall: 0.9);
    yield const Beat(250);
    final high = _set.place().catHeight;
    for (final (share, time) in const [(0.5, 380.0), (0.9, 520.0)]) {
      _cat.pose();
      yield _jump(0, 0, high * share, time);
      yield* _land();
    }
    _cat
      ..eyes(NekomimiFace.wide)
      ..raw = true;
    yield _jump(0, 0, high * 1.7, 760, (share) => _turn(share * 4));
    _cat
      ..turned = false
      ..raw = false;
    yield* _land();
    _cat.eyes(NekomimiFace.happy);
    yield const Beat(1200);
  }

  Iterable<Beat> _spin() sync* {
    _cat.eyes(NekomimiFace.wide);
    yield const Beat(350);
    _cat
      ..showPaws(false)
      ..raw = true;
    yield Beat(
      2600,
      move: (share) {
        final gone = _soft(share);
        _turn(gone * 18, y: -2 - 2 * math.sin(gone * 40).abs());
      },
    );
    _cat
      ..raw = false
      ..turned = false
      ..showPaws(true)
      ..eyes(NekomimiFace.half);
    // dizzy
    yield Beat(
      1500,
      move: (share) {
        final angle = share * math.pi * 5;
        _cat
          ..look(math.cos(angle), math.sin(angle))
          ..pose(turn: math.sin(angle * 0.8) * 8 * (1 - share));
      },
    );
    _cat
      ..pose()
      ..look(0, 0)
      ..eyes(NekomimiFace.happy);
    yield const Beat(900);
  }

  Iterable<Beat> _dot() sync* {
    final place = _set.place();
    final Size(:width, :height) = place.size;
    final him = place.cat.center;
    final wide = place.cat.width;
    final spot = Offset(
      place.key.left + (place.upright ? 52 : 34),
      place.key.top + 4,
    );
    final way = [
      Offset(width + 10, height * 0.2),
      Offset(width * 0.55, height * 0.16),
      Offset(width * 0.86, height * 0.4),
      Offset(width * 0.25, height * 0.3),
      Offset(width * 0.12, height * 0.55),
      Offset(width * 0.6, height * 0.5),
      him + Offset(wide * 0.9, -wide * 1.1),
      him + Offset(-wide * 1.2, -wide * 0.9),
      spot - const Offset(0, 3),
    ];
    final dot = LaserDot(_set.clock, way.first);
    _set.props.add(dot);
    _cat.eyes(NekomimiFace.wide);
    yield Beat(
      4600,
      move: (share) {
        final at = _along(way, _soft(share));
        dot.put(at);
        _lookAt(_cat, him, at);
      },
    );
    yield const Beat(350);
    for (var i = 0; i < 5; i++) {
      _cat.pose(y: 3, turn: i.isOdd ? 5 : -5);
      yield const Beat(110);
    }
    _cat.pose();
    final far = spot.dx - him.dx;
    yield _jump(0, far, wide * 0.9, 420);
    dot.shown = false;
    yield* _land();
    _cat
      ..eyes(NekomimiFace.open)
      ..look(0, 1);
    yield const Beat(650);
    // it sits on his forehead now
    _cat.look(0, 0);
    dot
      ..put(Offset(spot.dx, him.dy - wide * 0.02))
      ..shown = true;
    yield const Beat(700);
    _cat
      ..eyes(NekomimiFace.wide)
      ..crossEyes();
    yield const Beat(1500);
    dot.send(Offset(width + 30, height * 0.2));
    _cat
      ..eyes(NekomimiFace.open)
      ..look(1, -0.8);
    yield const Beat(700);
    _set.props.remove(dot);
    _cat.look(0, 0);
    yield* blink();
    yield _jump(far, 0, wide * 0.7, 420);
    yield* _land();
    _cat.eyes(NekomimiFace.happy);
    yield const Beat(1100);
  }

  /// The point [share] of the way through [points], on a smooth line.
  static Offset _along(List<Offset> points, double share) {
    final last = points.length - 1;
    final i = math.min(last - 1, (share * last).floor());
    final t = share * last - i;
    final before = points[math.max(0, i - 1)];
    final from = points[i];
    final to = points[i + 1];
    final after = points[math.min(last, i + 2)];
    return (from * 2 +
            (to - before) * t +
            (before * 2 - from * 5 + to * 4 - after) * (t * t) +
            (from * 3 - before - to * 3 + after) * (t * t * t)) *
        0.5;
  }

  static void _lookAt(NekomimiPuppet cat, Offset from, Offset at) {
    final way = at - from;
    final far = math.max(1, way.distance);
    cat.look(way.dx / far, way.dy / far);
  }

  Iterable<Beat> _pop() sync* {
    final place = _set.place();
    final Size(:width, :height) = place.size;
    final up = place.upright;
    final wide = place.fit(76, 92, 150);
    final half = wide * PeekingNekomimi.showing / 2;
    yield const Beat(250);
    _cat
      ..pose(y: 52)
      ..showPaws(false);
    yield const Beat(420);
    final spots = [
      (Offset(width - half, height * 0.3), -1),
      (Offset(half, height * (up ? 0.5 : 0.42)), 1),
      (Offset(width * place.fit(0.42, 0.42, 0.62), half), 2),
      if (!up) (Offset(width * 0.72, height - half), 0),
    ];
    for (final (i, (at, turn)) in spots.indexed) {
      final other = PeekingNekomimi(_set.clock, at: at, width: wide, turn: turn)
        ..show(true);
      _set.props.add(other);
      yield const Beat(480);
      other.cat.look(i.isOdd ? 0.6 : -0.6, 0.2);
      yield const Beat(330);
      other.cat.look(0, 0);
      if (i == 1) other.cat.eyes(NekomimiFace.wide);
      yield const Beat(280);
      other.cat.eyes(NekomimiFace.happy);
      yield const Beat(380);
      other.show(false);
      yield const Beat(240);
    }
    yield const Beat(350);
    _set.props.clear();
    _cat
      ..showPaws(true)
      ..pose(y: -4)
      ..eyes(NekomimiFace.happy);
    yield const Beat(220);
    _cat.pose();
    yield const Beat(1200);
  }

  /// He comes up slowly over the key, looks both ways and holds on again.
  Iterable<Beat> _peekBack() sync* {
    _cat
      ..slow = true
      ..eyes(NekomimiFace.wide)
      ..pose(y: 22);
    yield const Beat(1400);
    _cat.look(-1, -0.3);
    yield const Beat(800);
    _cat.look(1, -0.3);
    yield const Beat(800);
    _cat
      ..slow = false
      ..showPaws(true)
      ..pose()
      ..look(0, 0);
    yield const Beat(500);
    yield* blink();
  }

  Iterable<Beat> _dark() sync* {
    final place = _set.place();
    _cat.look(0.6, -0.8);
    for (final (light, time) in const [
      (0.25, 90.0),
      (1.0, 260.0),
      (0.1, 120.0),
      (0.8, 420.0),
      (0.05, 90.0),
      (0.5, 130.0),
    ]) {
      _set.dim(light);
      yield Beat(time);
    }
    _set.dim(0, time: 160);
    _cat
      ..eyes(NekomimiFace.wide)
      ..pose(y: 10);
    yield const Beat(1100);
    _cat.look(-1, -0.4);
    yield const Beat(600);
    _cat.look(1, -0.4);
    yield const Beat(600);
    _cat.look(0, 0);

    final eyes = _placeEyes(place);
    _set.props.addAll(eyes);
    const waits = [900.0, 650.0, 480.0, 360.0, 260.0, 200.0, 160.0, 140.0];
    for (final (i, pair) in eyes.indexed) {
      pair.open(1);
      yield Beat(waits[i]);
      if (i == 1) _cat.look(0.8, -1);
    }
    yield const Beat(600);
    for (final pair in eyes) {
      final way = place.key.center - pair.at;
      pair.look(way.dx / way.distance, way.dy / way.distance);
    }
    _cat.pose(y: 16);
    yield const Beat(1300);
    for (final pair in eyes) {
      pair.look(0, 0);
    }
    yield const Beat(900);
    for (final pair in eyes) {
      pair.open(0.1);
    }
    yield const Beat(140);
    for (final pair in eyes) {
      pair.open(1);
    }
    yield const Beat(900);
    for (final pair in eyes) {
      pair.open(0.32);
    }
    _cat
      ..eyes(NekomimiFace.half)
      ..look(0, 0)
      ..pose();
    yield const Beat(2000);
    for (final pair in eyes.reversed) {
      pair.open(0);
      yield const Beat(150);
    }
    yield const Beat(700);
    _set.props.clear();
    _cat.eyes(NekomimiFace.open);
    yield* blink();
    yield const Beat(300);
    _cat.rest();
    yield* _wink();
  }

  // where eyes open in the dark: across, down and how large, as shares
  static const _eyesUpright = [
    (0.68, 0.2, 0.2),
    (0.2, 0.33, 0.13),
    (0.78, 0.43, 0.12),
    (0.34, 0.14, 0.09),
    (0.42, 0.52, 0.24),
    (0.12, 0.6, 0.08),
    (0.84, 0.62, 0.09),
    (0.55, 0.34, 0.07),
  ];
  static const _eyesAcross = [
    (0.72, 0.3, 0.17),
    (0.5, 0.18, 0.07),
    (0.88, 0.58, 0.09),
    (0.56, 0.62, 0.13),
    (0.3, 0.24, 0.09),
    (0.92, 0.2, 0.05),
    (0.74, 0.82, 0.07),
    (0.4, 0.44, 0.05),
  ];
  static const _eyesWidest = 1210.0;

  List<NightEyes> _placeEyes(StagePlace place) {
    final Size(:width, :height) = place.size;
    final unit = math.min(math.min(width, height * 1.6), _eyesWidest);
    // none on the key, on its address or on him
    final kept = Rect.fromLTRB(
      place.key.left,
      place.key.top - place.catHeight,
      place.key.right,
      place.key.bottom + place.key.height,
    );
    return [
      for (final (x, y, size) in place.upright ? _eyesUpright : _eyesAcross)
        if (Rect.fromCenter(
              center: Offset(x * width, y * height),
              width: size * unit,
              height: size * unit,
            )
            case final box when !box.overlaps(kept))
          NightEyes(_set.clock, at: box.center, size: box.width),
    ];
  }

  Iterable<Beat> _pile() sync* {
    final place = _set.place();
    final Size(:width, :height) = place.size;
    final StagePlace(:key, :cat, upright: up) = place;
    final count = math.max(3, (width / place.fit(60, 60, 112)).round());
    final wide = width / count;
    final tall = wide * FallingHead.tall;
    bool onHim(int i) =>
        i * wide + wide > cat.left + 6 && i * wide < cat.right - 6;
    bool onKey(int i) =>
        i * wide + wide > key.left - 4 && i * wide < key.right + 4;
    // how high each column has grown: from the floor, the key or his head
    final tops = [
      for (var i = 0; i < count; i++)
        if (onHim(i))
          cat.top + wide * 0.1
        else if (up || onKey(i))
          key.top - 2
        else
          height,
    ];
    final heads = <FallingHead>[];
    void drop(int i) {
      tops[i] -= tall;
      final n = heads.length;
      final head = FallingHead(
        _set.clock,
        at: Offset(i * wide, tops[i]),
        width: wide,
        color: switch (n % 9) {
          4 => Tokens.popFill,
          7 => Tokens.onPicture,
          _ => Tokens.nekomimi,
        },
        face: n % 4 == 0 ? NekomimiFace.happy : NekomimiFace.open,
      );
      heads.add(head);
      _set.props.add(head);
    }

    void each(void Function(NekomimiPuppet cat) change) {
      for (final head in heads) {
        change(head.cat);
      }
    }

    _cat.look(0, -1);
    yield const Beat(700);
    drop(up ? 1 : count - 3);
    yield const Beat(900);
    _cat.look(-0.6, -0.6);
    yield const Beat(500);
    drop([for (var i = 0; i < count; i++) i].firstWhere(onHim));
    yield const Beat(560);
    _cat
      ..pose(y: 7, wide: 1.05, tall: 0.84)
      ..eyes(NekomimiFace.half);
    yield const Beat(700);

    // a big page takes more heads, so they come quicker and it fills as fast
    final left = tops.fold(
      0,
      (sum, top) => sum + (math.max(0, top) / tall).ceil(),
    );
    final quickest = math.min(up ? 48.0 : 34.0, 2600 / math.max(1, left));
    var gap = 230.0;
    for (;;) {
      var next = -1;
      var lowest = double.negativeInfinity;
      for (var i = 0; i < count; i++) {
        if (tops[i] <= -tall * 0.2) continue;
        final low = tops[i] + _random.nextDouble() * tall * 1.6;
        if (low > lowest) (next, lowest) = (i, low);
      }
      if (next < 0) break;
      drop(next);
      yield Beat(gap);
      gap = math.max(quickest, gap * 0.86);
    }
    yield const Beat(700);
    _set.dim(0);
    each(
      (cat) => cat
        ..eyes(NekomimiFace.open)
        ..look(0, 0),
    );
    yield const Beat(900);
    each((cat) => cat.eyes(NekomimiFace.shut));
    yield const Beat(140);
    each((cat) => cat.eyes(NekomimiFace.open));
    yield const Beat(1000);
    each((cat) => cat.eyes(NekomimiFace.half));
    yield const Beat(1500);
    for (final head in heads) {
      head.drop(height, _random.nextDouble() * 260);
    }
    _cat
      ..pose(y: 52)
      ..showPaws(false);
    yield const Beat(900);
    _set.props.clear();
    yield const Beat(600);
    yield* _peekBack();
  }

  Iterable<Beat> _huge() sync* {
    final place = _set.place();
    final StagePlace(:key, :size, upright: up) = place;
    final wide = place.fit(270, 300, 620);
    final big = PeekingNekomimi.huge(
      _set.clock,
      at: Offset(
        up ? size.width / 2 : key.right + (size.width - key.right) * 0.52,
        (up ? key.top - 2 : size.height) - wide * PeekingNekomimi.showing / 2,
      ),
      width: wide,
    );
    _set.props.add(big);
    big.cat.look(0, 0.2);
    // something shakes the key
    for (var i = 0; i < 2; i++) {
      _set.tapKey();
      _cat
        ..look(up ? -0.4 : 1, -1)
        ..pose(y: -3);
      yield const Beat(130);
      _cat.pose();
      yield const Beat(500);
    }
    big.show(true);
    _cat.eyes(NekomimiFace.wide);
    _set.player.cue(1200, () => _set.dim(0, time: 1600));
    yield Beat(up ? 650 : 1500);
    _cat
      ..pose(y: 52)
      ..showPaws(false);
    yield Beat(up ? 3550 : 2700);
    yield* blink(big.cat);
    yield const Beat(900);
    _lookAt(big.cat, big.middle, key.center);
    yield const Beat(1300);
    big.cat.look(0, 0);
    yield const Beat(700);
    big.cat.eyes(NekomimiFace.half);
    yield const Beat(1000);
    big.cat.eyes(NekomimiFace.slit);
    yield const Beat(1900);
    big.show(false);
    yield const Beat(3300);
    _set.props.clear();
    yield const Beat(500);
    yield* _peekBack();
  }
}
