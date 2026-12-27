import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_providers.dart';
import '../../app/providers.dart';
import '../../app/quick_search_providers.dart';
import '../../app/shown_entries.dart';
import '../../components/solid_icon_button.dart';
import '../../components/status_chip.dart';
import '../../icons/app_icons.dart';
import '../../library/entry_status.dart';
import '../../library/quick_search.dart';
import '../library/library_row_menu.dart';

/// What a title on Discover is drawn from.
typedef FoundTitleView = ({
  /// With the status it has on the list now.
  QuickRow row,

  /// Its name as it may be shown.
  String name,

  /// Its quick panel is open.
  bool held,

  /// The plus that puts it on the list as Planned, or the status it has.
  Widget mark,
});

/// A title on one of Discover's tabs, however it is drawn: it opens its page,
/// its plus puts it on the list, and a right click or a finger that holds
/// opens its quick panel. While it shows it fetches what is not known of it.
class FoundTitle extends ConsumerWidget {
  const FoundTitle({
    super.key,
    required this.row,
    required this.onOpen,
    required this.builder,
    this.coverOf,
  });

  final QuickRow row;
  final ValueChanged<QuickRow> onOpen;
  final Widget Function(BuildContext context, FoundTitleView view) builder;

  /// Where the cover lies in a row; a card's is across its top.
  final Rect Function(Rect item)? coverOf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // as shown: a title just added, or a removal waiting on its toast
    final shown = ref.watch(
      shownEntryProvider.select((map) => findShownRow(map.value, row)),
    );
    final malId = row.malId!;
    if (isLoadingRow(row)) {
      ref.watch(detailOnScreenProvider(malId, lane: Lane.page));
    }
    final view = shown == null
        ? row
        : row.withProgress(shown.status, shown.episodes, shown.score);
    void add(EntryStatus status) =>
        ref.read(foundTitlesProvider.notifier).add(row, status);
    return LibraryRowMenu(
      row: buildPanelRow(row, added: shown),
      menuKey: ValueKey(row.key),
      grid: coverOf == null,
      coverOf: coverOf,
      onOpen: (_) => onOpen(row),
      onAdd: shown == null ? add : null,
      builder: (context, handle, held) => Builder(
        builder: (context) {
          void openPanel() => openQuickPanel(
            context,
            handle,
            grid: coverOf == null,
            coverOf: coverOf,
          );
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onSecondaryTap: openPanel,
            onLongPress: openPanel,
            child: builder(context, (
              row: view,
              name: HiddenTitles.nameFor(ref, malId, row.name),
              held: held,
              mark: shown == null
                  ? SolidIconButton(
                      icon: AppIcons.plus,
                      label: 'Plan to watch',
                      onPressed: () => add(EntryStatus.planned),
                    )
                  : StatusChip(status: shown.status, onPressed: openPanel),
            )),
          );
        },
      ),
    );
  }
}
