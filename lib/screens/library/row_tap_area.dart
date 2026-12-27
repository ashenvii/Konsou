import 'package:flutter/widgets.dart';

import '../../app/shown_name.dart';
import '../../components/press_wash.dart';
import '../../components/pressable.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';

/// What a Library row or card does under the pointer: a click opens it, a
/// right click or a long press asks for its menu at that position. A finger
/// washes it ([PressWash]). A screen reader hears [row] as one name, so what
/// [builder] writes of it is kept from it.
class RowTapArea extends StatelessWidget {
  const RowTapArea({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onContextMenu,
    required this.builder,
  });

  final LibraryRow row;
  final VoidCallback onOpen;

  /// The position in window coordinates.
  final ValueChanged<Offset> onContextMenu;
  final Widget Function(BuildContext context, PressState state) builder;

  @override
  Widget build(BuildContext context) {
    return ShownName(
      malId: row.malId,
      name: row.name,
      builder: (name) => Pressable(
        label: describeLibraryRow(row, name),
        onPressed: onOpen,
        builder: (context, state) => Semantics(
          onLongPress: () => _openMenuInMiddle(context),
          child: GestureDetector(
            // the whole row or card, not only what it paints: the gaps between
            // the cover, the words and the columns take a right click too
            behavior: HitTestBehavior.opaque,
            // else it is a second, nameless thing to a screen reader
            excludeFromSemantics: true,
            onSecondaryTapDown: (details) =>
                onContextMenu(details.globalPosition),
            onLongPressStart: (details) =>
                onContextMenu(details.globalPosition),
            child: PressWash(child: builder(context, state)),
          ),
        ),
      ),
    );
  }

  // a screen reader's hold has no place of its own
  void _openMenuInMiddle(BuildContext context) {
    final box = context.findRenderObject()! as RenderBox;
    onContextMenu(box.localToGlobal(box.size.center(Offset.zero)));
  }
}
