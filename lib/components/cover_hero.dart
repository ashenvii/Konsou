import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// A cover that flies between the Library and a title's page: a card's or a
/// row's cover and the picture on the page it opens, matched by [entryId]. It
/// flies out as the page fades in and home as it fades out. With no entry it
/// is the cover alone.
class CoverHero extends StatelessWidget {
  const CoverHero({super.key, required this.entryId, required this.child})
    : _melts = false;

  /// The place on a title's page the cover flies to, where the picture is
  /// drawn already: the cover melts into it as it lands.
  const CoverHero.melting({super.key, required this.entryId})
    : child = const SizedBox.expand(),
      _melts = true;

  final String? entryId;
  final Widget child;
  final bool _melts;

  // gone by the time it lands, on the way home there from the start
  static final _melt = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 3),
  ]);

  static Widget _flyCover(
    BuildContext context,
    Animation<double> animation,
    HeroFlightDirection direction,
    BuildContext from,
    BuildContext to,
  ) {
    final cover = direction == HeroFlightDirection.push ? from : to;
    return FadeTransition(
      opacity: animation.drive(_melt),
      child: ClipRRect(
        borderRadius: Tokens.coverCorners,
        child: FittedBox(
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          child: (cover.widget as Hero).child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => switch (entryId) {
    final id? => Hero(
      tag: (#cover, id),
      flightShuttleBuilder: _melts ? _flyCover : null,
      child: child,
    ),
    null => child,
  };
}
