import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_popover.dart';
import '../../components/foot_sheet.dart';
import '../../components/hover_tip.dart';
import '../../components/labelled_key.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';
import 'sheet_dim.dart';

/// The Library's Display key, wearing the icon of the view that is on: it
/// opens [display] under it, as Shift V does, where the view is chosen too.
/// With no [display] it is off.
class LibraryDisplayKey extends StatelessWidget {
  const LibraryDisplayKey({super.key, required this.layout, this.display});

  final LibraryLayout layout;
  final WidgetBuilder? display;

  /// Whether Display is open. As a sheet it is drawn outside this key, so it
  /// cannot be found from the focus.
  static bool isOpen = false;

  @override
  Widget build(BuildContext context) {
    final display = this.display;
    final sheet = hasFootSheets(context);
    return AppPopover(
      // as the Sort key's
      key: ValueKey(sheet),
      ownLayer: sheet,
      scrollThrough: !sheet,
      backdrop: sheet ? buildSheetDim : null,
      onOpenChanged: (open, _) => LibraryDisplayKey.isOpen = open,
      gap: Tokens.space1,
      builder: (context, handle) => Consumer(
        builder: (context, ref, _) {
          void open() {
            if (sheet) return openAtFoot(context, handle);
            final box = context.findRenderObject()! as RenderBox;
            handle.openOver(box.localToGlobal(Offset.zero) & box.size);
          }

          ref.listen(libraryDisplayRequestProvider, (_, _) {
            if (display != null && !handle.isOpen) open();
          });
          // the page gives the filters room, and this key moves with it
          ref.listen(libraryFilterOpenProvider, (_, _) {
            if (handle.isOpen) handle.close();
          });
          if (display == null && handle.isOpen) {
            SchedulerBinding.instance.addPostFrameCallback(
              (_) => handle.close(),
            );
          }
          return _Face(
            layout: layout,
            open: handle.isOpen,
            onPressed: display == null ? null : open,
          );
        },
      ),
      popoverBuilder: (context, handle) =>
          display?.call(context) ?? const SizedBox.shrink(),
    );
  }
}

class _Face extends StatelessWidget {
  const _Face({
    required this.layout,
    required this.open,
    required this.onPressed,
  });

  final LibraryLayout layout;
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
        label: 'Display, ${layout.label} view',
        expanded: off ? null : open,
        onPressed: onPressed,
        builder: (context, state) => LabelledKey(
          bare: true,
          icon: switch (layout) {
            LibraryLayout.grid => AppIcons.grid,
            LibraryLayout.wide => AppIcons.wide,
            LibraryLayout.list => AppIcons.list,
          },
          label: 'Display',
          lit: !off && (state.hovered || state.focused),
          sunk: state.pressed,
          on: open,
          iconOnly: true,
        ),
      ),
    );
  }
}
