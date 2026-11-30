import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/hover_tip.dart';
import '../../components/popover_placement.dart';
import '../../components/menu_chevron.dart';
import '../../components/pressable.dart';
import '../../components/raised_key.dart';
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
/// off.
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

  Widget _layoutKey() => _LayoutKey(
    layout: layout,
    onPressed: () => onLayout(
      LibraryLayout.values[(layout.index + 1) % LibraryLayout.values.length],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final display = this.display;
    return AppPopover(
      gap: Tokens.space1,
      // a click anywhere closes Display, but the layout key stays live over
      // the page, so a tap on it switches the layout while Display is open
      backdrop: (context, handle, lift) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: handle.close,
              onSecondaryTap: handle.close,
            ),
          ),
          Positioned.fromRect(rect: lift, child: _layoutKey()),
        ],
      ),
      builder: (context, handle) => Consumer(
        builder: (context, ref, _) {
          void open() {
            final box = context.findRenderObject()! as RenderBox;
            final whole = box.localToGlobal(Offset.zero) & box.size;
            handle.openOver(
              whole,
              lift: whole.topLeft & Size(Tokens.controlHeight, whole.height),
            );
          }

          ref.listen(libraryDisplayRequestProvider, (_, _) {
            if (display != null && !handle.isOpen) open();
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
              const SizedBox(width: 1),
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
      builder: (context, state) => RaisedKey(
        lit: state.hovered,
        sunk: state.pressed,
        corners: Tokens.keyCorners.copyWith(
          topRight: Radius.zero,
          bottomRight: Radius.zero,
        ),
        child: SizedBox.square(
          dimension: Tokens.controlHeight,
          child: Center(
            child: AppIcon(
              layout == LibraryLayout.grid ? AppIcons.grid : AppIcons.list,
              size: Tokens.iconSize,
              color: Tokens.ink,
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
        builder: (context, state) => RaisedKey(
          lit: !off && (state.hovered || state.focused || open),
          sunk: state.pressed,
          corners: Tokens.keyCorners.copyWith(
            topLeft: Radius.zero,
            bottomLeft: Radius.zero,
          ),
          child: Container(
            height: Tokens.controlHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CapCenteredText(
                  'Display',
                  style: AppText.label(off ? Tokens.inkMuted : Tokens.ink),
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
