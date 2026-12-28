import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../library/library_view.dart';
import 'list_columns.dart';
import 'sort_arrow.dart';
import '../../components/touch_target.dart';

/// One caption in the Library list's header bar: a column's name, with a sort
/// arrow when the list is sorted by it, and a press that sorts.
class ListCaption extends StatelessWidget {
  const ListCaption({
    super.key,
    required this.label,
    required this.sorted,
    required this.onPressed,
    this.alignment,
  });

  final String label;

  /// Where its name sits when it fills its cell; null when it is only as wide
  /// as its name and sort arrow, as beside a funnel.
  final Alignment? alignment;
  final LibrarySort? sorted;

  /// Null for a column that does not sort.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final sorted = this.sorted;
    final how = sorted == null
        ? 'not sorted'
        : sorted.descending
        ? 'sorted descending'
        : 'sorted ascending';
    return Pressable(
      label: onPressed == null ? label : '$label, $how',
      onPressed: onPressed,
      builder: (context, state) {
        final lit = state.hovered || state.focused;
        final color = sorted != null
            ? Tokens.ink
            : lit
            ? Tokens.inkSoft
            : Tokens.inkMuted;
        final name = Container(
          height: TouchTarget.keyHeight,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: sorted != null
                    ? Tokens.pop
                    : Tokens.ground.withValues(alpha: 0),
                width: Tokens.litEdge,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: CapCenteredText(
                  label,
                  style: ListColumns.captionStyle(color),
                ),
              ),
              if (sorted != null) ...[
                const SizedBox(width: Tokens.space1),
                SortArrow(sort: sorted),
              ],
            ],
          ),
        );
        final alignment = this.alignment;
        return alignment == null
            ? name
            : Align(alignment: alignment, child: name);
      },
    );
  }
}
