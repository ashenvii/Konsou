import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/entry_status.dart';
import 'cap_centered.dart';
import 'dashes.dart';
import 'one_line_text.dart';
import 'pressable.dart';

/// The chip that ends a Quick search row: a filled chip with the status word
/// for a title on the list, a dashed "+ Add" for one that is not. A click on
/// it is told to [onPressed], which opens the status menu; without one the
/// chip only shows.
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.status,
    this.highlighted = false,
    this.onPressed,
  });

  /// Null for a title that is not on the list.
  final EntryStatus? status;

  /// Whether the row is the one under the highlight; "+ Add" lights with it.
  final bool highlighted;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    return Pressable(
      onPressed: onPressed,
      label: status?.label ?? 'Add',
      builder: (context, state) {
        final lit = highlighted || (onPressed != null && state.hovered);
        final style = AppText.caption(
          status != null || lit ? Tokens.ink : Tokens.inkMuted,
        );
        // the capitals, not the line box, sit on the middle of the chip
        final words = Center(
          child: CapCentered(
            style: style,
            child: OneLineText(status?.label ?? '+ Add', style: style),
          ),
        );
        return SizedBox(
          width: Tokens.statusChipWidth,
          height: Tokens.statusChipHeight,
          child: status != null
              ? ColoredBox(color: Tokens.keyCapFace, child: words)
              : CustomPaint(
                  painter: _DashedEdge(lit ? Tokens.ink : Tokens.checkboxEdge),
                  child: words,
                ),
        );
      },
    );
  }
}

class _DashedEdge extends CustomPainter {
  const _DashedEdge(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const half = Tokens.checkboxRing / 2;
    final edge = Path()
      ..addRect(
        Rect.fromLTWH(
          half,
          half,
          size.width - Tokens.checkboxRing,
          size.height - Tokens.checkboxRing,
        ),
      );
    canvas.drawPath(
      dashedPath(edge, Tokens.chipDash, Tokens.chipGap),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Tokens.checkboxRing
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_DashedEdge old) => old.color != color;
}
