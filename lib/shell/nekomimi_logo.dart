import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../components/hover_tip.dart';
import '../components/nekomimi_acts.dart';
import '../components/nekomimi_player.dart';
import '../components/nekomimi_puppet.dart';
import '../components/nekomimi_set.dart';
import '../components/popover_placement.dart';
import '../components/shuffle_bag.dart';
import '../design/timings.dart';

/// The Nekomimi of the logo, all of his head at the middle of its box's height
/// with his paws in front of him. He opens his eyes for a mouse that comes near and follows it, a press
/// gets an act and says his name, and now and then he does something small on
/// his own. With reduced motion he only says his name. All of the box takes
/// the press.
class NekomimiLogo extends StatefulWidget {
  const NekomimiLogo({
    super.key,
    required this.size,
    this.left = 0,
    this.onLedge = false,
    this.random,
  });

  /// How wide his head is, and how far it is from the box's left side.
  final double size;
  final double left;

  /// Whether something stands under him that he can duck behind.
  final bool onLedge;

  /// Picks his acts; a new one when null.
  final math.Random? random;

  @override
  State<NekomimiLogo> createState() => _NekomimiLogoState();
}

class _NekomimiLogoState extends State<NekomimiLogo>
    with SingleTickerProviderStateMixin {
  late final _random = widget.random ?? math.Random();
  final _clock = StageClock();
  late final _player = StagePlayer(this, _clock);
  late final _set = NekomimiSet(
    clock: _clock,
    player: _player,
    place: () => throw StateError('only an act across a page asks for one'),
  );
  late final _acts = NekomimiActs(_set, _random);
  late final AppLifecycleListener _life;

  late final _pressed = ShuffleBag([
    NekomimiAct.poke,
    NekomimiAct.wink,
    NekomimiAct.spin,
    widget.onLedge ? NekomimiAct.hide : NekomimiAct.tilt,
    NekomimiAct.pat,
    NekomimiAct.stare,
  ], random: _random);
  late final _between = ShuffleBag(const [
    NekomimiAct.look,
    NekomimiAct.wink,
    NekomimiAct.tilt,
    NekomimiAct.doze,
  ], random: _random);

  bool? _calm;
  bool _shown = true;
  bool _front = true;
  bool _visible = true;

  bool _acting = false;
  bool _awake = false;
  StageCue? _backToRest;

  Offset? _down;
  final _presses = ValueNotifier(0);
  bool _named = true;
  Timer? _unname;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onStateChange: _setLife);
    if (WidgetsBinding.instance.lifecycleState case final state?) {
      _readLife(state);
    }
    GestureBinding.instance.pointerRouter.addGlobalRoute(_pointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _shown = TickerMode.valuesOf(context).enabled;
    _hold();
    final calm = MediaQuery.disableAnimationsOf(context);
    if (calm == _calm) return;
    // he starts at rest, so there is nothing to put right the first time
    if (!calm) {
      _player.play(_wait());
    } else if (_calm != null) {
      _player.play(_stop());
    }
    _calm = calm;
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    _life.dispose();
    _unname?.cancel();
    _presses.dispose();
    _player.dispose();
    _set.dispose();
    _clock.dispose();
    super.dispose();
  }

  void _setLife(AppLifecycleState state) {
    _readLife(state);
    _hold();
    if (_front) _player.skipPark();
  }

  void _readLife(AppLifecycleState state) {
    _front = state == AppLifecycleState.resumed;
    _visible = _front || state == AppLifecycleState.inactive;
  }

  void _hold() => _player.held = !_shown || !_visible;

  Iterable<Beat> _wait() sync* {
    for (;;) {
      yield Beat(
        (Timings.nekomimiStill + Timings.nekomimiStill * _random.nextDouble())
            .inMilliseconds
            .toDouble(),
      );
      // nothing new behind another window
      if (!_front) yield Beat.park;
      yield* _perform(_between.draw());
    }
  }

  Iterable<Beat> _perform(NekomimiAct act) sync* {
    _player.dropCue(_backToRest);
    _acting = true;
    _set.cat.rest();
    yield* _acts.play(act);
    _acting = false;
    _rest();
  }

  Iterable<Beat> _answer() sync* {
    _set.clear();
    final act = _pressed.draw();
    if (act != NekomimiAct.poke) {
      // the press is felt at once, whatever comes after
      _set.cat.pose(y: 4, wide: 1.07, tall: 0.88);
      yield const Beat(110);
    }
    yield* _perform(act);
    yield* _wait();
  }

  Iterable<Beat> _stop() sync* {
    _acting = false;
    _set.clear();
    _rest();
  }

  // the logo as it always was, with the closed smile
  void _rest() {
    _awake = false;
    _set.cat
      ..rest()
      ..eyes(NekomimiFace.happy);
  }

  void _pointer(PointerEvent event) {
    if (event is! PointerHoverEvent && event is! PointerMoveEvent) return;
    if (event.kind != PointerDeviceKind.mouse || event.delta == Offset.zero) {
      return;
    }
    if (_calm! || _acting || !_shown || !_front) return;
    _watch(event.position);
  }

  void _watch(Offset pointer) {
    final box = context.findRenderObject()! as RenderBox;
    final way =
        box.globalToLocal(pointer) -
        Offset(widget.left + widget.size / 2, box.size.height / 2);
    final far = way.distance;
    if (far > _near) {
      if (_awake) _player.change(_rest);
      return;
    }
    // straight ahead while the mouse is on him
    final look = far == 0
        ? Offset.zero
        : way / far * math.min(1, far / widget.size);
    _player.change(() {
      _awake = true;
      _player.dropCue(_backToRest);
      _set.cat
        ..eyes(NekomimiFace.open)
        ..look(look.dx, look.dy);
      _backToRest = _player.cue(_watchFor, _rest);
    });
  }

  static const _near = 160.0;
  static const _watchFor = 1600.0;

  // a raw press: the title bar around it waits for a second click before a
  // tap is one, and he would answer late
  void _pressDown(PointerDownEvent event) =>
      _down = event.buttons == kPrimaryButton ? event.position : null;

  void _pressMove(PointerMoveEvent event) {
    if (_down case final down?
        when (event.position - down).distance > kTouchSlop) {
      _down = null;
    }
  }

  void _pressUp(PointerUpEvent event) {
    if (_down == null) return;
    _down = null;
    _sayName(event.kind);
    if (!_calm!) _player.play(_answer());
  }

  // under a mouse the name stays until it leaves, as every tip does
  void _sayName(PointerDeviceKind kind) {
    _unname?.cancel();
    if (!_named) setState(() => _named = true);
    _presses.value++;
    if (kind == PointerDeviceKind.mouse) return;
    _unname = Timer(Timings.nekomimiName, () => setState(() => _named = false));
  }

  @override
  Widget build(BuildContext context) => HoverTip(
    label: 'Nekomimi',
    place: placePopover,
    reveal: _presses,
    enabled: _named,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _pressDown,
      onPointerMove: _pressMove,
      onPointerUp: _pressUp,
      onPointerCancel: (_) => _down = null,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _LogoPainter(_set, widget.size, widget.left),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.set, this.head, this.left) : super(repaint: set.clock);

  final NekomimiSet set;
  final double head;
  final double left;

  @override
  void paint(Canvas canvas, Size size) {
    set.cat.drawSeated(
      canvas,
      NekomimiPuppet.getSeat(head, Offset(left, size.height / 2)),
    );
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.set != set || old.head != head || old.left != left;
}
