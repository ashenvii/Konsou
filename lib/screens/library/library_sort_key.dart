import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/choice_key.dart';
import '../../components/foot_sheet.dart';
import '../../components/hairline.dart';
import '../../components/labelled_key.dart';
import '../../components/panel_frame.dart';
import '../../components/phone_window.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';
import 'sort_arrow.dart';
import 'sheet_dim.dart';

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
    final phone = hasFootSheets(context);
    final iconOnly = phone || isPhone(context);
    return AppPopover(
      // the sheet is drawn in a layer of its own, which it cannot change to
      // while open
      key: ValueKey(phone),
      ownLayer: phone,
      scrollThrough: !phone,
      backdrop: phone ? buildSheetDim : null,
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        label: 'Sort, $name, ${formatSortOrder(sort)}',
        expanded: handle.isOpen,
        onPressed: phone ? () => openAtFoot(context, handle) : handle.open,
        builder: (context, state) => LabelledKey(
          bare: true,
          icon: AppIcons.sort,
          label: name,
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          on: handle.isOpen,
          // a phone's heading has no room for the word
          iconOnly: iconOnly,
          trailing: iconOnly
              ? null
              : SortArrow(
                  sort: sort,
                  color: handle.isOpen ? Tokens.onPop : Tokens.inkMuted,
                ),
        ),
      ),
      popoverBuilder: (context, handle) => _panel(context),
    );
  }

  // the sorts, then the two orders of the one in use
  Widget _panel(BuildContext context) {
    final (first, flipped) = formatSortOrders(sort.by);
    final isFirst = sort == getFirstOrder(sort.by);
    Widget order(String label, {required bool first}) => Expanded(
      child: ChoiceKey(
        label: label,
        on: isFirst == first,
        onPressed: () => onOrder(first: first),
      ),
    );
    final sheet = hasFootSheets(context);
    return PanelFrame(
      sheet: sheet,
      maxHeight: sheet ? getFootSheetHeight(context) : null,
      child: PanelScroll(
        children: [
          Padding(
            padding: const EdgeInsets.all(Tokens.space1),
            child: AppMenu(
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
          ),
          const Hairline.inPanel(),
          Padding(
            // level with the rows' text
            padding: const EdgeInsets.symmetric(
              horizontal: Tokens.space4,
              vertical: Tokens.space3,
            ),
            child: Row(
              children: [
                order(first, first: true),
                const SizedBox(width: Tokens.space2),
                order(flipped, first: false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
