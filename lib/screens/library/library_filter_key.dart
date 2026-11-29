import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/count_badge.dart';
import '../../components/key_cap.dart';
import '../../components/pressable.dart';
import '../../components/raised_key.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';

/// The Library's Filter key: shows or hides the filter bar, as Shift F does,
/// lit while the bar shows, with how many filters are on.
class LibraryFilterKey extends StatelessWidget {
  const LibraryFilterKey({
    super.key,
    required this.count,
    required this.open,
    required this.onPressed,
  });

  final int count;
  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: count == 0 ? 'Filter' : 'Filter, $count on',
      expanded: open,
      onPressed: onPressed,
      builder: (context, state) => RaisedKey(
        lit: open || state.hovered || state.focused,
        sunk: state.pressed,
        child: Container(
          height: Tokens.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.sliders,
                size: Tokens.iconSize,
                color: Tokens.ink,
              ),
              const SizedBox(width: Tokens.space2),
              CapCenteredText('Filter', style: AppText.label(Tokens.ink)),
              if (count > 0) ...[
                const SizedBox(width: Tokens.space2),
                CountBadge(count),
              ],
              const SizedBox(width: Tokens.space2),
              const KeyCaps('Shift+F'),
            ],
          ),
        ),
      ),
    );
  }
}
