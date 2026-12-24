import 'package:flutter/widgets.dart';

import '../components/cap_centered_text.dart';
import '../components/flat_key.dart';
import '../components/pressable.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'app_rail.dart';

/// The pages in a phone's bar. Watching is left out for now (owner,
/// 2026-12-24).
const phoneDestinations = [
  RailDestination(libraryPath, 'Library', AppIcons.library),
  RailDestination(discoverPath, 'Discover', AppIcons.discover),
];

/// A phone's keys to its pages, each an icon on a face over its name, the
/// page showing garnet: side by side in the bar, or [down] the rail.
class PhoneNav extends StatelessWidget {
  const PhoneNav({
    super.key,
    required this.location,
    required this.onSelect,
    this.down = false,
  });

  final String location;
  final ValueChanged<String> onSelect;
  final bool down;

  @override
  // the bar keeps its height, so its captions grow only a little with the
  // phone's text size, as a phone's own bars do
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: _mostTextScale,
    child: Flex(
      direction: down ? Axis.vertical : Axis.horizontal,
      mainAxisSize: down ? MainAxisSize.min : MainAxisSize.max,
      children: [
        for (final destination in phoneDestinations)
          if (down) _key(destination) else Expanded(child: _key(destination)),
      ],
    ),
  );

  static const _mostTextScale = 1.3;

  Widget _key(RailDestination destination) {
    final on = destination.path == location;
    return Pressable(
      selected: on,
      onPressed: () => onSelect(destination.path),
      builder: (context, state) => SizedBox(
        width: down ? Tokens.phoneRailWidth : double.infinity,
        height: Tokens.phoneNavHeight,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: Tokens.phoneNavFaceWidth,
              height: Tokens.phoneNavFaceHeight,
              child: FlatKey(
                on: on,
                lit: state.hovered || state.focused,
                sunk: state.pressed,
                child: Center(
                  child: AppIcon(
                    destination.icon,
                    size: Tokens.iconSize,
                    color: on ? Tokens.onPop : Tokens.inkSoft,
                  ),
                ),
              ),
            ),
            const SizedBox(height: Tokens.space2),
            CapCenteredText(
              destination.label,
              style: AppText.caption(
                on ? Tokens.ink : Tokens.inkSoft,
                bold: on,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
