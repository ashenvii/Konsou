import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../components/countdown.dart';
import '../../design/timings.dart';
import '../../design/tokens.dart';
import 'nekomimi_acts.dart';
import 'nekomimi_player.dart';
import 'nekomimi_puppet.dart';
import 'nekomimi_set.dart';

/// The page or panel the Nekomimi plays on. He does something when it opens
/// and now and then after that; left alone for a while he plays one long
/// scene, which puts out everything but the key until it is over. While [away] is on, the
/// browser is open over it: he holds still, and spins once when it ends.
class NekomimiStage extends ConsumerStatefulWidget {
  const NekomimiStage({super.key, required this.child, this.away = false});

  final Widget child;
  final bool away;

  @override
  ConsumerState<NekomimiStage> createState() => _NekomimiStageState();
}

class _NekomimiStageState extends ConsumerState<NekomimiStage>
    with SingleTickerProviderStateMixin {
  late final NekomimiLuck _luck = ref.read(nekomimiLuckProvider);
  final _clock = StageClock();
  late final StagePlayer _player;
  late final _set = NekomimiSet(
    clock: _clock,
    player: _player,
    place: () => _placed = _measure(),
  );
  late final _acts = NekomimiActs(_set, _luck.random);
  late final _alone = Countdown(onDone: _leftAlone);
  late final AppLifecycleListener _life;

  final _light = ValueNotifier(1.0);
  late final _leaves = Animation<double>.fromValueListenable(_light);
  // nothing of the page can be seen, so nothing on it needs to move
  final _dark = ValueNotifier(false);

  // the key he hangs on, once it is there
  BuildContext? _key;

  // whether he has been let go, and by what he is held still
  bool _playing = false;
  bool _opened = false;
  bool _wasAway = false;
  bool? _calm;

  // the page is on screen, and the app is the one in front
  bool _shown = true;
  bool _visible = true;
  bool _front = true;
  bool _reader = false;

  bool _acting = false;
  // where the act that plays found things, if it asked
  StagePlace? _placed;

  bool _inScene = false;
  bool _sceneDue = false;
  bool _sceneDone = false;

  int _pokes = 0;
  StageCue? _lookBack;

  @override
  void initState() {
    super.initState();
    _player = StagePlayer(this, _clock);
    _clock.addListener(_showLight);
    _life = AppLifecycleListener(onStateChange: _setLife);
    if (WidgetsBinding.instance.lifecycleState case final state?) {
      _readLife(state);
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    HardwareKeyboard.instance.addHandler(_keyPressed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final calm = MediaQuery.disableAnimationsOf(context);
    // he comes up from under the key's edge as the page opens
    if (_calm == null && !calm) {
      _set.cat
        ..rise.set(const [1])
        ..pawsShown.set(const [0]);
    }
    _calm = calm;
    _reader = MediaQuery.accessibleNavigationOf(context);
    _shown = TickerMode.valuesOf(context).enabled;
    // asked for so a new window size is heard here
    MediaQuery.sizeOf(context);
    _followSoon();
  }

  @override
  void didUpdateWidget(NekomimiStage old) {
    super.didUpdateWidget(old);
    if (old.away != widget.away) _followSoon();
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    HardwareKeyboard.instance.removeHandler(_keyPressed);
    _life.dispose();
    _alone.dispose();
    _player.dispose();
    _set.dispose();
    _light.dispose();
    _dark.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _addKey(BuildContext key) {
    _key = key;
    _followSoon();
  }

  void _dropKey(BuildContext key) {
    if (_key != key) return;
    _key = null;
    _followSoon();
  }

  // the page has to be laid out before anything on it can be measured
  void _followSoon() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _follow());

  void _follow() {
    if (!mounted) return;
    _player.held = !_shown || !_visible;
    final play = !_calm! && !widget.away && _key != null;
    if (play != _playing) {
      _playing = play;
      if (play) {
        _player.play(_begin());
      } else if (_opened) {
        _alone.cancel();
        _player.play(_hold());
      }
    } else if (_moved) {
      _player.play(_idle(clear: true));
    }
    if (widget.away) _wasAway = true;
    _waitAlone();
  }

  // the minute alone counts only while somebody could be looking
  void _waitAlone() {
    if (!_playing || _reader) _sceneDue = false;
    if (!_playing || _sceneDue || _sceneDone || _reader) {
      return _alone.cancel();
    }
    if (!_shown || !_front) return _alone.pause();
    _alone.left > Duration.zero ? _alone.resume() : _startAlone();
  }

  void _startAlone() => _alone.start(Timings.nekomimiAlone);

  void _leftAlone() {
    // the act he is in ends first
    if (_acting) {
      _sceneDue = true;
    } else {
      _player.play(_playScene());
    }
  }

  void _setLife(AppLifecycleState state) {
    _readLife(state);
    _player.held = !_shown || !_visible;
    if (_front) {
      // whoever comes back to the window is there
      _sceneDue = false;
      _player.skipPark();
    }
    _waitAlone();
  }

  void _readLife(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    _visible = _front || state == AppLifecycleState.inactive;
  }

  Iterable<Beat> _begin() {
    final first = !_opened;
    _opened = true;
    final back = _wasAway;
    _wasAway = false;
    if (first) return _open();
    return back ? _play(NekomimiAct.spin) : _idle(clear: true);
  }

  Iterable<Beat> _hold() sync* {
    _clear();
    _set.cat.eyes(NekomimiFace.happy);
  }

  Iterable<Beat> _open() sync* {
    final cat = _set.cat;
    yield const Beat(1600);
    cat.rise.to(const [0]);
    yield const Beat(150);
    cat.pawsShown.to(const [1]);
    yield const Beat(1250);
    cat.eyes(NekomimiFace.open);
    yield const Beat(700);
    yield* _acts.blink();
    yield const Beat(1500);
    yield* _acts.blink();
    yield const Beat(900);
    yield* _play(_luck.opening.draw(not: _luck.last));
  }

  Iterable<Beat> _play(NekomimiAct act) sync* {
    _clear();
    yield* _perform(act);
    yield* _idle();
  }

  Iterable<Beat> _perform(NekomimiAct act) sync* {
    _acting = true;
    _luck.last = act;
    _placed = null;
    _player.dropCue(_lookBack);
    _set.cat.rest();
    yield* _acts.play(act);
    _acting = false;
    _inScene = false;
    _set.cat.rest();
  }

  Iterable<Beat> _playScene() sync* {
    yield* _scene();
    yield* _idle();
  }

  Iterable<Beat> _scene() sync* {
    _sceneDue = false;
    // the key has to be all there, since it is all that stays
    final place = _measure();
    final needed = place.key.expandToInclude(place.cat);
    if (!(Offset.zero & place.size).inflate(1).containsRect(needed)) {
      _startAlone();
      return;
    }
    _clear();
    _inScene = true;
    _sceneDone = true;
    _alone.cancel();
    yield* _perform(_luck.long.draw());
    // nobody touches a page that stays dark
    yield const Beat(_darkAfter);
    _set.restoreLight();
  }

  static const _darkAfter = 700.0;

  Iterable<Beat> _idle({bool clear = false}) sync* {
    if (clear) _clear();
    for (var i = 1; ; i++) {
      // nothing new behind another window
      if (!_front) yield Beat.park;
      if (_sceneDue) yield* _scene();
      yield Beat(2200 + _luck.random.nextDouble() * 1800);
      yield* _acts.blink();
      if (i % 3 == 0) {
        yield* _perform(_luck.between.draw(not: _luck.last));
      }
    }
  }

  void _clear() {
    _acting = false;
    _inScene = false;
    _placed = null;
    _set.clear();
  }

  void _poke() {
    if (!_playing) return;
    _player.play(
      _play(++_pokes % 3 == 0 ? NekomimiAct.spin : NekomimiAct.poke),
    );
  }

  // not while he is still under the key's edge
  bool _isOnHead(Offset at) {
    if (!_playing || _set.cat.rise.value.single > 0.5) return false;
    final StagePlace(:key, :catWidth) = _measure();
    return _getHeadRoom(
      _set,
      key.width,
      catWidth,
    ).shift(key.topLeft).contains(at);
  }

  void _pointer(PointerEvent event) {
    switch (event) {
      case PointerDownEvent() ||
          PointerSignalEvent() ||
          PointerPanZoomStartEvent():
        _here(sure: true);
      case PointerHoverEvent() || PointerMoveEvent():
        if (event.delta == Offset.zero) return;
        _here(sure: false);
        if (event.kind == PointerDeviceKind.mouse) _watch(event.position);
      default:
        break;
    }
  }

  bool _keyPressed(KeyEvent event) {
    if (event is! KeyUpEvent) _here(sure: true);
    return false;
  }

  // somebody is there. A pointer that only moves does not cut a scene
  void _here({required bool sure}) {
    if (!_playing || !_shown) return;
    _sceneDue = false;
    if (!_sceneDone && !_reader) {
      _startAlone();
      if (!_front) _alone.pause();
    }
    if (!_set.dimmed && !_inScene) return;
    if (sure) {
      _player.play(_play(NekomimiAct.look));
    } else if (!_inScene) {
      _player.change(_set.restoreLight);
    }
  }

  // his eyes follow the mouse while he does nothing else
  void _watch(Offset pointer) {
    final cat = _set.cat;
    if (!_playing || !_shown || _acting) return;
    if (cat.face case NekomimiFace.happy || NekomimiFace.shut) return;
    final head = _measure().cat;
    final at = (context.findRenderObject()! as RenderBox).globalToLocal(
      pointer,
    );
    final way = at - Offset(head.center.dx, head.top + head.height * 0.4);
    final far = way.distance;
    if (far == 0) return;
    final look = way / far * (far / _watchFar).clamp(0, 1);
    _player.change(() {
      cat.look(look.dx, look.dy);
      _player.dropCue(_lookBack);
      _lookBack = _player.cue(_watchFor, () => cat.look(0, 0));
    });
  }

  static const _watchFar = 160.0;
  static const _watchFor = 1600.0;

  StagePlace _measure() {
    final stage = context.findRenderObject()! as RenderBox;
    final key = _key!.findRenderObject()! as RenderBox;
    return StagePlace(
      size: stage.size,
      key: MatrixUtils.transformRect(
        key.getTransformTo(stage),
        Offset.zero & key.size,
      ),
      catWidth: _getCatWidth(context),
    );
  }

  // the page was laid out anew under an act that goes by its places
  bool get _moved => switch (_placed) {
    final placed? when _acting => !placed.isNear(_measure()),
    _ => false,
  };

  void _showLight() {
    _light.value = _set.light.value.single.clamp(0, 1);
    _dark.value = _light.value == 0;
    if (_playing && _moved) _followSoon();
  }

  @override
  Widget build(BuildContext context) => _StageScope(
    stage: this,
    child: Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        Positioned.fill(
          child: _HeadTap(
            stage: this,
            child: RepaintBoundary(
              child: CustomPaint(painter: _PropsPainter(_set)),
            ),
          ),
        ),
      ],
    ),
  );
}

