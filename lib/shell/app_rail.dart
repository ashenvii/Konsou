import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../components/flat_key.dart';
import '../components/hover_tip.dart';
import '../components/motion.dart';
import '../components/pressable.dart';
import '../components/spring_to.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';

/// A page the rail opens: route, label and icon.
class RailDestination {
  const RailDestination(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconDef icon;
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
  RailDestination(libraryPath, 'Library', AppIcons.library),
  RailDestination(watchingPath, 'Watching', AppIcons.watching),
];

/// Pages kept as routes but left off the rail until they are built (not in
/// the first release, DECISIONS "First release scope").
const hiddenDestinations = [
  RailDestination(discoverPath, 'Discover', AppIcons.discover),
  RailDestination(schedulePath, 'Schedule', AppIcons.schedule),
];

/// Settings, at the foot of the rail.
const settingsDestination = RailDestination(
  settingsPath,
  'Settings',
  AppIcons.settings,
);

/// The left rail of pages: a flat icon key each, its name in a tip on hover.
/// The lit edge on the window side is one mark that glides to the page showing
/// on the app spring (owner, 2026-12-10, G2 of the shell scratch page).
class AppRail extends StatefulWidget {
  const AppRail({super.key, required this.location, required this.onSelect});

  final String location;
  final ValueChanged<String> onSelect;

  @override
  State<AppRail> createState() => _AppRailState();
}

class _AppRailState extends State<AppRail> {
  static const _pitch = Tokens.railItemSize + Tokens.space2;

  // the place of the last page that was showing, where the mark rests while
  // none of the rail's pages is
  int _resting = 0;

  bool _isActive(String path) => path == libraryPath
      ? widget.location == libraryPath
      : widget.location.startsWith(path);

  /// Top of the key in slot [slot]: the pages from the top, Settings last at
  /// the foot of the [height] tall rail.
  double _keyTop(int slot, double height) => slot == railDestinations.length
      ? height - Tokens.space2 - _pitch
      : Tokens.space2 + slot * _pitch;

  @override
  Widget build(BuildContext context) {
    final places = [...railDestinations, settingsDestination];
    final showing = places.indexWhere((place) => _isActive(place.path));
    if (showing >= 0) _resting = showing;
    return LayoutBuilder(
      builder: (context, constraints) => Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: Tokens.space2),
            child: Column(
              children: [
                for (final destination in railDestinations)
                  _RailItem(
                    destination,
                    active: _isActive(destination.path),
                    onSelect: widget.onSelect,
                  ),
                const Spacer(),
                _RailItem(
                  settingsDestination,
                  active: _isActive(settingsDestination.path),
                  onSelect: widget.onSelect,
                ),
              ],
            ),
          ),
          // the lit edge on the window side, glowing a little
          SpringTo(
            value: _keyTop(_resting, constraints.maxHeight) + Tokens.space1,
            builder: (context, top, child) =>
                Positioned(right: 0, top: top, child: child!),
            child: AnimatedOpacity(
              opacity: showing >= 0 ? 1 : 0,
              duration: chooseMotionDuration(context, Tokens.motionOpen),
              child: const SizedBox(
                width: Tokens.litEdge,
                height: Tokens.railItemSize - 2 * Tokens.space1,
                child: DecoratedBox(
                  key: Key('rail-lit-edge'),
                  decoration: BoxDecoration(
                    color: Tokens.pop,
                    boxShadow: [
                      BoxShadow(color: Tokens.pop, blurRadius: Tokens.lampGlow),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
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
        child: Semantics(
          label: destination.label,
          child: Pressable(
            onPressed: () => onSelect(destination.path),
            selected: active,
            builder: (context, state) => SizedBox(
              width: Tokens.railWidth,
              height: Tokens.railItemSize,
              child: Center(
                child: FlatKey(
                  lit: state.hovered || state.focused,
                  sunk: state.pressed,
                  child: SizedBox.square(
                    dimension: Tokens.controlHeight,
                    child: Center(
                      child: active
                          ? _LitIcon(destination.icon)
                          : AppIcon(
                              destination.icon,
                              size: Tokens.iconSize,
                              color: state.hovered
                                  ? Tokens.ink
                                  : Tokens.inkSoft,
                            ),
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

/// The current page's icon: pop, over a soft blurred copy of itself, the way a
/// lit key glows. One small blur, only ever on one icon, drawn once and kept
/// while the rest of the rail repaints for hover.
class _LitIcon extends StatelessWidget {
  const _LitIcon(this.icon);

  final IconDef icon;

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        RepaintBoundary(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: Tokens.ledGlow / 2,
              sigmaY: Tokens.ledGlow / 2,
            ),
            child: AppIcon(
              icon,
              size: Tokens.iconSize,
              color: Tokens.pop.withValues(alpha: 0.4),
            ),
          ),
        ),
        AppIcon(icon, size: Tokens.iconSize, color: Tokens.pop),
      ],
    );
  }
}
