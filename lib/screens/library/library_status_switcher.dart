import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/heading_switcher.dart';
import '../../components/touch_target.dart';
import '../../library/count_format.dart';
import '../../library/library_view.dart';

/// The heading that switches the status tab, with counts.
class LibraryStatusSwitcher extends StatelessWidget {
  const LibraryStatusSwitcher({
    super.key,
    required this.selected,
    required this.counts,
    required this.onSelect,
    this.room = double.infinity,
  });

  final LibraryTab selected;
  final Map<LibraryTab, int>? counts;
  final ValueChanged<LibraryTab> onSelect;

  /// As [HeadingSwitcher.room].
  final double room;

  @override
  Widget build(BuildContext context) {
    String? countOf(LibraryTab tab) {
      final count = counts?[tab];
      return count == null ? null : formatCount(count);
    }

    final entries = [
      for (final tab in LibraryTab.values)
        MenuEntry(
          label: formatLibraryTab(tab),
          selected: tab == selected,
          count: countOf(tab) ?? '0',
          // a hairline after All and before On hold
          hairlineAbove: tab == LibraryTab.watching || tab == LibraryTab.onHold,
          onPressed: () => onSelect(tab),
        ),
    ];
    return HeadingSwitcher(
      title: 'Library',
      room: room,
      current: formatLibraryTab(selected),
      count: countOf(selected),
      // a phone has no keys to press, nor the height for the line
      footnote: TouchTarget.active
          ? null
          : 'Alt + 1 to 6 switches without opening',
      entries: entries,
    );
  }
}
