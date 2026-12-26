import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'edge_stretch.dart';
import 'pulled_sheet.dart';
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
///
/// With physics that let a list pass its ends, the wheel also stretches it
/// past them and eases it back ([EdgeStretch]).
class SmoothScrollController extends ScrollController {
  SmoothScrollController();

  /// The sheet the list is in, which its drags move once it is at its top.
  PulledSheet? sheet;

  /// How much of the view's top the page lies over. What the keyboard moves
  /// to is brought out from under it.
  ValueListenable<double> coveredTop = const AlwaysStoppedAnimation(0);

  /// Give this to a [Listener]'s `onPointerSignal` around the list: the list
  /// itself ignores a wheel push at an end it rests on, so the end is told
  /// here. A list inside another takes the push first.
  void onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || !hasClients) return;
    final position = this.position;
    final delta = event.scrollDelta.dy;
    if (position is _GlidingPosition && position.restsAgainst(delta)) {
      GestureBinding.instance.pointerSignalResolver.register(
        event,
        (_) => position.pushAtEnd(delta),
      );
    }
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
    coveredTop: () => coveredTop.value,
    sheet: () => sheet,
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
    required this.coveredTop,
    required this.sheet,
  });

  final double Function() coveredTop;
  final PulledSheet? Function() sheet;

  // a list with nothing to scroll still moves its sheet
  @override
  void applyNewDimensions() {
    super.applyNewDimensions();
    if (sheet() != null) context.setCanDrag(true);
  }

  // one finger does both: up, the sheet first and then the list; down, the
  // list to its top and then the sheet
  @override
  void applyUserOffset(double delta) {
    final sheet = this.sheet();
    if (sheet == null) return super.applyUserOffset(delta);
    if (delta > 0) {
      final own = sheet.isPulled
          ? 0.0
          : math.min(delta, math.max(0.0, pixels - minScrollExtent));
      if (own > 0) super.applyUserOffset(own);
      if (own < delta) sheet.pull(delta - own);
      return;
    }
    final rest = sheet.isPulled ? sheet.pull(delta) : delta;
    if (rest < 0 && maxScrollExtent > minScrollExtent) {
      super.applyUserOffset(rest);
    }
  }

  // the sheet takes all of the finger's speed when it was the one moved
  @override
  void goBallistic(double velocity) {
    final sheet = this.sheet();
    if (sheet == null || !sheet.isPulled || activity is! DragScrollActivity) {
      return super.goBallistic(velocity);
    }
    super.goBallistic(0);
    sheet.letGo(-velocity);
  }

  // the list counts a row under the page's top as in view, so the arrows
  // would walk up out of sight
  @override
  Future<void> ensureVisible(
    RenderObject object, {
    double alignment = 0,
    Duration duration = Duration.zero,
    Curve curve = Curves.ease,
    ScrollPositionAlignmentPolicy alignmentPolicy =
        ScrollPositionAlignmentPolicy.explicit,
    RenderObject? targetRenderObject,
  }) async {
    await super.ensureVisible(
      object,
      alignment: alignment,
      duration: duration,
      curve: curve,
      alignmentPolicy: alignmentPolicy,
      targetRenderObject: targetRenderObject,
    );
    final covered = coveredTop();
    if (covered == 0 ||
        alignmentPolicy == ScrollPositionAlignmentPolicy.explicit ||
        !object.attached) {
      return;
    }
    final atTop = RenderAbstractViewport.of(object)
        .getOffsetToReveal(object, 0, axis: axis)
        .offset;
    final target = math.max(minScrollExtent, atTop - covered);
    if (target < pixels) jumpTo(target);
  }

  // the physics let the list pass its ends: they ask nothing back for a
  // place far past the start
  bool get bounces =>
      physics.applyBoundaryConditions(
        this,
        minScrollExtent - viewportDimension - 1,
      ) ==
      0;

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
    // past an end, the list hands a push outward to the bounce: a glide from
    // there would aim back inside and pull against the push
    if (_pushesOut(delta)) return _pushStretch(delta);
    // a push back in leaves the stretch where it is and glides from there
    _stopStretch();
    // the glide rests on a whole device pixel, so glows, masks and the pinned
    // bar's edge are drawn the same way at every stop
    _ratio =
        MediaQuery.maybeDevicePixelRatioOf(context.notificationContext!) ?? 1;
    final curve = _curve;
    final from = _gliding && curve != null ? curve.target : pixels;
    // a bouncing glide may aim one notch past an end: where it crosses, its
    // speed carries on into the bounce
    final reach = bounces ? delta.abs() : 0.0;
    final target = _snap(from + delta)
        .clamp(minScrollExtent - reach, maxScrollExtent + reach);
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
  double _framesSince(Duration elapsed, Duration last) {
    final rate = View.maybeOf(context.notificationContext!)
        ?.display
        .refreshRate;
    final frame = 1 / (rate != null && rate > 0 ? rate : 60);
    if (elapsed <= Duration.zero) return 0;
    final since = (elapsed - last).inMicroseconds / 1e6;
    return math.max(1, (since / frame).round()) * frame;
  }

  void _tick(Duration elapsed) {
    final curve = _curve;
    if (curve == null) return _finish();
    _now += _framesSince(elapsed, _lastFrame);
    _lastFrame = elapsed;
    if (bounces) {
      // where a glide aimed past an end crosses it, the stretch takes over at
      // the glide's speed
      final place = curve.valueAt(_now);
      final speed = curve.velocityAt(_now);
      final past = speed < 0
          ? minScrollExtent - place
          : place - maxScrollExtent;
      final aimedPast = speed < 0
          ? curve.target < minScrollExtent
          : curve.target > maxScrollExtent;
      if (past > 0 && aimedPast && _now < curve.end) {
        _stop();
        setPixels(_snap(place));
        return _startStretch(
          speed.sign,
          (edge) => edge.throwOut(0, speed, past),
        );
      }
    } else {
      // the list got shorter or longer under the glide: land inside it
      final inside = curve.target.clamp(minScrollExtent, maxScrollExtent);
      if (inside != curve.target) curve.retarget(_now, inside);
    }
    if (_now >= curve.end) {
      setPixels(curve.target);
      return _finish();
    }
    // rounded inside the ends: an end off a whole device pixel rounds past
    // itself, which read as running into the wall and stopped every glide
    // away from it on its first frame, leaving the page stuck there. A
    // bouncing list coming back from past an end glides in from there
    final place = _snap(curve.valueAt(_now));
    final overscroll = setPixels(
      bounces ? place : place.clamp(minScrollExtent, maxScrollExtent),
    );
    if (overscroll != 0) _finish();
  }

  /// Whether a wheel push of [delta] runs into an end the list rests on,
  /// which the list itself ignores. Past the end, the list takes the push
  /// itself ([pointerScroll]).
  bool restsAgainst(double delta) {
    final still = MediaQuery.maybeDisableAnimationsOf(
      context.notificationContext!,
    );
    if ((still ?? false) || !_pushesOut(delta)) return false;
    return delta < 0 ? pixels == minScrollExtent : pixels == maxScrollExtent;
  }

  /// A wheel push at an end the list rests on.
  void pushAtEnd(double delta) {
    if (restsAgainst(delta)) _pushStretch(delta);
  }

  bool _pushesOut(double delta) =>
      bounces &&
      !_gliding &&
      maxScrollExtent > minScrollExtent &&
      (delta < 0 ? pixels <= minScrollExtent : pixels >= maxScrollExtent);

  // the stretch past an end, and which end: -1 the start, 1 the end
  EdgeStretch? _edge;
  double _side = 0;
  Ticker? _edgeTicker;
  double _edgeNow = 0;
  Duration _edgeLastFrame = Duration.zero;

  bool get _stretching => _edgeTicker?.isActive ?? false;

  void _pushStretch(double delta) {
    final edge = _edge;
    if (_stretching && edge != null && delta.sign == _side) {
      updateUserScrollDirection(
        delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
      );
      return edge.push(_edgeNow, delta.abs());
    }
    _startStretch(delta.sign, (edge) => edge.push(0, delta.abs()));
  }

  void _startStretch(double side, void Function(EdgeStretch edge) begin) {
    _ratio =
        MediaQuery.maybeDevicePixelRatioOf(context.notificationContext!) ?? 1;
    _stopStretch();
    final edge = EdgeStretch(extent: viewportDimension);
    _edge = edge;
    _side = side;
    _edgeNow = 0;
    _edgeLastFrame = Duration.zero;
    begin(edge);
    updateUserScrollDirection(
      side > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
    beginActivity(
      _GlideActivity(this, () => _side * (_edge?.velocityAt(_edgeNow) ?? 0)),
    );
    (_edgeTicker ??= context.vsync.createTicker(_stretchTick)).start();
  }

  void _stretchTick(Duration elapsed) {
    final edge = _edge;
    if (edge == null) return _stopStretch();
    _edgeNow += _framesSince(elapsed, _edgeLastFrame);
    _edgeLastFrame = elapsed;
    edge.settle(_edgeNow);
    final end = _side < 0 ? minScrollExtent : maxScrollExtent;
    if (edge.isDoneAt(_edgeNow)) {
      setPixels(end);
      _stopStretch();
      return goIdle();
    }
    setPixels(end + _side * _snap(edge.valueAt(_edgeNow)));
  }

  void _stopStretch() {
    _edgeTicker?.stop();
    _edge = null;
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
    // a drag, a jump or an animation takes over from the glide or stretch
    if (newActivity is! _GlideActivity) {
      if (_gliding) _stop();
      if (_stretching) _stopStretch();
    }
    super.beginActivity(newActivity);
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _edgeTicker?.dispose();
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
  const SmoothScroll({
    super.key,
    required this.builder,
    this.restart,
    this.coveredTop = const AlwaysStoppedAnimation(0),
  });

  final Widget Function(BuildContext context, ScrollController controller)
  builder;
  final Object? restart;

  /// See [SmoothScrollController.coveredTop].
  final ValueListenable<double> coveredTop;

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
  Widget build(BuildContext context) {
    _controller
      ..coveredTop = widget.coveredTop
      ..sheet = SheetPull.maybeOf(context);
    return widget.builder(context, _controller);
  }
}
