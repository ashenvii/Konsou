import 'dart:math' show max;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// A cover that flies between the Library and a title's page: a card's or a
/// row's cover and the picture on the page it opens, matched by [entryId]. It
/// flies out as the page fades in and home as it fades out. With no entry it
/// is the cover alone.
class CoverHero extends StatelessWidget {
  const CoverHero({super.key, required this.entryId, required this.child})
    : _flight = _Flight.usual;

  /// The cover on a title's page: the one that left the Library flies all the
  /// way and gives way to [child] as it lands, which has had the time to load.
  const CoverHero.landing({
    super.key,
    required this.entryId,
    required this.child,
  }) : _flight = _Flight.landing;

  /// The place on a title's page the cover flies to, where the picture is
  /// drawn already: the cover melts into it as it lands.
  const CoverHero.melting({super.key, required this.entryId})
    : child = const SizedBox.expand(),
      _flight = _Flight.melting;

  final String? entryId;
  final Widget child;
  final _Flight _flight;

  // gone by the time it lands, on the way home there from the start
  static final _melt = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 3),
  ]);

  // how much of the way a cover goes before it is stretched to twice its size
  // and looks blurred. Under a finger it has melted into the page's own
  // picture by then
  static double _sharpShare(BuildContext cover, BuildContext page) {
    if (!TouchTarget.active) return 1;
    final small = (cover.findRenderObject()! as RenderBox).size;
    final large = (page.findRenderObject()! as RenderBox).size;
    final stretch = max(large.width / small.width, large.height / small.height);
    return stretch <= 2 ? 1 : 1 / (stretch - 1);
  }

  static Widget _flyCover(
    Animation<double> animation, {
    required BuildContext cover,
    required BuildContext page,
    required bool melts,
  }) {
    final flying = ClipRRect(
      borderRadius: Tokens.coverCorners,
      child: FittedBox(
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        child: (cover.widget as Hero).child,
      ),
    );
    if (!melts) return flying;
    return FadeTransition(
      opacity: animation
          .drive(CurveTween(curve: Interval(0, _sharpShare(cover, page))))
          .drive(_melt),
      child: flying,
    );
  }

  @override
  Widget build(BuildContext context) => switch (entryId) {
    final id? => Hero(
      tag: (#cover, id),
      flightShuttleBuilder: _flight == _Flight.usual
          ? null
          : (context, animation, direction, from, to) {
              final leaves = direction == HeroFlightDirection.push;
              return _flyCover(
                animation,
                cover: leaves ? from : to,
                page: leaves ? to : from,
                melts: _flight == _Flight.melting,
              );
            },
      child: child,
    ),
    null => child,
  };
}

enum _Flight { usual, landing, melting }
