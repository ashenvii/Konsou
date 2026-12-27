import 'package:flutter/widgets.dart';

import '../components/motion.dart';

/// A page with no barrier under it. Flutter puts a barrier under every route
/// and answers a click that reaches it with the system alert sound, which on
/// Windows is the error ding: any click on a bare part of a page played it.
///
/// It appears at once, or with [fades] fades in over the page it opens from
/// and out again on the way back, while a [CoverHero] flies between the two.
/// Under reduced motion it always appears at once.
class QuietPage extends Page<void> {
  const QuietPage({super.key, required this.child, this.fades = false});

  final Widget child;
  final bool fades;

  @override
  Route<void> createRoute(BuildContext context) => _QuietRoute(
    this,
    fades: fades && !MediaQuery.disableAnimationsOf(context),
  );
}

class _QuietRoute extends PageRoute<void> {
  _QuietRoute(QuietPage page, {required this.fades}) : super(settings: page);

  final bool fades;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => fades ? Motion.pageFadeIn : Duration.zero;

  @override
  Duration get reverseTransitionDuration =>
      fades ? Motion.pageFadeOut : Duration.zero;

  @override
  Widget buildModalBarrier() => const SizedBox.shrink();

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => (settings as QuietPage).child;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => fades
      // the same curve the cover flies on, so they land together
      ? FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.fastOutSlowIn,
          ),
          child: child,
        )
      : child;
}
