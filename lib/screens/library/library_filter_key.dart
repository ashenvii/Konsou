import 'package:flutter/widgets.dart';

import '../../components/count_badge.dart';
import '../../components/hover_tip.dart';
import '../../components/labelled_key.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../icons/app_icons.dart';

/// The Library's Filter key: shows or hides the filter bar, as Shift F does,
/// an icon alone, lit while the bar shows, with how many filters are on. A hover tip under
/// it names its shortcut.
class LibraryFilterKey extends StatelessWidget {
  const LibraryFilterKey({
    super.key,
    required this.count,
    required this.open,
    required this.onPressed,
  });

  final int count;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return HoverTip(
      label: 'Filter',
      keys: 'Shift+F',
      place: placePopover,
      child: Pressable(
        label: count == 0 ? 'Filter' : 'Filter, $count on',
        expanded: open,
        onPressed: onPressed,
        builder: (context, state) => LabelledKey(
          icon: AppIcons.sliders,
          label: 'Filter',
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          on: open,
          iconOnly: true,
          trailing: count > 0 ? CountBadge(count) : null,
        ),
      ),
    );
  }
}
