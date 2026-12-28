import 'dart:math' show cos, pi;

import 'package:flutter/widgets.dart';

import '../components/hover_tip.dart';
import '../components/popover_placement.dart';
import '../components/pressable.dart';
import '../design/tokens.dart';
import 'bar_key.dart';

/// What the sync cloud shows. Each has its own shape, so none is told by
/// color or motion alone.
enum SyncCue { synced, syncing, lost, stopped, off }

/// The state of the Google Drive sync beside the wordmark: a cloud, plain when
/// in step, with two turning arrows while it syncs, with an exclamation mark
/// when it lost its connection or stopped, and struck through with no account.
class SyncCloud extends StatelessWidget {
  const SyncCloud({
    super.key,
    required this.cue,
    required this.label,
    required this.onPressed,
    this.keys,
  });

  final SyncCue cue;

  /// The state and what a press does, for the tip and a screen reader.
  final String label;

  /// The shortcut that syncs, shown while a press does.
  final String? keys;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HoverTip(
    label: label,
    keys: cue == SyncCue.synced || cue == SyncCue.lost ? keys : null,
    place: placePopover,
    child: Pressable(
      label: label,
      onPressed: onPressed,
      ring: false,
      builder: (context, state) => BarKey(
        lit: state.hovered,
        sunk: state.pressed,
        focused: state.focused,
        child: _Glyph(cue),
      ),
    ),
  );
}

class _Glyph extends StatefulWidget {
  const _Glyph(this.cue);

  final SyncCue cue;

  @override
  State<_Glyph> createState() => _GlyphState();
}

class _GlyphState extends State<_Glyph> with SingleTickerProviderStateMixin {
  // half a turn of the arrows, which look the same after it, or one breath
  late final _move = AnimationController(vsync: this);
  late SyncCue _shown = widget.cue;
  bool? _still;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still == _still) return;
    _still = still;
    _show();
  }

  @override
  void didUpdateWidget(_Glyph old) {
    super.didUpdateWidget(old);
    if (old.cue == widget.cue) return;
    if (_still! || _shown != SyncCue.syncing || widget.cue == _shown) {
      return _show();
    }
    // the arrows come to rest first, so a quick sync is no flicker
    _move.forward().then((_) {
      if (mounted) setState(_show);
    });
  }

  void _show() {
    _shown = widget.cue;
    _move.stop();
    if (!_still! && _shown == SyncCue.syncing) {
      _move
        ..duration = Tokens.cloudTurn ~/ 2
        ..repeat();
    } else if (!_still! && _shown == SyncCue.lost) {
      // three breaths and then still, so being offline draws nothing
      _move
        ..value = 0
        ..duration = Tokens.lampPulse
        ..repeat(count: 3);
    } else {
      _move.value = 0;
    }
  }

  @override
  void dispose() {
    _move.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: _CloudPainter.grid * _CloudPainter.unit,
      painter: _CloudPainter(_shown, _move),
    ),
  );
}

// drawn round, unlike the other icons: the owner's one exception
class _CloudPainter extends CustomPainter {
  _CloudPainter(this.cue, this.move) : super(repaint: move);

  final SyncCue cue;
  final Animation<double> move;

  static const _width = 20.0;
  static const _height = 18.0;
  static const grid = Size(_width, _height);

  /// The same scale as an icon on its 16 unit grid.
  static const unit = Tokens.iconSize / 16;

  // three puffs on a flat foot
  static final _cloud =
      [
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(9.3, 8), radius: 5)),
        Path()
          ..addOval(Rect.fromCircle(center: const Offset(15, 11), radius: 4)),
        Path()..addRect(const Rect.fromLTRB(5, 11, 15, 15)),
      ].fold(
        Path()..addOval(
          Rect.fromCircle(center: const Offset(5, 11.2), radius: 3.8),
        ),
        (cloud, part) => Path.combine(PathOperation.union, cloud, part),
      );

  static const _slashFrom = Offset(3, 17);
  static const _slashTo = Offset(18, 2);

  // all but a strip along the slash, which keeps it clear of the cloud
  static final _besideSlash = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(const Rect.fromLTRB(-2, -2, 22, 20))
    ..addPolygon(const [
      Offset(-0.5, 17.3),
      Offset(18.3, -1.5),
      Offset(21.5, 1.7),
      Offset(2.7, 20.5),
    ], true);

  static const _ring = Offset(9.7, 9.6);
  static const _ringRadius = 2.7;
  static final _arrowHead = Path()
    ..addPolygon(const [Offset(2, 0), Offset(0, -1.7), Offset(0, 1.7)], true);

  late final _color = switch (cue) {
    SyncCue.synced || SyncCue.syncing => Tokens.live,
    SyncCue.lost => Tokens.star,
    SyncCue.stopped => Tokens.red,
    SyncCue.off => Tokens.inkMuted,
  };
  late final _line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = _color;
  late final _fill = Paint()..color = _color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(unit);
    if (cue == SyncCue.lost) {
      // the breath is in the paint's own colour, so no layer is made
      final faded = _color.withValues(
        alpha: 0.7 + 0.3 * cos(move.value * 2 * pi),
      );
      _line.color = faded;
      _fill.color = faded;
    }
    if (cue == SyncCue.off) {
      canvas
        ..drawLine(_slashFrom, _slashTo, _line)
        ..clipPath(_besideSlash);
    }
    canvas.drawPath(_cloud, _line);
    switch (cue) {
      case SyncCue.syncing:
        _paintArrows(canvas);
      case SyncCue.lost || SyncCue.stopped:
        canvas
          ..drawLine(const Offset(9.8, 6.6), const Offset(9.8, 9.6), _line)
          ..drawCircle(const Offset(9.8, 12.1), 0.95, _fill);
      case SyncCue.synced || SyncCue.off:
        break;
    }
  }

  void _paintArrows(Canvas canvas) {
    canvas
      ..translate(_ring.dx, _ring.dy)
      ..rotate(move.value * pi);
    for (var arrow = 0; arrow < 2; arrow++) {
      canvas
        ..rotate(pi)
        ..drawArc(
          Rect.fromCircle(center: Offset.zero, radius: _ringRadius),
          pi,
          pi * 0.55,
          false,
          _thin,
        )
        ..save()
        ..rotate(pi * 0.05)
        ..translate(0, -_ringRadius)
        ..drawPath(_arrowHead, _fill)
        ..restore();
    }
  }

  late final _thin = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.5
    ..color = _color;

  @override
  bool shouldRepaint(_CloudPainter old) => old.cue != cue;
}
