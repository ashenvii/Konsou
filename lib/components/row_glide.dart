import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../design/timings.dart';
import '../design/tokens.dart';
import 'hover_mark.dart';
import 'motion.dart';

/// One grey highlight for a list of rows, the same in every list (garnet only
/// means on): it glides from the row it was on to the
/// next, so moving the pointer or the keys down a list never shows a row go
/// dark and the next light up. Rows inside a scope mark themselves with
/// [RowGlide]; a row with no scope above it (a copy drawn over a dim, a lone
/// check row) shows the same wash on itself, without the glide.
///
/// The highlight rides on the row it is on, through scrolling and layout
/// changes, and only the move between two rows is animated.
///
/// One row of the list may rest ([RowGlide.rests]): the current one. The
/// highlight sits on it while no row is hovered, a hover carries it away, and
/// it glides back once the pointer has left, so the list has one highlight
/// and the current row needs no fill of its own (owner, 2026-12-14).
class RowGlideScope extends StatefulWidget {
  const RowGlideScope({
    super.key,
    required this.child,
    this.inset = 0,
    this.corners = Tokens.wellCorners,
  });

  final Widget child;

  /// How far the highlight stops short of a row's left and right edges: none
  /// in a list or a frame, where it meets the lines above and below, and
  /// [panelInset] in a floating panel. Rows whose text stands at the page's
  /// own edge, with nothing around them, take [pageInset], which goes past
  /// them so the highlight never cuts a letter.
  final double inset;
  final BorderRadius corners;

  static const panelInset = Tokens.space1;
  static const pageInset = -Tokens.space3;

  /// The scope whose highlight the rows under [context] share.
  static RowGlideScope? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_GlideHost>()?.scope?.widget;

  @override
  State<RowGlideScope> createState() => _RowGlideScopeState();
}