extension on Rect {
  bool containsRect(Rect other) =>
      left <= other.left &&
      top <= other.top &&
      right >= other.right &&
      bottom >= other.bottom;
}

class _StageScope extends InheritedWidget {
  const _StageScope({required this.stage, required super.child});

  final _NekomimiStageState stage;

  static _NekomimiStageState? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StageScope>()?.stage;

  @override
  bool updateShouldNotify(_StageScope old) => stage != old.stage;
}

class _PropsPainter extends CustomPainter {
  _PropsPainter(this.set) : super(repaint: set.clock);

  final NekomimiSet set;

  static final _layer = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final leaving = set.leavingShown.value.single;
    if (set.props.isEmpty && leaving <= 0) return;
    canvas.clipRect(Offset.zero & size);
    if (leaving > 0) {
      canvas.saveLayer(
        Offset.zero & size,
        _layer..color = Tokens.nekomimiLine.withValues(alpha: leaving),
      );
      for (final prop in set.leaving) {
        prop.paint(canvas);
      }
      canvas.restore();
    }
    for (final prop in set.props) {
      prop.paint(canvas);
    }
  }

  @override
  bool shouldRepaint(_PropsPainter old) => old.set != set;
}

/// A part of the page that goes out when only the Donate key and its address
/// stay. While it is out it takes no taps.
class StageLeaves extends StatelessWidget {
  const StageLeaves({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final stage = _StageScope.of(context);
    if (stage == null) return child;
    return ValueListenableBuilder(
      valueListenable: stage._set.gone,
      builder: (context, gone, child) =>
          IgnorePointer(ignoring: gone, child: child),
      child: FadeTransition(
        opacity: stage._leaves,
        // a screen reader goes on reading it
        alwaysIncludeSemantics: true,
        child: ValueListenableBuilder(
          valueListenable: stage._dark,
          builder: (context, dark, child) =>
              TickerMode(enabled: !dark, child: child!),
          child: child,
        ),
      ),
    );
  }
}

double _getCatWidth(BuildContext context) {
  final height = MediaQuery.sizeOf(context).height;
  const low = 360.0;
  const full = 480.0;
  final share = ((height - low) / (full - low)).clamp(0.0, 1.0);
  return Tokens.nekomimiWidthLow +
      (Tokens.nekomimiWidth - Tokens.nekomimiWidthLow) * share;
}

/// The Nekomimi who hangs on the Donate key: behind its top edge, his paws
/// over it. [builder] draws the key, told when he taps it. It takes the key's
/// own room and no more; [getRoom] is what to keep free above it.
class NekomimiOnKey extends StatefulWidget {
  const NekomimiOnKey({super.key, required this.builder});

