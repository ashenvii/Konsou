import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/quick_search_providers.dart';
import '../../components/app_popover.dart';
import '../../components/choice_key.dart';
import '../../components/foot_sheet.dart';
import '../../components/page_dim.dart';
import '../../components/panel_frame.dart';
import '../../components/presence.dart';
import '../../components/toggle_chip.dart';
import '../../design/timings.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/count_format.dart';
import '../../library/quick_search.dart';
import '../../library/search_filter.dart';
import '../library/filter_panel.dart';
import '../library/library_filters.dart';

/// What a search went through and what was left, as the filters' foot and the
/// end of the results say it: "38 found in 1,500 titles, 2 on your list".
String formatSearchTally(QuickState state) {
  if (!state.asking) return 'All anime';
  if (state.searching) return 'Looking';
  final found = state.foundOnline;
  final listed = state.listed;
  if (state.lookedAt == 0 && state.failed && !isListOnly(state.filter)) {
    return 'MAL could not be reached';
  }
  // words are answered whole, and so is the list alone
  if (state.typing || state.lookedAt == 0) {
    return formatCountOf(found + listed, 'title');
  }
  final all =
      '${formatCount(found)} found in ${formatCountOf(state.lookedAt, 'title')}';
  return listed == 0 ? all : '$all, ${formatCount(listed)} on your list';
}

/// How many filters of a search are on, its order counted as one.
int countSearchFilters(QuickState state) =>
    state.filter.count + (state.order == SearchOrder.top ? 0 : 1);

/// The filters of a search over all anime, in the Library's [FilterPanel]:
/// the order first, then every field. They narrow the search behind them as
/// they are set.
class SearchFilters extends ConsumerWidget {
  const SearchFilters({super.key, required this.onDone, this.sheet = false});

  final VoidCallback onDone;
  final bool sheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(quickSearchProvider);
    final search = ref.read(quickSearchProvider.notifier);
    final filter = state.filter;
    return FilterPanel(
      // nothing is counted, so it needs no rows
      rows: const [],
      filter: filter,
      offer: buildSearchOffer(DateTime.now(), studios: search.listStudios()),
      presets: null,
      lead: (
        name: 'Order',
        isSet: state.order != SearchOrder.top,
        child: Wrap(
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          children: [
            for (final order in SearchOrder.values)
              ToggleChip(
                label: order.getLabel(typed: state.typing),
                on: order == state.order,
                onPressed: () => search.setOrder(order),
              ),
          ],
        ),
      ),
      tally: formatSearchTally(state),
      sheet: sheet,
      onToggle: (field, value) => search.setFilter(filter.toggle(field, value)),
      // a slider sets it at every step
      onRange: (field, range) => search.setFilter(
        filter.withRange(field, range),
        wait: Timings.searchDebounce,
      ),
      onClear: (field) => search.setFilter(filter.clear(field)),
      onClearAll: search.clearFilters,
      onDone: onDone,
    );
  }
}

/// The key that opens a search's filters, with how many are on. Standing up
/// they are a sheet from the foot; elsewhere [onBeside] opens them beside the
/// results.
class SearchFilterKey extends StatelessWidget {
  const SearchFilterKey({
    super.key,
    required this.count,
    required this.isBeside,
    required this.onBeside,
  });

  final int count;

  /// Whether they stand beside the results now.
  final bool isBeside;
  final VoidCallback onBeside;

  @override
  Widget build(BuildContext context) => AppPopover(
    ownLayer: true,
    scrollThrough: false,
    backdrop: (context, handle, _) => FadeTransition(
      opacity: Presence.heldOf(context)!,
      child: PageDim(onClose: handle.close, blocksSemantics: true),
    ),
    builder: (context, handle) => ChoiceKey.chip(
      label: count == 0 ? 'Filters' : 'Filters, $count on',
      icon: AppIcons.sliders,
      count: count,
      on: handle.isOpen || isBeside,
      onPressed: () {
        // the keyboard would stand over them
        FocusManager.instance.primaryFocus?.unfocus();
        hasFilterSheet(context) ? openAtFoot(context, handle) : onBeside();
      },
    ),
    popoverBuilder: (context, handle) => PanelFrame(
      sheet: true,
      maxHeight: getFootSheetHeight(context),
      liftForKeyboard: true,
      child: SearchFilters(sheet: true, onDone: handle.close),
    ),
  );
}
