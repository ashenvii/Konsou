import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import 'nekomimi_player.dart';
import 'nekomimi_props.dart';
import 'nekomimi_puppet.dart';

/// Where things are on the stage while an act plays, in the stage's pixels.
class StagePlace {
  const StagePlace({
    required this.size,
    required this.key,
    required this.catWidth,
  });

  final Size size;

  /// The Donate key.
  final Rect key;

  /// How wide the room of the Nekomimi on the key is.
  final double catWidth;

  double get catHeight => catWidth * catShare;

  /// The room's height over its width, and the units it is wide on his grid.
  static const catShare = 62 / 84;
  static const catGrid = 52.0;

  /// How far the room is from the key's right end.
  static double getInset(double catWidth) => lerpDouble(
    4,
    12,
    (catWidth - Tokens.nekomimiWidthLow) /
        (Tokens.nekomimiWidth - Tokens.nekomimiWidthLow),
  )!;

  /// His head and neck on the key, at rest.
  Rect get cat {
    final unit = catWidth / catGrid;
    return Rect.fromLTWH(
      key.right - getInset(catWidth) - catWidth + 6 * unit,
      key.top - catHeight + 6 * unit,
      40 * unit,
      48 * unit,
    );
  }

  /// The key goes across a narrow panel, with the page standing on it. Else
  /// it is a short key with the page round it.
  bool get upright => key.width > size.width * 0.6;

  /// A size for this page, between the one of a phone on its side, a phone
  /// upright and the PC's page.
  double fit(double side, double phone, double wide) {
    // the shorter side of each of those pages as it was drawn
    const atSide = 336.0;
    const atPhone = 360.0;
    const atWide = 756.0;
    final short = size.shortestSide;
    return short < atPhone
        ? lerpDouble(
            side,
            phone,
            math.max(0, (short - atSide) / (atPhone - atSide)),
          )!
        : lerpDouble(
            phone,
            wide,
            math.min(1, (short - atPhone) / (atWide - atPhone)),
          )!;
  }

  bool isNear(StagePlace other) =>
      (size.width - other.size.width).abs() < 1 &&
      (size.height - other.size.height).abs() < 1 &&
      (key.topLeft - other.key.topLeft).distance < 1 &&
      (key.bottomRight - other.key.bottomRight).distance < 1;
}

/// What an act has to play with: the Nekomimi on the key, the props over the
/// page, the page's own light and the key he taps.
class NekomimiSet {
  NekomimiSet({required this.clock, required this.player, required this.place});

  final StageClock clock;
  final StagePlayer player;

  /// Measures the stage as it is now.
  final StagePlace Function() place;

  late final cat = NekomimiPuppet(clock, face: NekomimiFace.happy);
  final List<StageProp> props = [];

  /// The props of an act that was cut short, on their way out.
  List<StageProp> leaving = const [];
  late final Eased leavingShown = Eased(
    clock,
    const [0],
    time: 250,
    curve: Curves.linear,
  );

  /// How much of the page is lit, from 0 to 1.
  late final Eased light = Eased(clock, const [1], curve: Curves.ease);

  /// The page is out: only the key and its address are left.
  final gone = ValueNotifier(false);
  bool dimmed = false;

  final tapped = ValueNotifier(false);
  static const _tap = 150.0;

  void tapKey() {
    tapped.value = true;
    player.cue(_tap, () => tapped.value = false);
  }

  void dim(double share, {double time = 0}) {
    dimmed = true;
    gone.value = share == 0;
    time == 0 ? light.set([share]) : light.to([share], time: time);
  }

  void restoreLight() {
    dimmed = false;
    gone.value = false;
    light.to(const [1], time: Tokens.motionPageBack.inMilliseconds.toDouble());
  }

  /// Ends whatever plays: he goes back to his place, the props fade and the
  /// page is there again.
  void clear() {
    // the slow moves of the act are over; what is sent home below counts anew
    clock.movingUntil = clock.now;
    if (props.isNotEmpty) {
      leaving = [...props];
      props.clear();
      leavingShown.set(const [1]);
    }
    leavingShown.to(const [0]);
    tapped.value = false;
    if (dimmed) {
      restoreLight();
    } else {
      light.to(const [1]);
    }
    cat
      ..raw = false
      ..slow = false
      ..turned = false
      ..rise.to(const [0])
      ..hop.to(const [0, 0])
      ..rest();
  }

  void dispose() {
    gone.dispose();
    tapped.dispose();
  }
}
