import 'dart:math' show max;

import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart' show RenderClipRRect;
import 'package:flutter/widgets.dart';

import '../components/close_on_escape.dart';
import '../components/open_layer.dart';
import '../components/page_dim.dart';
import '../components/sheet_hold.dart';
import '../components/spring_to.dart';
import '../design/tokens.dart';
import 'shortcuts.dart';

/// A page that comes up from the foot of a phone as a panel over the page it
/// was opened from, which stays in sight above it, dimmed. A tap on the dim,
/// Escape, Back and a pull down on a [PanelPull] close it, and it can be
/// caught and turned round on its way. With animations off it is there at once.
class PanelPage extends Page<void> {
  const PanelPage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) =>
      _PanelRoute(this, still: MediaQuery.disableAnimationsOf(context));
}

class _PanelRoute extends ModalRoute<void> {
  _PanelRoute(PanelPage page, {required this.still}) : super(settings: page);

  final bool still;

  // how fast the finger that closes it was going, in panels a second
  var _thrown = 0.0;

  @override
  bool get opaque => false;

  @override
  bool get maintainState => true;

  @override
  bool get barrierDismissible => false;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  // the dim is the panel's own, and a barrier answers a click with a sound
  @override
  Widget buildModalBarrier() => const SizedBox.shrink();

  // only for a panel that does not move: one that does is on the spring
  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Simulation? createSimulation({required bool forward}) => still
      ? null
      : SpringSimulation(
          buildSpring(),
          controller!.value,
          forward ? 1 : 0,
          forward ? 0 : -_thrown,
          // under a pixel of a panel that fills the screen
          tolerance: const Tolerance(distance: 0.001, velocity: 0.05),
          snapToEnd: true,
        );

  // a finger that was on the panel already goes on once it is closed another
  // way, and must not hold it back
  void _pull(double share) {
    if (isActive) controller!.value -= share;
  }

  // [speed] in panels a second, down
  void _release(BuildContext context, double speed) {
    if (!isActive) return;
    final pulled = 1 - controller!.value;
    if (speed > _flick || (pulled > _closesPast && speed > -_flick)) {
      _thrown = max(0, speed);
      goBack(context);
    } else if (still) {
      controller!.value = 1;
    } else {
      controller!.springTo(1, buildSpring());
    }
  }

  // a pull of this share of the panel closes it, or a flick this quick
  static const _closesPast = 0.25;
  static const _flick = 1.0;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _PanelScope(
    route: this,
    child: _PanelFrame(shown: animation, child: (settings as PanelPage).child),
  );
}

class _PanelScope extends InheritedWidget {
  const _PanelScope({required this.route, required super.child});

  final _PanelRoute route;

  @override
  bool updateShouldNotify(_PanelScope old) => old.route != route;
}

// the dim, and the panel under the clock's line
class _PanelFrame extends StatelessWidget {
  const _PanelFrame({required this.shown, required this.child});

  final Animation<double> shown;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    void close() => goBack(context);
    return CloseOnEscape(
      onClose: close,
      child: OpenLayer(
        child: Stack(
          children: [
            Positioned.fill(child: _dim(close)),
            Positioned.fill(
              top: max(
                Tokens.barHeight,
                MediaQuery.paddingOf(context).top + Tokens.space2,
              ),
              child: SlideTransition(
                position: shown.drive(
                  Tween(begin: const Offset(0, 1), end: Offset.zero),
                ),
                child: RepaintBoundary(
                  child: SheetHold(
                    child: ClipRRect(
                      borderRadius: Tokens.wellTopCorners,
                      child: MediaQuery.removePadding(
                        context: context,
                        removeTop: true,
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dim(VoidCallback close) => FadeTransition(
    opacity: shown,
    alwaysIncludeSemantics: true,
    child: PageDim(
      onClose: close,
      blocksSemantics: true,
      // the panel's own key does it, with a name
      offersClose: false,
    ),
  );
}

/// Where a finger takes hold of the [PanelPage] it is in: a pull down here
/// moves the panel with the finger. Let go past a quarter of its height, or on
/// a flick, it closes, and otherwise it springs back.
class PanelPull extends StatelessWidget {
  const PanelPull({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final route = context
        .dependOnInheritedWidgetOfExactType<_PanelScope>()
        ?.route;
    if (route == null) return child ?? const SizedBox.shrink();
    double height() =>
        context.findAncestorRenderObjectOfType<RenderClipRRect>()!.size.height;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // Close does it for a screen reader
      excludeFromSemantics: true,
      onVerticalDragUpdate: (drag) =>
          route._pull(drag.primaryDelta! / height()),
      onVerticalDragEnd: (drag) =>
          route._release(context, drag.primaryVelocity! / height()),
      child: child,
    );
  }
}
