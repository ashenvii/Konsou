import 'package:flutter/widgets.dart';

import '../../components/count_badge.dart';
import '../../components/hover_tip.dart';
import '../../components/labelled_key.dart';
import '../../components/popover_placement.dart';
import '../../components/pressable.dart';
import '../../components/raised_key.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';

/// The Library's Filter key: shows or hides the filter bar, as Shift F does,
/// lit while the bar shows, with how many filters are on. A hover tip under
/// it names its shortcut. With [onClear], an X joined to it clears every
/// filter, for when the line of filters that are on has no room.
class LibraryFilterKey extends StatelessWidget {
  const LibraryFilterKey({
    super.key,
    required this.count,
    required this.open,
    required this.onPressed,
    this.onClear,
  });

  final int count;
  final bool open;
  final VoidCallback onPressed;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final onClear = this.onClear;
    final key = _key(joined: onClear != null);
    if (onClear == null) return key;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        key,
        const SizedBox(width: 1),
        Pressable(
          label: 'Clear all filters',
          onPressed: onClear,
          builder: (context, state) => RaisedKey(
            lit: state.hovered || state.focused,
            sunk: state.pressed,
            corners: Tokens.keyCorners.copyWith(
              topLeft: Radius.zero,
              bottomLeft: Radius.zero,
            ),
            child: SizedBox.square(
              dimension: Tokens.controlHeight,
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: Tokens.iconSize,
                  color: state.hovered ? Tokens.ink : Tokens.inkSoft,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _key({required bool joined}) {
    return HoverTip(
      label: 'Filter',
      keys: 'Shift+F',
      place: placePopover,
      child: Pressable(
        label: count == 0 ? 'Filter' : 'Filter, $count on',
        expanded: open,
        onPressed: onPressed,
        builder: (context, state) => LabelledKey(
          icon: AppIcons.sliders,
          label: 'Filter',
          lit: open || state.hovered || state.focused,
          sunk: state.pressed,
          corners: joined
              ? Tokens.keyCorners.copyWith(
                  topRight: Radius.zero,
                  bottomRight: Radius.zero,
                )
              : Tokens.keyCorners,
          trailing: count > 0 ? CountBadge(count) : null,
        ),
      ),
    );
  }
}
