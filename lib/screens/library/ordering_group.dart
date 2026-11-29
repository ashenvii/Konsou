import 'package:flutter/widgets.dart';

import '../../components/toggle_chip.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';
import 'display_group.dart';

/// Display's Ordering: the sort as chips. A click starts one in its first
/// order, and on the chip in use flips it; the order in words sits right of
/// the heading.
class OrderingGroup extends StatelessWidget {
  const OrderingGroup({super.key, required this.sort, required this.onPick});

  final LibrarySort sort;
  final ValueChanged<SortBy> onPick;

  @override
  Widget build(BuildContext context) {
    final order = formatSortOrder(sort);
    return DisplayGroup(
      title: 'Ordering',
      now: order,
      child: Wrap(
        spacing: Tokens.besideGap,
        runSpacing: Tokens.besideGap,
        children: [
          for (final by in SortBy.values)
            _OrderingChip(
              by: by,
              sort: sort,
              order: order,
              onPressed: () => onPick(by),
            ),
        ],
      ),
    );
  }
}

class _OrderingChip extends StatelessWidget {
  const _OrderingChip({
    required this.by,
    required this.sort,
    required this.order,
    required this.onPressed,
  });

  final SortBy by;
  final LibrarySort sort;
  final String order;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final on = sort.by == by;
    final label = formatSortBy(by);
    return ToggleChip(
      label: label,
      on: on,
      spokenLabel: on ? '$label, $order' : label,
      onPressed: onPressed,
      // every chip keeps the arrow's room, so none changes width when picked
      trailing: (color) => SizedBox.square(
        dimension: Tokens.text1,
        child: on
            ? RotatedBox(
                quarterTurns: sort.descending ? 0 : 2,
                child: AppIcon(
                  AppIcons.chevronDown,
                  size: Tokens.text1,
                  color: color,
                ),
              )
            : null,
      ),
    );
  }
}