  final Widget Function(BuildContext context, bool tapped) builder;

  /// How far he stands over the key, or nothing without a [NekomimiStage].
  static double getRoom(BuildContext context) => _StageScope.of(context) == null
      ? 0
      : _getCatWidth(context) * StagePlace.catShare;

  @override
  State<NekomimiOnKey> createState() => _NekomimiOnKeyState();
}

class _NekomimiOnKeyState extends State<NekomimiOnKey> {
  _NekomimiStageState? _stage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final stage = _StageScope.of(context);
    if (stage == _stage) return;
    _stage?._dropKey(context);
    _stage = stage?.._addKey(context);
  }

  @override
  void dispose() {
    _stage?._dropKey(context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    if (stage == null) return widget.builder(context, false);
    final set = stage._set;
    final width = _getCatWidth(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _HeadPainter(set, width),
        foregroundPainter: _PawsPainter(set, width),
        child: RepaintBoundary(
          child: ValueListenableBuilder(
            valueListenable: set.tapped,
            builder: (context, tapped, _) => widget.builder(context, tapped),
          ),
        ),
      ),
    );
  }
}

/// The room he hangs in over a key [keyWidth] wide, from the key's corner.
Rect _getHeadRoom(NekomimiSet set, double keyWidth, double catWidth) {
  final [x, y] = set.cat.hop.value;
  final high = catWidth * StagePlace.catShare;
  return Rect.fromLTWH(
    keyWidth - StagePlace.getInset(catWidth) - catWidth + x,
    y - high,
    catWidth,
    high,
  );
}

