import 'package:flutter/widgets.dart';

import '../components/heading_ground.dart';
import '../components/icon_square_button.dart';
import '../components/phone_window.dart';
import '../components/presence.dart';
import '../components/safe_room.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';
import 'phone_brand.dart';
import 'phone_nav.dart';
import 'shell_scene.dart';

/// Builds the side menu, told whether it is [open] and how to [close] it.
typedef SideMenuBuilder = Widget Function({
  required bool open,
  required VoidCallback close,
});

/// A page of the phone's bar in its frame. Upright the heading stands over it
/// and the bar under it; on its side the bar is a rail and the page's own top
/// row carries the heading ([HeadingGround]). The menu key opens the side menu
/// under the heading or beside the rail, so the key itself stays in sight and
/// closes it too. The system bars stay free and take the frame's
/// colour.
class PhonePage extends StatefulWidget {
  const PhonePage({
    super.key,
    required this.location,
    required this.onSelect,
    required this.menu,
    required this.child,
    this.look = const SceneLook(),
    this.wordmark,
    this.cloud,
  });

  final String location;
  final ValueChanged<String> onSelect;

  final SideMenuBuilder menu;
  final Widget child;

  /// How the picture behind the heading looks.
  final SceneLook look;
  final Widget? wordmark;
  final Widget? cloud;

  @override
  State<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends State<PhonePage> {
  var _menuOpen = false;

  void _showMenu({required bool open}) => setState(() => _menuOpen = open);

  Widget _menuKey() => IconSquareButton(
    icon: AppIcons.menu,
    label: 'Menu',
    // a key like any other while what it opened is there to close
    flat: !_menuOpen,
    onPressed: () => _showMenu(open: !_menuOpen),
  );

  @override
  Widget build(BuildContext context) {
    final upright = isUpright(context);
    final bars = MediaQuery.paddingOf(context);
    final brand = PhoneBrand(wordmark: widget.wordmark, cloud: widget.cloud);
    final nav = PhoneNav(
      location: widget.location,
      onSelect: widget.onSelect,
      down: !upright,
    );
    final top = upright ? Tokens.phoneHeadingHeight : 0.0;
    final foot = upright ? Tokens.phoneBarHeight : 0.0;
    final left = upright ? 0.0 : Tokens.phoneRailWidth;
    return Stack(
      children: [
        Positioned.fill(child: ColoredBox(color: Tokens.ground)),
        // under the heading or down the rail, and out to the screen's edges
        if (upright) ...[
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: bars.top + top,
            child: PhoneScene(look: widget.look),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: bars.bottom + foot,
            child: ColoredBox(color: Tokens.railFill),
          ),
        ] else ...[
          // the clock's line and the strip at the far side
          Positioned.fill(child: ColoredBox(color: Tokens.railFill)),
          Positioned(
            left: bars.left + left,
            right: bars.right,
            top: bars.top,
            bottom: bars.bottom,
            child: ColoredBox(color: Tokens.ground),
          ),
        ],
        Positioned.fill(
          child: SafeRoom(
            child: Stack(
              children: [
                // one place in the tree whichever way the phone is held, so
                // turning it keeps the page
                Positioned.fill(
                  key: const ValueKey('page'),
                  left: left,
                  top: top,
                  bottom: foot,
                  child: _heading(upright, brand),
                ),
                if (upright) ...[
                  Positioned(
                    left: Tokens.space1,
                    right: 0,
                    top: 0,
                    height: top,
                    child: Row(
                      children: [
                        _menuKey(),
                        const SizedBox(width: Tokens.space1),
                        brand,
                      ],
                    ),
                  ),
                  Positioned(
                    left: Tokens.space2,
                    right: Tokens.space2,
                    bottom: 0,
                    height: foot,
                    child: Center(child: nav),
                  ),
                ] else
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    width: left,
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          // level with the heading beside it
                          SizedBox(
                            height: Tokens.phoneSideHeading,
                            child: Center(child: _menuKey()),
                          ),
                          const SizedBox(height: Tokens.space2),
                          nav,
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          left: upright ? 0 : bars.left + left,
          top: bars.top + top,
          child: Presence(
            visible: _menuOpen,
            spring: true,
            slides: true,
            child: widget.menu(
              open: _menuOpen,
              close: () => _showMenu(open: false),
            ),
          ),
        ),
      ],
    );
  }

  Widget _heading(bool upright, Widget brand) => HeadingGround(
    brand: upright ? null : brand,
    ground: PhoneScene(
      look: widget.look,
      house: false,
      branch: Tokens.sceneSideBranchLeft,
    ),
    child: widget.child,
  );
}
