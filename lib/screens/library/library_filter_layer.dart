import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/presence.dart';
import '../../components/scroll_through_popovers.dart';
import '../../library/filter_presets.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'library_filter_bar.dart';
import 'library_top.dart';

/// The filter bar, laid over the rows under the heading and the line of
/// filters that are on, so the rows never move and still scroll under it,
/// and the line's chips and Clear all stay in reach. A click on that line
/// leaves it open; a click anywhere else closes it and goes no further.
class LibraryFilterLayer extends ConsumerWidget {
  const LibraryFilterLayer({
    super.key,
    required this.found,
    required this.tab,
    required this.filter,
    required this.lineHeight,
    required this.menusOpen,
    required this.onMenuOpen,
  });

  /// The rows find kept, before the filters; null while loading, when the bar
  /// is not shown.
  final List<LibraryRow>? found;
  final LibraryTab tab;
  final LibraryFilter filter;

  /// How tall the line of filters that are on is now, as it slides.
  final double lineHeight;
  final ValueGetter<int> menusOpen;
  final ValueChanged<bool> onMenuOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = found;
    final show = ref.watch(libraryFilterBarOpenProvider) && rows != null;
    final close = ref.read(libraryFilterBarOpenProvider.notifier).close;
    final choice = ref.read(libraryFilterChoiceProvider.notifier);
    final presetChoice = ref.read(libraryPresetsProvider.notifier);
    final presets = ref.watch(libraryPresetsProvider).value ?? const [];
    final lit = findLitPreset(presets, filter);
    return Positioned(
      top: LibraryTop.headingHeight + lineHeight,
      left: 0,
      right: 0,
      // its tap region is off as soon as it closes, so a click while it fades
      // out goes to the rows
      child: TapRegion(
        enabled: show,
        groupId: LibraryFilterBar,
        consumeOutsideTaps: true,
        onTapOutside: (_) {
          // an open dropdown takes the click for itself
          if (menusOpen() == 0) close();
        },
        child: Presence(
          visible: show,
          child: show
              ? ScrollThroughPopovers(
                  group: LibraryFilterBar,
                  onOpen: onMenuOpen,
                  child: LibraryFilterBar(
                    rows: filterRowsByTab(rows, tab),
                    filter: filter,
                    onToggle: choice.toggle,
                    onRange: choice.setRange,
                    onClear: choice.clear,
                    onSavePreset: (name) => presetChoice.add(name, filter),
                    presets: presets,
                    litPreset: lit,
                    // the one on comes off; any other takes the place of
                    // the filters that are on
                    onApplyPreset: (preset) => preset == lit
                        ? choice.clearAll()
                        : choice.apply(preset.filter),
                    onRenamePreset: presetChoice.rename,
                    onRemovePreset: presetChoice.remove,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
