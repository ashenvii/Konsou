import 'dart:math' show max;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../components/close_on_escape.dart';
import '../components/motion.dart';
import '../components/open_layer.dart';
import '../components/page_dim.dart';
import '../components/pulled_sheet.dart';
import '../components/sheet_hold.dart';
import '../components/spring_to.dart';
import '../design/tokens.dart';
import 'shortcuts.dart';

/// A page that comes up from the foot of a phone as a panel over the page it
/// was opened from, which stays in sight above it, dimmed. A tap on the dim,
/// Escape, Back and a pull down ([SheetPull]) close it, and it can be
/// caught and turned round on its way. With animations off it is there at once.
class PanelPage extends Page<void> {
  const PanelPage({super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) =>
      _PanelRoute(this, still: MediaQuery.disableAnimationsOf(context));
}

class _PanelRoute extends ModalRoute<void> implements PulledSheet {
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
          buildSpring(response: Motion.panelResponse),
          controller!.value,
          forward ? 1 : 0,
          forward ? 0 : -_thrown,
          // under a pixel of a panel that fills the screen
          tolerance: const Tolerance(distance: 0.001, velocity: 0.05),
          snapToEnd: true,
        );

  final _panel = GlobalKey();
  double get _height => _panel.currentContext!.size!.height;

  @override
  bool get isPulled => isActive && controller!.value < 1;

  // a finger that was on the panel already goes on once it is closed another
  // way, and must not hold it back
  @override
  double pull(double pixels) {
    if (!isActive) return 0;
    final from = controller!.value;
    final to = (from - pixels / _height).clamp(0.0, 1.0);
    controller!.value = to;
    return pixels - (from - to) * _height;
  }

  @override
  void letGo(double speed) {
    if (!isPulled) return;
    final share = speed / _height;
    if (isLetGoToClose(pulled: 1 - controller!.value, speed: speed)) {
      _thrown = max(0, share);
      goBack(_panel.currentContext!);
    } else if (still) {
      controller!.value = 1;
    } else {
      controller!.springTo(
        1,
        buildSpring(response: Motion.panelResponse),
        speed: -share,
      );
    }
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => SheetPull(
    sheet: this,
    child: _PanelFrame(
      panel: _panel,
      shown: animation,
      child: (settings as PanelPage).child,
    ),
  );
}

// the dim, and the panel under the clock's line
class _PanelFrame extends StatelessWidget {
  const _PanelFrame({
    required this.panel,
    required this.shown,
    required this.child,
  });

  final Key panel;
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
                  key: panel,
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
