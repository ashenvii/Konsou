import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_popover.dart';
import '../../components/key_count.dart';
import '../../components/hover_tip.dart';
import '../../components/page_dim.dart';
import '../../components/panel_frame.dart';
import '../../components/presence.dart';
import '../../components/labelled_key.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/library_row.dart';
import 'library_filters.dart';

/// The Library's Filter key, an icon alone with how many filters are on: it
/// opens the filters beside the page, as Shift F does, and lights while they
/// are open. In a narrow window they are a sheet up from the foot. A hover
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
  bool? _sheet;

  // a window drawn past the width where the two swap closes the one open
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final sheet = hasFilterSheet(context);
    if (_sheet != null && _sheet != sheet) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(libraryFilterOpenProvider.notifier).close();
      });
    }
    _sheet = sheet;
  }

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    final shown = ref.read(libraryFilterOpenProvider.notifier);
    return AppPopover(
      // its own layer, as the quick panel's, so the sheet's dim can take the
      // page out of a screen reader's tree
      ownLayer: true,
      place: placeAtFoot,
      scrollThrough: false,
      // the sheet dims the page, as the quick panel's does
      backdrop: (context, handle, _) => FadeTransition(
        opacity: Presence.heldOf(context)!,
        child: PageDim(onClose: handle.close, blocksSemantics: true),
      ),
      onOpenChanged: (open, _) => open ? shown.show() : shown.close(),
      builder: (context, handle) => Consumer(
        builder: (context, ref, _) {
          // the key, Shift F and Escape all ask through the provider
          ref.listen(libraryFilterOpenProvider, (_, want) {
            if (!want) {
              if (handle.isOpen) handle.close();
            } else if (rows == null) {
              // nothing to filter while loading
              shown.close();
            } else if (hasFilterSheet(context) && !handle.isOpen) {
              final window = MediaQuery.sizeOf(context);
              handle.openOver(Rect.fromLTWH(0, window.height, window.width, 0));
            }
          });
          return _Face(
            count: ref.watch(libraryFilterChoiceProvider).count,
            open: ref.watch(libraryFilterOpenProvider),
            onPressed: shown.toggle,
          );
        },
      ),
      popoverBuilder: (context, handle) => PanelFrame(
        sheet: true,
        maxHeight: MediaQuery.sizeOf(context).height - Tokens.barHeight,
        liftForKeyboard: true,
        child: LibraryFilters(
          rows: rows ?? const [],
          sheet: true,
          onDone: handle.close,
        ),
      ),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.count,
    required this.open,
    required this.onPressed,
  });

  /// How many filters are on.
  final int count;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HoverTip(
    label: 'Filter',
    keys: 'Shift+F',
    place: placePopover,
    child: Pressable(
      label: count == 0 ? 'Filter' : 'Filter, $count on',
      expanded: open,
      onPressed: onPressed,
      builder: (context, state) => LabelledKey(
        bare: true,
        icon: AppIcons.sliders,
        label: 'Filter',
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        on: open,
        iconOnly: true,
        trailing: count > 0 ? KeyCount(count, onAccent: open) : null,
      ),
    ),
  );
}
