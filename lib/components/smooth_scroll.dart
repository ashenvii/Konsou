import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'wheel_curve.dart';

/// Whether a wheel glide is running anywhere. Hover holds still while it
/// does (owner, 2026-12-01): rows sliding under a still pointer do not light
/// one after another, and the one under it lights once the glide lands.
/// Clicks still land during a glide.
abstract final class WheelGlides {
  static final _active = ValueNotifier<bool>(false);
  static var _running = 0;

  static ValueListenable<bool> get active => _active;

  static void _begin() {
    _running++;
    _active.value = true;
  }

  static void _end() {
    _running--;
    if (_running <= 0) {
      _running = 0;
      _active.value = false;
    }
  }
}

/// A scroll controller whose wheel notches glide: each notch is the
/// platform's own step, eased in and out ([WheelCurve]), and a notch
/// mid-glide moves the target while keeping the speed.
class SmoothScrollController extends ScrollController {
  SmoothScrollController({this.edgeNudge = 0});

  /// How far a wheel push at an end moves the list past it before it settles
  /// back, so the end is felt as on a phone. Needs bouncing physics. None
  /// when zero.
  final double edgeNudge;

  /// Give this to a [Listener]'s `onPointerSignal` around the list: the list
  /// itself ignores a wheel push that has nowhere to go, so the end is told
  /// here.
  void onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !hasClients) return;
    final position = this.position;
    if (position is _GlidingPosition) position.nudgeAtEnd(event.scrollDelta.dy);
  }

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _GlidingPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
    edgeNudge: edgeNudge,
  );
}

class _GlidingPosition extends ScrollPositionWithSingleContext {
  _GlidingPosition({
    required super.physics,
    required super.context,
    super.initialPixels,
    super.keepScrollOffset,
    super.oldPosition,
    super.debugLabel,
    this.edgeNudge = 0,
  });

  final double edgeNudge;

  Ticker? _ticker;
  WheelCurve? _curve;
  // the glide's own clock, in seconds, as of the last frame drawn: a notch
  // between frames picks the curve up from what is on screen
  double _now = 0;
  Duration _lastFrame = Duration.zero;

  bool get _gliding => _ticker?.isActive ?? false;

  double _ratio = 1;

  // every frame of the glide is drawn on a whole device pixel, not only its
  // rest: a picture cached on its own layer is drawn on whole pixels while
  // the page around it is not, and at a fraction between them a seam shows.
  // Only the drawn place is rounded; the curve runs unrounded
  double _snap(double offset) => (offset * _ratio).roundToDouble() / _ratio;

  @override
  void pointerScroll(double delta) {
    final still = MediaQuery.maybeDisableAnimationsOf(
      context.notificationContext!,
    );
    if (delta == 0 || (still ?? false)) return super.pointerScroll(delta);
    // the glide rests on a whole device pixel, so glows, masks and the pinned
    // bar's edge are drawn the same way at every stop
    _ratio =
        MediaQuery.maybeDevicePixelRatioOf(context.notificationContext!) ?? 1;
    final curve = _curve;
    final from = _gliding && curve != null ? curve.target : pixels;
    final target = _snap(from + delta).clamp(minScrollExtent, maxScrollExtent);
    if (target == from) return;
    updateUserScrollDirection(
      delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
    if (_gliding && curve != null) {
      curve.retarget(_now, target);
      return;
    }
    _curve = WheelCurve(from: pixels, to: target);
    _now = 0;
    _lastFrame = Duration.zero;
    beginActivity(_GlideActivity(this, () => _curve?.velocityAt(_now) ?? 0));
    (_ticker ??= context.vsync.createTicker(_tick)).start();
  }

  // the glide's clock moves in whole frames of the display: at least one a
  // frame, more when frames were dropped. Measured on the owner's data, the
  // engine sometimes begins a frame 5 ms after the last instead of 16.7, and
  // a glide timed by the clock moved a quarter step on it, a visible stutter
  // amid even ones. Counted in frames, every shown frame moves alike
  void _tick(Duration elapsed) {
    final curve = _curve;
    if (curve == null) return _finish();
    final rate = View.maybeOf(context.notificationContext!)
        ?.display
        .refreshRate;
    final frame = 1 / (rate != null && rate > 0 ? rate : 60);
    final since = (elapsed - _lastFrame).inMicroseconds / 1e6;
    _lastFrame = elapsed;
    if (elapsed > Duration.zero) {
      _now += math.max(1, (since / frame).round()) * frame;
    }
    // the list got shorter or longer under the glide: land inside it
    final inside = curve.target.clamp(minScrollExtent, maxScrollExtent);
    if (inside != curve.target) curve.retarget(_now, inside);
    if (_now >= curve.end) {
      setPixels(curve.target);
      return _finish();
    }
    // rounded inside the ends: an end off a whole device pixel rounds past
    // itself, which read as running into the wall and stopped every glide
    // away from it on its first frame, leaving the page stuck there
    final overscroll = setPixels(
      _snap(curve.valueAt(_now)).clamp(minScrollExtent, maxScrollExtent),
    );
    if (overscroll != 0) _finish();
  }

  void nudgeAtEnd(double delta) {
    if (_pushesPastEnd(delta)) _nudge(delta);
  }

  bool _pushesPastEnd(double delta) =>
      edgeNudge > 0 &&
      !_gliding &&
      maxScrollExtent > minScrollExtent &&
      (delta < 0
          ? pixels <= minScrollExtent && pixels > minScrollExtent - edgeNudge
          : pixels >= maxScrollExtent && pixels < maxScrollExtent + edgeNudge);

  // past the end by a little, then the physics settles it back
  void _nudge(double delta) {
    updateUserScrollDirection(
      delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
    beginActivity(_GlideActivity(this, () => 0));
    setPixels(pixels + delta.sign * edgeNudge);
    goBallistic(0);
  }

  void _finish() {
    _stop();
    goBallistic(0);
  }

  void _stop() {
    _ticker?.stop();
    _curve = null;
    _now = 0;
  }

  @override
  void beginActivity(ScrollActivity? newActivity) {
    // a drag, a jump or an animation takes over from the glide
    if (_gliding && newActivity is! _GlideActivity) _stop();
    super.beginActivity(newActivity);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }
}

// counts as scrolling but still takes clicks, like flutter's own wheel scroll
// and like a browser: a click lands on whatever is under the pointer
class _GlideActivity extends ScrollActivity {
  _GlideActivity(super.delegate, this._speed) {
    WheelGlides._begin();
  }

  final double Function() _speed;

  @override
  bool get shouldIgnorePointer => false;

  @override
  bool get isScrolling => true;

  @override
  double get velocity => _speed();

  @override
  void dispose() {
    WheelGlides._end();
    super.dispose();
  }
}

/// Gives [builder] a [SmoothScrollController] and disposes of it. A new
/// [restart] sends the view back to the top without building a new one.
class SmoothScroll extends StatefulWidget {
  const SmoothScroll({super.key, required this.builder, this.restart});

  final Widget Function(BuildContext context, ScrollController controller)
  builder;
  final Object? restart;

  @override
  State<SmoothScroll> createState() => _SmoothScrollState();
}

class _SmoothScrollState extends State<SmoothScroll> {
  final _controller = SmoothScrollController();

  @override
  void didUpdateWidget(SmoothScroll old) {
    super.didUpdateWidget(old);
    // after this frame: a jump tells the page it scrolled, and the page may
    // be building
    if (old.restart != widget.restart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) _controller.jumpTo(0);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