class _HeadPainter extends CustomPainter {
  _HeadPainter(this.set, this.catWidth) : super(repaint: set.clock);

  final NekomimiSet set;
  final double catWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final room = _getHeadRoom(set, size.width, catWidth);
    canvas.save();
    canvas.clipRect(room);
    canvas.translate(
      room.left,
      room.top + room.height * 1.1 * set.cat.rise.value.single,
    );
    canvas.scale(catWidth / StagePlace.catGrid);
    canvas.translate(6, 6);
    set.cat.draw(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_HeadPainter old) =>
      old.set != set || old.catWidth != catWidth;
}

class _PawsPainter extends CustomPainter {
  _PawsPainter(this.set, this.catWidth) : super(repaint: set.clock);

  final NekomimiSet set;
  final double catWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = set.cat.pawsShown.value.single.clamp(0.0, 1.0);
    if (alpha <= 0) return;
    final room = _getHeadRoom(set, size.width, catWidth);
    final unit = catWidth / Tokens.nekomimiWidth;
    final half = NekomimiPuppet.pawGrid.center;
    for (final (i, left) in const [12, 54].indexed) {
      final [down, turn] = set.cat.paws[i].value;
      canvas.save();
      canvas.translate(
        room.left + (left + 9) * unit,
        room.bottom + unit + down,
      );
      canvas.rotate(turn * math.pi / 180);
      canvas.scale(18 * unit / NekomimiPuppet.pawGrid.width);
      canvas.translate(-half.dx, -half.dy);
      NekomimiPuppet.drawPaw(canvas, alpha: alpha);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PawsPainter old) =>
      old.set != set || old.catWidth != catWidth;
}

/// Feels a press on his head from over the whole page: the head is outside of
/// the key's box, and of whatever the page wraps the key in. A drag or a wheel
/// there still reaches the page under it.
class _HeadTap extends SingleChildRenderObjectWidget {
  const _HeadTap({required this.stage, required super.child});

  final _NekomimiStageState stage;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeadTap(stage);
}

class _RenderHeadTap extends RenderProxyBox implements MouseTrackerAnnotation {
  _RenderHeadTap(this.stage);

  final _NekomimiStageState stage;

  late final _tap = TapGestureRecognizer(debugOwner: this)
    ..onTap = () => stage._poke();

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (stage._isOnHead(position)) {
      result.add(BoxHitTestEntry(this, position));
    }
    return false;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent) _tap.addPointer(event);
  }

  @override
  MouseCursor get cursor => SystemMouseCursors.click;

  @override
  PointerEnterEventListener? get onEnter => null;

  @override
  PointerExitEventListener? get onExit => null;

  @override
  bool get validForMouseTracker => attached;

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }
}
