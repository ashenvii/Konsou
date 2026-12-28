import 'package:flutter/widgets.dart';

import '../components/flat_key.dart';
import '../components/focus_ring.dart';
import '../components/hover_tip.dart';
import '../components/icon_face.dart';
import '../components/pressable.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';

/// A page the rail opens: route, label and icon.
class RailDestination {
  const RailDestination(this.path, this.label, this.icon, {this.keys});

  final String path;
  final String label;
  final IconDef icon;

  /// Its shortcut, shown in the tip.
  final String? keys;
}

/// Route of the Library.
const libraryPath = '/';

/// Route of Watching.
const watchingPath = '/watching';

/// Route of Discover.
const discoverPath = '/discover';

/// Route of Schedule.
const schedulePath = '/schedule';

/// Route of Settings.
const settingsPath = '/settings';

/// The rail's pages, top to bottom.
const railDestinations = [
  RailDestination(libraryPath, 'Library', AppIcons.library, keys: 'Ctrl+1'),
  RailDestination(watchingPath, 'Watching', AppIcons.watching, keys: 'Ctrl+2'),
  RailDestination(discoverPath, 'Discover', AppIcons.discover, keys: 'Ctrl+3'),
];

/// Pages kept as routes but left off the rail until they are built (not in
/// the first release, DECISIONS "First release scope").
const hiddenDestinations = [
  RailDestination(schedulePath, 'Schedule', AppIcons.schedule),
];

/// Settings, at the foot of the rail.
const settingsDestination = RailDestination(
  settingsPath,
  'Settings',
  AppIcons.settings,
  keys: 'Ctrl+,',
);

/// The left rail of pages: an icon key each, its name in a tip on hover. The
/// page showing is the one that is on.
class AppRail extends StatelessWidget {
  const AppRail({super.key, required this.location, required this.onSelect});

  final String location;
  final ValueChanged<String> onSelect;

  bool _isActive(String path) =>
      path == libraryPath ? location == libraryPath : location.startsWith(path);

  Widget _item(RailDestination destination) => _RailItem(
    destination,
    active: _isActive(destination.path),
    onSelect: onSelect,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Tokens.space2),
    child: Column(
      children: [
        for (final destination in railDestinations) _item(destination),
        const Spacer(),
        _item(settingsDestination),
      ],
    ),
  );
}

class _RailItem extends StatelessWidget {
  const _RailItem(
    this.destination, {
    required this.active,
    required this.onSelect,
  });

  final RailDestination destination;
  final bool active;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space2),
      child: HoverTip(
        label: destination.label,
        keys: destination.keys,
        child: Semantics(
          label: destination.label,
          child: Pressable(
            onPressed: () => onSelect(destination.path),
            selected: active,
            ring: false,
            builder: (context, state) => SizedBox(
              width: Tokens.railWidth,
              height: Tokens.railItemSize,
              child: Center(
                child: FocusRing(
                  on: state.focused,
                  corners: Tokens.keyCorners,
                  child: FlatKey(
                    on: active,
                    lit: state.hovered || state.focused,
                    sunk: state.pressed,
                    child: IconFace(
                      destination.icon,
                      color: active
                          ? Tokens.onPop
                          : (state.hovered ? Tokens.ink : Tokens.inkSoft),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
