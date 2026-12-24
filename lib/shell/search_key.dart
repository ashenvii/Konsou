import 'package:flutter/widgets.dart';

import '../components/flat_key.dart';
import '../components/floating_panel.dart' show dropShadow;
import '../components/nekomimi_peek.dart';
import '../components/pressable.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';

/// A phone's search key, always by the thumb: white, floating over the page,
/// with the Nekomimi looking over it until it is pressed.
class SearchKey extends StatelessWidget {
  const SearchKey({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Search',
    onPressed: onPressed,
    corners: Tokens.searchKeyCorners,
    builder: (context, state) => NekomimiPeek(
      up: !state.pressed,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Tokens.ink,
          borderRadius: Tokens.searchKeyCorners,
          boxShadow: dropShadow,
        ),
        child: FlatKey(
          tint: Tokens.ground,
          corners: Tokens.searchKeyCorners,
          lit: state.hovered,
          sunk: state.pressed,
          child: const SizedBox.square(
            dimension: Tokens.searchKeySize,
            child: Center(
              child: AppIcon(
                AppIcons.search,
                size: Tokens.iconSize,
                color: Tokens.ground,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
