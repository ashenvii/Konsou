import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'hairline.dart';
import 'row_glide.dart';

/// One part of a page of controls in a frame of its own: its [head] on top,
/// then [rows] with a line between them. Settings and the filters are both
/// made of these.
class SectionFrame extends StatelessWidget {
  const SectionFrame({super.key, this.head, required this.rows});

  /// Null where the page's heading names the part already.
  final Widget? head;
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
        ?head,
        RowGlideScope(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, row) in rows.indexed) ...[
                if (index > 0 || head != null) const Hairline.inPanel(),
                row,
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
