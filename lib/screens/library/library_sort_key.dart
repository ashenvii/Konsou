import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/choice_key.dart';
import '../../components/hairline.dart';
import '../../components/labelled_key.dart';
import '../../components/panel_column.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';

/// The Library's one Sort key, in the heading for both layouts: the sort in
/// use and its direction, opening the sorts (a click starts one, or flips
/// the one in use) and its two orders. The list's captions set the same
/// sort, so the key always reads what they show.
class LibrarySortKey extends StatelessWidget {
  const LibrarySortKey({
    super.key,
    required this.sort,
    required this.onPick,
    required this.onOrder,
  });

  final LibrarySort sort;
  final ValueChanged<SortBy> onPick;

  /// The sort's first order ([first]) or flipped.
  final void Function({required bool first}) onOrder;

  @override
  Widget build(BuildContext context) {
    final name = formatSortBy(sort.by);
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        label: 'Sort, $name, ${formatSortOrder(sort)}',
        expanded: handle.isOpen,
        onPressed: handle.open,
        builder: (context, state) => LabelledKey(
          icon: AppIcons.sort,
          label: name,
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          on: handle.isOpen,
          trailing: SortArrow(sort: sort),
        ),
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) =>
          Focus(autofocus: true, child: _panel()),
    );
  }

  // the sorts, then the two orders of the one in use
  Widget _panel() {
    final (first, flipped) = formatSortOrders(sort.by);
    final isFirst = sort == getFirstOrder(sort.by);
    Widget order(String label, {required bool first}) => Expanded(
      child: ChoiceKey(
        label: label,
        on: isFirst == first,
        onPressed: () => onOrder(first: first),
      ),
    );
    return PanelColumn(
      padding: const EdgeInsets.all(Tokens.space1),
      children: [
        AppMenu(
          panel: false,
          marks: true,
          entries: [
            for (final by in SortBy.values)
              MenuEntry(
                label: formatSortBy(by),
                selected: by == sort.by,
                onPressed: () => onPick(by),
              ),
          ],
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: Tokens.space1),
          child: Hairline(),
        ),
        Padding(
          padding: const EdgeInsets.all(Tokens.space2),
          child: Row(
            children: [
              order(first, first: true),
              const SizedBox(width: Tokens.space2),
              order(flipped, first: false),
            ],
          ),
        ),
      ],
    );
  }
}

/// Which way the sort runs, as the list's captions and the Sort key draw it:
/// down for descending.
class SortArrow extends StatelessWidget {
  const SortArrow({super.key, required this.sort});

  final LibrarySort sort;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: sort.descending ? 0 : 2,
      child: const AppIcon(
        AppIcons.chevronDown,
        size: Tokens.text1,
        color: Tokens.pop,
      ),
    );
  }
}
