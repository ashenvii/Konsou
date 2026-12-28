import 'package:flutter/widgets.dart';

import '../../library/library_row.dart';
import '../../library/watching_titles.dart';
import '../library/library_row_menu.dart';
import '../library/row_tap_area.dart';
import 'watching_words.dart';

/// What a [WatchingItem] is drawn with: whether it is lit, by the pointer or
/// while its panel is open, and what opens that panel.
typedef WatchingItemView = ({bool lit, VoidCallback openPanel});

/// A title on Watching, however it is drawn: a press opens its page, and a
/// right click or a finger that holds opens its quick panel.
abstract class WatchingItem extends StatelessWidget {
  const WatchingItem({
    super.key,
    required this.title,
    required this.now,
    required this.onOpen,
  });

  final WatchingTitle title;
  final DateTime now;
  final ValueChanged<LibraryRow> onOpen;

  /// Where the cover lies in [item], the whole of what is drawn.
  @protected
  Rect findCover(BuildContext context, Rect item);

  @protected
  Widget buildItem(BuildContext context, WatchingItemView view);

  @override
  Widget build(BuildContext context) {
    Rect coverOf(Rect item) => findCover(context, item);
    return LibraryRowMenu(
      row: title.row,
      onOpen: onOpen,
      grid: false,
      coverOf: coverOf,
      builder: (context, handle, held) => Builder(
        builder: (context) {
          void openPanel() =>
              openQuickPanel(context, handle, grid: false, coverOf: coverOf);
          return RowTapArea(
            row: title.row,
            describe: (_, name) => describeWatching(title, name, now),
            onOpen: () => onOpen(title.row),
            onContextMenu: (_) => openPanel(),
            builder: (context, state) => buildItem(context, (
              lit: state.hovered || state.focused || held,
              openPanel: openPanel,
            )),
          );
        },
      ),
    );
  }
}
