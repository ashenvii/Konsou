import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';
import 'spring_to.dart';

/// Fades its child in when [visible] turns true and out when it turns false.
/// The child stays built, and takes no pointer, while it leaves. A null
/// [child] while leaving keeps the last one shown until it is gone. Something
/// inside that moves as it arrives reads the fade from [shownOf].
///
/// With [spring] it does not fade: [shownOf] is a spring from 0 to 1 and back
/// that takes over from where it is, and what is inside draws the arrival
/// itself, as a popover grows out of its anchor ([AnchoredGrow]).
class Presence extends StatefulWidget {
  const Presence({
    super.key,
    required this.visible,
    required this.child,
    this.openTime = Tokens.motionOpen,
    this.onGone,
    this.startShown = false,
    this.spring = false,
  });

  /// Arrives and leaves on a spring instead of a fade.
  final bool spring;

  final bool visible;
  final Widget? child;
  final Duration openTime;

  /// Called once the fade out has finished.
  final VoidCallback? onGone;

  /// Shown from its first frame with no fade in, when [visible] at the start.
  /// Later changes fade as usual.
  final bool startShown;

  /// The nearest Presence's fade, 0 gone and 1 shown, eased; with [spring],
  /// the spring's value, which can run a little past either end.
  static Animation<double>? shownOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Shown>()?.animation;

  /// [shownOf] held between 0 and 1, for an opacity.
  static Animation<double>? heldOf(BuildContext context) =>
      switch (shownOf(context)) {
        final shown? => _Held(shown),
        null => null,
      };

  @override
  State<Presence> createState() => _PresenceState();
}

// Windows' own easing: decelerate in, accelerate out
const _easeOut = Cubic(0, 0, 0.2, 1);
const _easeIn = Cubic(0.4, 0, 1, 1);

class _PresenceState extends State<Presence>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      (widget.spring
            ? AnimationController.unbounded(vsync: this)
            : AnimationController(vsync: this))
        ..addStatusListener(_status);
  // keeps the way-in curve if it is closed halfway in, so nothing jumps
  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: _easeOut,
    reverseCurve: _easeIn,
  );
  Widget? _kept;

  @override
  void initState() {
    super.initState();
    _kept = widget.child;
    if (widget.visible && widget.startShown) _controller.value = 1;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller
      ..duration = chooseMotionDuration(context, widget.openTime)
      ..reverseDuration = chooseMotionDuration(context, Tokens.motionClose);
    if (widget.visible && _out) {
      _arrive();
    }
  }

  bool get _reduced => MediaQuery.disableAnimationsOf(context);

  void _arrive() {
    if (!widget.spring) {
      _controller.forward();
    } else if (_reduced) {
      _controller.value = 1;
    } else {
      _springTo(1, Tokens.popoverOpenResponse);
    }
  }

  void _leave() {
    if (!widget.spring) {
      _controller.reverse();
    } else if (_reduced || _controller.value <= _gone) {
      // nothing to see shrink: gone at once, as a fade from nothing is
      _controller.value = 0;
      _status(AnimationStatus.completed);
    } else {
      _springTo(0, Tokens.popoverCloseResponse);
    }
  }

  // from where it is and how fast it is going, so a close halfway in turns
  // straight back
  void _springTo(double target, double response) => _controller.springTo(
    target,
    buildSpring(response: response),
    tolerance: const Tolerance(distance: _gone, velocity: 0.05),
  );

  // how near 0 the spring counts as gone
  static const _gone = 0.005;

  bool get _out => widget.spring
      ? !_controller.isAnimating && _controller.value <= _gone
      : _controller.isDismissed;

  @override
  void didUpdateWidget(Presence old) {
    super.didUpdateWidget(old);
    if (widget.child != null) _kept = widget.child;
    if (widget.visible && !old.visible) _arrive();
    if (!widget.visible && old.visible) _leave();
  }

  void _status(AnimationStatus status) {
    if (status.isAnimating || widget.visible || !_out) return;
    widget.onGone?.call();
    if (!mounted) return;
    // gone: nothing is built, and the kept child was only for the fade
    setState(() {
      if (widget.child == null) _kept = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final child = _kept;
    if (child == null || (!widget.visible && _out)) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      ignoring: !widget.visible,
      child: widget.spring
          ? _Shown(animation: _controller, child: child)
          // the fade is the layer's alpha: no rebuild and no repaint per frame
          : FadeTransition(
              opacity: _shown,
              // a screen reader hears it at once, not after the fade
              alwaysIncludeSemantics: true,
              child: _Shown(animation: _shown, child: child),
            ),
    );
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }
}

class _Shown extends InheritedWidget {
  const _Shown({required this.animation, required super.child});

  final Animation<double> animation;

  @override
  bool updateShouldNotify(_Shown old) => old.animation != animation;
}

// a spring held between 0 and 1
class _Held extends Animation<double> with AnimationWithParentMixin<double> {
  _Held(this.parent);

  @override
  final Animation<double> parent;

  @override
  double get value => parent.value.clamp(0.0, 1.0);
}
