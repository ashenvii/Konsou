import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/phone_window.dart';
import '../../components/presence.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';
import '../../library/library_row.dart';
import 'filter_panel.dart';

/// Whether the filters are a sheet up from the foot, not beside the page. On
/// a phone held on its side a sheet has no height, so they stand beside it.
bool hasFilterSheet(BuildContext context) =>
    MediaQuery.sizeOf(context).width < Tokens.filterSideMinWidth &&
    !isPhoneOnSide(context);

/// The Library's filters and presets in a [FilterPanel].
class LibraryFilters extends ConsumerWidget {
  const LibraryFilters({
    super.key,
    required this.rows,
    required this.onDone,
    this.sheet = false,
  });

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final VoidCallback onDone;
  final bool sheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(libraryFilterChoiceProvider);
    final choice = ref.read(libraryFilterChoiceProvider.notifier);
    final presetChoice = ref.read(libraryPresetsProvider.notifier);
    final presets = ref.watch(libraryPresetsProvider).value ?? const [];
    final lit = findLitPreset(presets, filter);
    return FilterPanel(
      rows: rows,
      filter: filter,
      presets: presets,
      sheet: sheet,
      jump: ref.watch(libraryFilterJumpProvider),
      onToggle: choice.toggle,
      onRange: choice.setRange,
      onClear: choice.clear,
      onClearAll: choice.clearAll,
      // the one on comes off; any other takes the place of the filters on
      onApplyPreset: (preset) =>
          preset == lit ? choice.clearAll() : choice.apply(preset.filter),
      onRenamePreset: presetChoice.rename,
      onRemovePreset: presetChoice.remove,
      onSavePreset: (name) => presetChoice.add(name, filter),
      onDone: onDone,
    );
  }
}

/// The filters beside the page, sliding in from the window's right edge and
/// back out to it.
class SideFilters extends StatelessWidget {
  const SideFilters({
    super.key,
    required this.open,
    required this.rows,
    required this.onDone,
  });

  final bool open;
  final List<LibraryRow> rows;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => Presence(
    visible: open,
    openTime: Tokens.motionSlide,
    child: Builder(
      builder: (context) => SlideTransition(
        position: Presence.heldOf(context)!
            .drive(Tween(begin: const Offset(1, 0), end: Offset.zero)),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: Tokens.panelFill,
            border: Border(left: BorderSide(color: Tokens.panelEdge)),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                // its head's keys are level with the page's; a finger's are
                // taller than drawn, so there it starts a little over the top
                top: Tokens.space1 - TouchTarget.overhang,
                left: 0,
                right: 0,
                // a phone's keyboard would lie over a name being typed
                bottom: MediaQuery.viewInsetsOf(context).bottom,
                child: RepaintBoundary(
                  child: LibraryFilters(rows: rows, onDone: onDone),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
