import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'hairline.dart';
import 'row_glide.dart';

/// One part of a page of controls in a frame of its own: its [head] on top,
/// then [rows] with a line over each. Settings and the filters are both made
/// of these.
class SectionFrame extends StatelessWidget {
  const SectionFrame({super.key, required this.head, required this.rows});

  final Widget head;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Tokens.surface,
      borderRadius: Tokens.wellCorners,
      border: Border.all(color: Tokens.panelEdge),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        head,
        RowGlideScope(
          inset: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final row in rows) ...[
                const Hairline(color: Tokens.panelEdge),
                row,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
