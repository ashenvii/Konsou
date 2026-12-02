import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/flat_key.dart';
import '../../components/hover_tip.dart';
import '../../components/popover_placement.dart';
import '../../components/menu_chevron.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';

String _layoutName(LibraryLayout layout) => switch (layout) {
  LibraryLayout.grid => 'Grid',
  LibraryLayout.list => 'List',
};

/// The Library's split view key: an icon key showing the layout, which
/// switches grid and list on a tap, joined to a Display key that opens
/// [display] under it, as Shift V does. With no [display] the Display key is
/// off. Display and the filter bar are never open together: opening one
/// closes the other.
class LibraryViewKey extends StatelessWidget {
  const LibraryViewKey({
    super.key,
    required this.layout,
    required this.onLayout,
    this.display,
  });

  final LibraryLayout layout;
  final ValueChanged<LibraryLayout> onLayout;
  final WidgetBuilder? display;

  // a click anywhere else closes Display, but a tap on the layout key
  // switches the layout and leaves it open
  Widget _layoutKey() => TapRegion(
    groupId: LibraryViewKey,
    child: _LayoutKey(
      layout: layout,
      onPressed: () => onLayout(
        LibraryLayout.values[(layout.index + 1) % LibraryLayout.values.length],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final display = this.display;
    return AppPopover(
      gap: Tokens.space1,
      tapGroup: LibraryViewKey,
      builder: (context, handle) => Consumer(
        builder: (context, ref, _) {
          void open() {
            ref.read(libraryFilterBarOpenProvider.notifier).close();
            final box = context.findRenderObject()! as RenderBox;
            handle.openOver(box.localToGlobal(Offset.zero) & box.size);
          }

          ref.listen(libraryDisplayRequestProvider, (_, _) {
            if (display != null && !handle.isOpen) open();
          });
          ref.listen(libraryFilterBarOpenProvider, (_, filtersOpen) {
            if (filtersOpen) handle.close();
          });
          if (display == null && handle.isOpen) {
            SchedulerBinding.instance.addPostFrameCallback(
              (_) => handle.close(),
            );
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _layoutKey(),
              const SizedBox(width: Tokens.space1),
              _DisplayKey(
                open: handle.isOpen,
                onPressed: display == null ? null : open,
              ),
            ],
          );
        },
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) => Focus(
        autofocus: true,
        child: display?.call(context) ?? const SizedBox.shrink(),
      ),
    );
  }
}

class _LayoutKey extends StatelessWidget {
  const _LayoutKey({required this.layout, required this.onPressed});

  final LibraryLayout layout;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: '${_layoutName(layout)} view, tap to switch',
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: SizedBox.square(
          dimension: Tokens.controlHeight,
          child: Center(
            child: AppIcon(
              layout == LibraryLayout.grid ? AppIcons.grid : AppIcons.list,
              size: Tokens.iconSize,
              color: state.hovered ? Tokens.ink : Tokens.inkSoft,
            ),
          ),
        ),
      ),
    );
  }
}

class _DisplayKey extends StatelessWidget {
  const _DisplayKey({required this.open, required this.onPressed});

  final bool open;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final off = onPressed == null;
    return HoverTip(
      label: 'Display',
      keys: 'Shift+V',
      place: placePopover,
      child: Pressable(
        label: 'Display',
        expanded: off ? null : open,
        onPressed: onPressed,
        builder: (context, state) => FlatKey(
          lit: !off && (state.hovered || state.focused),
          sunk: state.pressed,
          child: Container(
            height: Tokens.controlHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CapCenteredText(
                  'Display',
                  style: AppText.label(
                    off
                        ? Tokens.inkMuted
                        : (state.hovered || open ? Tokens.ink : Tokens.inkSoft),
                  ),
                ),

                MenuChevron(
                  color: off ? Tokens.inkMuted : Tokens.pop,
                  open: open,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
