import 'package:flutter/widgets.dart';

import '../../components/touch_target.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/watching_titles.dart';
import '../library/library_row_menu.dart';
import '../library/lit_row.dart';
import '../library/row_tap_area.dart';
import 'finished_keys.dart';
import 'watching_words.dart';

/// What a [WatchingItem] is drawn with: whether it is lit, by the pointer or
/// while its panel is open, and what opens that panel.
/// A finished one has Rate and Undo ([finish]) in place of its key, and the ten
/// [stars] under them once they are out.
typedef WatchingItemView = ({
  bool lit,
  VoidCallback openPanel,
  Widget? finish,
  Widget? stars,
});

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

  /// Completed on a phone while the page is open: it says so itself, as there
  /// is no room for a message over the page.
  @protected
  bool get finished =>
      TouchTarget.active && title.row.status == EntryStatus.completed;

  /// How it lights once another device or Undo changed it: as a card, inside
  /// this room round it, or as a row when null.
  @protected
  EdgeInsets? get cardInset => null;

  /// Where the cover lies in [item], the whole of what is drawn.
  @protected
  Rect findCover(BuildContext context, Rect item);

  @protected
  Widget buildItem(BuildContext context, WatchingItemView view);

  @override
  Widget build(BuildContext context) {
    Rect coverOf(Rect item) => findCover(context, item);
    return LitRow(
      row: title.row,
      card: cardInset != null,
      inset: cardInset ?? EdgeInsets.zero,
      child: LibraryRowMenu(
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
              builder: (context, state) {
                Widget item([Widget? finish, Widget? stars]) =>
                    buildItem(context, (
                      lit: state.hovered || state.focused || held,
                      openPanel: openPanel,
                      finish: finish,
                      stars: stars,
                    ));
                return finished
                    ? FinishedKeys(
                        row: title.row,
                        builder: (_, keys, stars) => item(keys, stars),
                      )
                    : item();
              },
            );
          },
        ),
      ),
    );
  }
}
