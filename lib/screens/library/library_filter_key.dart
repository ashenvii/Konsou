import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_popover.dart';
import '../../components/count_badge.dart';
import '../../components/hover_tip.dart';
import '../../components/page_dim.dart';
import '../../components/presence.dart';
import '../../components/labelled_key.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../components/scroll_through_popovers.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/filter_presets.dart';
import '../../library/library_row.dart';
import 'filter_panel.dart';

/// The Library's Filter key, an icon alone with how many filters are on: it
/// opens the [FilterPanel] under it with an arrow, as Shift F does, and lights
/// while it is open. On a phone the panel is a sheet up from the foot. A hover
/// tip under it names its shortcut.
class LibraryFilterKey extends ConsumerStatefulWidget {
  const LibraryFilterKey({super.key, required this.rows});

  /// The tab's rows after Find, before the filters; null while loading, when
  /// the key does nothing.
  final List<LibraryRow>? rows;

  @override
  ConsumerState<LibraryFilterKey> createState() => _LibraryFilterKeyState();
}

class _LibraryFilterKeyState extends ConsumerState<LibraryFilterKey> {
  final _key = GlobalKey();

  // the most the panel may take: on a phone the window under the bar, else
  // the room under the key, its arrow and a margin at the window's foot
  double _room(bool sheet) {
    final window = MediaQuery.sizeOf(context).height;
    if (sheet) return window - Tokens.barHeight;
    final box = _key.currentContext!.findRenderObject()! as RenderBox;
    final bottom = box.localToGlobal(box.size.bottomLeft(Offset.zero)).dy;
    // the window is never shorter than WindowConfig.minSize, so there is
    // always room
    return window -
        bottom -
        Tokens.space1 -
        Tokens.popoverArrowHeight -
        Tokens.space3;
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final filter = ref.watch(libraryFilterChoiceProvider);
    final count = filter.count;
    final sheet = MediaQuery.sizeOf(context).width < Tokens.phoneWidth;
    final shown = ref.read(libraryFilterOpenProvider.notifier);
    return AppPopover(
      arrow: !sheet,
      // its own layer, as the quick panel's, so the sheet's dim can take the
      // page out of a screen reader's tree
      ownLayer: true,
      gap: sheet ? 0 : Tokens.space1,
      place: sheet ? placeAtFoot : placePopover,
      // the sheet dims the page, as the quick panel's does
      scrollThrough: !sheet,
      backdrop: sheet
          ? (context, handle, _) => FadeTransition(
              opacity: Presence.heldOf(context)!,
              child: PageDim(onClose: handle.close, blocksSemantics: true),
            )
          : null,
      // the line of filters that are on works while it is open
      tapGroup: LibraryFilterKey,
      onOpenChanged: (open, _) => open ? shown.show() : shown.close(),
      builder: (context, handle) => Consumer(
        builder: (context, ref, _) {
          void open() {
            // nothing to filter while loading; Shift F asked, so it is told
            if (rows == null) {
              shown.close();
              return;
            }
            if (sheet) {
              final window = MediaQuery.sizeOf(context);
              handle.openOver(Rect.fromLTWH(0, window.height, window.width, 0));
            } else {
              handle.open();
            }
          }

          // Shift F and Escape ask through the provider
          ref.listen(libraryFilterOpenProvider, (_, want) {
            if (want && !handle.isOpen) open();
            if (!want && handle.isOpen) handle.close();
          });
          return HoverTip(
            key: _key,
            label: 'Filter',
            keys: 'Shift+F',
            place: placePopover,
            child: Pressable(
              label: count == 0 ? 'Filter' : 'Filter, $count on',
              expanded: handle.isOpen,
              onPressed: () => handle.isOpen ? handle.close() : open(),
              builder: (context, state) => LabelledKey(
                icon: AppIcons.sliders,
                label: 'Filter',
                lit: state.hovered || state.focused,
                sunk: state.pressed,
                on: handle.isOpen,
                iconOnly: true,
                trailing: count > 0 ? CountBadge(count) : null,
              ),
            ),
          );
        },
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) => _keepScope(
        sheet,
        Focus(
          autofocus: true,
          child: Consumer(
            builder: (context, ref, _) {
              final filter = ref.watch(libraryFilterChoiceProvider);
              final choice = ref.read(libraryFilterChoiceProvider.notifier);
              final presetChoice = ref.read(libraryPresetsProvider.notifier);
              final presets =
                  ref.watch(libraryPresetsProvider).value ?? const [];
              final lit = findLitPreset(presets, filter);
              return FilterPanel(
                rows: rows ?? const [],
                filter: filter,
                presets: presets,
                sheet: sheet,
                maxHeight: _room(sheet),
                onToggle: choice.toggle,
                onRange: choice.setRange,
                onClear: choice.clear,
                onClearAll: choice.clearAll,
                // the one on comes off; any other takes the place of the
                // filters that are on
                onApplyPreset: (preset) => preset == lit
                    ? choice.clearAll()
                    : choice.apply(preset.filter),
                onRenamePreset: presetChoice.rename,
                onRemovePreset: presetChoice.remove,
                onSavePreset: (name) => presetChoice.add(name, filter),
                onDone: handle.close,
              );
            },
          ),
        ),
      ),
    );
  }

  // its own layer is built under the page's overlay, away from the top's
  // scope; told it again, a preset's menu opened inside counts as inside
  // the panel. The sheet stands apart, with its dim.
  Widget _keepScope(bool sheet, Widget panel) {
    final scope = ScrollThroughPopovers.maybeOf(context);
    if (sheet || scope == null) return panel;
    return ScrollThroughPopovers(
      group: scope.group,
      closeOnScroll: scope.closeOnScroll,
      child: panel,
    );
  }
}