class _RowGlideScopeState extends State<RowGlideScope>
    with SingleTickerProviderStateMixin {
  late final _glide = AnimationController(vsync: this);
  Timer? _hold;

  // the row that wants the highlight, and the one it is drawn on
  _RowGlideState? _owner;
  _RowGlideState? _rest;
  _RowGlideState? _on;
  bool _shown = false;
  bool _scheduled = false;

  // the move in progress: where the highlight started from, relative to the
  // row it now rides on, and how big it was
  Offset _delta = Offset.zero;
  Size _from = Size.zero;
  Size _to = Size.zero;

  static const _curve = Curves.easeOutCubic;

  @override
  void dispose() {
    _hold?.cancel();
    _glide.dispose();
    super.dispose();
  }

  void pick(_RowGlideState row) {
    _owner = row;
    _schedule();
  }

  void release(_RowGlideState row) {
    if (_owner != row) return;
    _owner = null;
    _schedule();
  }

  void rest(_RowGlideState? row) {
    _rest = row;
    _schedule();
  }

  // the rows ask while the tree builds; the highlight settles once after it,
  // so a hand-over from one row to the next in one frame is one move
  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _settle();
    });
  }

  void _settle() {
    final owner = _owner;
    if (owner == null) {
      // a gap between two rows is not the end of the hover
      _hold?.cancel();
      final rest = _rest;
      // nothing lit yet: the highlight is on the resting row at once
      if (rest != null && !_shown) {
        _moveTo(rest);
        return;
      }
      _hold = Timer(Timings.rowGlideHold, () {
        if (!mounted || _owner != null) return;
        final rest = _rest;
        if (rest != null) {
          _moveTo(rest);
        } else if (_shown) {
          setState(() => _shown = false);
        }
      });
      return;
    }
    _hold?.cancel();
    _moveTo(owner);
  }

  void _moveTo(_RowGlideState owner) {
    final box = owner.box;
    if (box == null) return;
    if (identical(owner, _on)) {
      if (!_shown) setState(() => _shown = true);
      return;
    }
    final target = box.localToGlobal(Offset.zero);
    var delta = Offset.zero;
    var from = box.size;
    final old = _on?.box;
    if (_shown && old != null) {
      // from where the highlight is drawn now
      final t = _curve.transform(_glide.value);
      final at =
          old.localToGlobal(Offset.zero) + Offset.lerp(_delta, Offset.zero, t)!;
      delta = at - target;
      from = Size.lerp(_from, _to, t)!;
    }
    setState(() {
      _on = owner;
      _shown = true;
      _delta = delta;
      _from = from;
      _to = box.size;
    });
    _glide.duration = chooseMotionDuration(context, Tokens.motionOpen);
    _glide.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final on = _on;
    return ClipRect(
      clipper: _GlideClip(math.min(0, widget.inset)),
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          _GlideHost(scope: this, child: widget.child),
          if (on != null)
            Positioned(
              left: 0,
              top: 0,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _shown ? 1 : 0,
                  duration: chooseMotionDuration(context, Tokens.motionOpen),
                  child: AnimatedBuilder(
                    animation: _glide,
                    builder: (context, _) {
                      final t = _curve.transform(_glide.value);
                      final shift = Offset.lerp(_delta, Offset.zero, t)!;
                      final size = Size.lerp(_from, _to, t)!;
                      return CompositedTransformFollower(
                        link: on.link,
                        showWhenUnlinked: false,
                        offset: shift + Offset(widget.inset, 0),
                        child: SizedBox(
                          width: (size.width - widget.inset * 2).clamp(
                            0,
                            double.infinity,
                          ),
                          height: size.height,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Tokens.ink.withValues(
                                alpha: Tokens.flatHoverAlpha,
                              ),
                              borderRadius: widget.corners,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A row of a list, lit while [on]. Inside a [RowGlideScope] the scope's one
/// highlight comes to it; on its own it washes itself.
class RowGlide extends StatefulWidget {
  const RowGlide({
    super.key,
    required this.on,
    required this.child,
    this.rests = false,
  });

  final bool on;

  /// The list's highlight rests on this row while no row is lit: the current
  /// one. Without a scope it washes itself, lit or not.
  final bool rests;
  final Widget child;

  @override
  State<RowGlide> createState() => _RowGlideState();
}

class _RowGlideState extends State<RowGlide> {
  final link = LayerLink();
  _RowGlideScopeState? _scope;
  bool _gone = false;

  RenderBox? get box {
    if (_gone) return null;
    final box = context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize ? box : null;
  }

  @override
  void initState() {
    super.initState();
    _scope = context.getInheritedWidgetOfExactType<_GlideHost>()?.scope;
    if (widget.on) _scope?.pick(this);
    if (widget.rests) _scope?.rest(this);
  }

  @override
  void didUpdateWidget(RowGlide old) {
    super.didUpdateWidget(old);
    if (widget.rests != old.rests) {
      _scope?.rest(widget.rests ? this : null);
    }
    if (widget.on == old.on) return;
    widget.on ? _scope?.pick(this) : _scope?.release(this);
  }

  @override
  void dispose() {
    _gone = true;
    if (widget.rests) _scope?.rest(null);
    _scope?.release(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_scope == null) {
      return HoverMark(
        corners: Tokens.wellCorners,
        on: widget.on || widget.rests,
        child: widget.child,
      );
    }
    return CompositedTransformTarget(link: link, child: widget.child);
  }
}

/// Cuts the highlight at the list's edges, or [inset] past its sides.
class _GlideClip extends CustomClipper<Rect> {
  const _GlideClip(this.inset);

  final double inset;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(inset, 0, size.width - inset, size.height);

  @override
  bool shouldReclip(_GlideClip old) => inset != old.inset;
}

/// Tells the rows under it which scope's highlight to ride.
class _GlideHost extends InheritedWidget {
  const _GlideHost({required this.scope, required super.child});

  final _RowGlideScopeState? scope;

  @override
  bool updateShouldNotify(_GlideHost old) => scope != old.scope;
}

/// Rows under this wash themselves even inside a [RowGlideScope]: a copy of a
/// row drawn in an overlay is not in the list's layers, so the list's
/// highlight cannot ride it.
class RowGlideOff extends StatelessWidget {
  const RowGlideOff({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _GlideHost(scope: null, child: child);
}
