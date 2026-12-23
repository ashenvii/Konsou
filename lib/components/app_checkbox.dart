import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../library/entry_status.dart';
import 'motion.dart';
import 'pressable.dart';

/// A checkbox's three states.
enum CheckValue { empty, checked, excluded }

/// A flat rounded box. Empty is a ring, checked is pop with an ink check,
/// excluded is the empty ring with a red minus. With [allowExclude] off it
/// only switches between empty and checked. A box whose check means
/// Completed ([completes]) checks in live green with a dark check
/// (DECISIONS "Airing is live green"); only that colour changes.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.allowExclude = false,
    this.onHover,
    this.zone,
    this.alignment = Alignment.center,
    this.completes = false,
  });

  final CheckValue value;
  final bool completes;
  final ValueChanged<CheckValue>? onChanged;
  final bool allowExclude;

  /// Tells a row around the box when the pointer is on it, so the row can
  /// give up its own hover mark and the two never both light.
  final ValueChanged<bool>? onHover;

  /// The area that takes the tap, with the box in it at [alignment]. Without it only
  /// the box does (and a touch screen widens that to the touch target).
  final Size? zone;
  final Alignment alignment;

  CheckValue get _next => switch (value) {
    CheckValue.empty => CheckValue.checked,
    CheckValue.checked => allowExclude ? CheckValue.excluded : CheckValue.empty,
    CheckValue.excluded => CheckValue.empty,
  };

  @override
  Widget build(BuildContext context) {
    // Excluded is not "unchecked" or "checked": say it, since only a minus
    // shows it.
    return Semantics(
      value: switch (value) {
        CheckValue.excluded => 'excluded',
        _ => null,
      },
      child: MouseRegion(
        onEnter: (_) => onHover?.call(true),
        onExit: (_) => onHover?.call(false),
        child: Pressable(
          onPressed: onChanged == null ? null : () => onChanged!(_next),
          label: completes ? EntryStatus.completed.label : null,
          checked: value == CheckValue.checked,
          builder: (context, state) {
            final box = _Box(
              value: value,
              completes: completes,
              hovered: state.hovered,
              pressed: state.pressed,
            );
            final zone = this.zone;
            if (zone == null) return box;
            return SizedBox.fromSize(
              size: zone,
              child: Align(alignment: alignment, child: box),
            );
          },
        ),
      ),
    );
  }
}

class _Box extends StatelessWidget {
  const _Box({
    required this.value,
    required this.completes,
    required this.hovered,
    required this.pressed,
  });

  final CheckValue value;
  final bool completes;
  final bool hovered;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    final filled = value == CheckValue.checked;
    // an unchecked box under the pointer, or pressed, gets a pop ring
    final lit = !filled && (hovered || pressed);
    final fill = completes ? Tokens.live : Tokens.popFill;
    return AnimatedContainer(
      duration: chooseMotionDuration(context, Tokens.motionSegment),
      width: Tokens.checkboxSize,
      height: Tokens.checkboxSize,
      decoration: BoxDecoration(
        color: filled ? fill : null,
        borderRadius: Tokens.checkboxCorners,
        border: Border.all(
          color: filled ? fill : (lit ? Tokens.pop : Tokens.checkboxEdge),
          width: lit ? Tokens.hoverEdge : Tokens.checkboxRing,
        ),
      ),
      child: CustomPaint(
        painter: _MarkPainter(
          value,
          completes && filled ? Tokens.onLive : Tokens.ink,
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.value, this.ink);

  final CheckValue value;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (value == CheckValue.empty) return;
    final mark = Paint()
      ..color = value == CheckValue.excluded ? Tokens.red : ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = Tokens.checkboxMark
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // drawn for a box of checkboxSize; this scales it with the box
    final u = size.width / Tokens.checkboxSize;
    if (value == CheckValue.checked) {
      final path = Path()
        ..moveTo(5.5 * u, 10.5 * u)
        ..lineTo(8.5 * u, 13.5 * u)
        ..lineTo(14.5 * u, 6.5 * u);
      canvas.drawPath(path, mark);
    } else {
      final y = size.height / 2;
      canvas.drawLine(
        Offset(5.5 * u, y),
        Offset(size.width - 5.5 * u, y),
        mark,
      );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.value != value || old.ink != ink;
}
