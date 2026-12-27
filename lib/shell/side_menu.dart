import 'dart:math' show min;

import 'package:flutter/widgets.dart';

import '../components/back_guard.dart';
import '../components/cap_centered.dart';
import '../components/close_on_escape.dart';
import '../components/flat_key.dart';
import '../components/hairline.dart';
import '../components/open_layer.dart';
import '../components/page_dim.dart';
import '../components/presence.dart';
import '../components/pressable.dart';
import '../components/safe_room.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'nekomimi_logo.dart';
import 'support_key.dart';
import 'window_config.dart';

/// One row of the side menu.
typedef SideMenuItem = ({String label, IconDef icon, VoidCallback onPressed});

/// A phone's side menu over the dimmed page: whose list it is with [count]
/// under the name, Support, then [items] for what is opened now and then. It
/// slides in from the left inside a spring [Presence].
class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.open,
    required this.onClose,
    required this.scene,
    required this.count,
    required this.onSupport,
    required this.items,
  });

  /// Off while it leaves.
  final bool open;
  final VoidCallback onClose;
  final Widget scene;
  final String count;
  final VoidCallback onSupport;
  final List<SideMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final shown = Presence.heldOf(context)!;
    final bars = SafeRoom.readBars(context);
    final width =
        bars.left +
        min(
          MediaQuery.sizeOf(context).width * Tokens.sideMenuShare,
          MediaQuery.textScalerOf(context).scale(Tokens.sideMenuWidth),
        );
    return CloseOnEscape(
      onClose: onClose,
      child: BackGuard(
        on: open,
        onBack: onClose,
        child: OpenLayer(
          open: open,
          child: Stack(
            children: [
              Positioned.fill(
                child: FadeTransition(
                  opacity: shown,
                  alwaysIncludeSemantics: true,
                  child: Semantics(
                    button: true,
                    label: 'Close menu',
                    child: PageDim(onClose: onClose, blocksSemantics: true),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(-1, 0),
                    end: Offset.zero,
                  ).animate(shown),
                  child: RepaintBoundary(
                    child: Semantics(
                      container: true,
                      scopesRoute: true,
                      namesRoute: true,
                      explicitChildNodes: true,
                      label: 'Menu',
                      child: ColoredBox(
                        color: Tokens.ground,
                        child: _menu(bars),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menu(EdgeInsets bars) => SingleChildScrollView(
    padding: EdgeInsets.only(bottom: bars.bottom + Tokens.space4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: bars.top + Tokens.sceneMenuHeight,
          ),
          child: Stack(
            alignment: Alignment.bottomLeft,
            children: [
              Positioned.fill(child: scene),
              Positioned(
                left: bars.left + Tokens.space4,
                bottom: 0,
                width: Tokens.sideMenuMark,
                height: Tokens.sceneMenuHeight,
                child: const NekomimiLogo(size: Tokens.sideMenuMark),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  bars.left + Tokens.space4,
                  bars.top + Tokens.space2,
                  Tokens.space4,
                  Tokens.space4,
                ),
                child: _name(),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            bars.left + Tokens.space4,
            Tokens.space4,
            Tokens.space4,
            Tokens.space2,
          ),
          child: _support(),
        ),
        for (final (index, item) in items.indexed) ...[
          if (index > 0)
            Padding(
              padding: EdgeInsets.only(
                left: bars.left + Tokens.space4,
                right: Tokens.space4,
              ),
              child: const Hairline(),
            ),
          _row(item, bars.left),
        ],
      ],
    ),
  );

  Widget _name() => Row(
    children: [
      // his place; he hangs on the picture's foot under it
      const SizedBox(width: Tokens.sideMenuMark + Tokens.space3),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(WindowConfig.title, style: AppText.heading),
            const SizedBox(height: Tokens.space2),
            Text(count, style: AppText.caption(Tokens.inkSoft).wrapped),
          ],
        ),
      ),
    ],
  );

  Widget _support() => Pressable(
    onPressed: onSupport,
    builder: (context, state) => FlatKey(
      words: true,
      face: true,
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      child: _held(
        left: Tokens.space2,
        right: Tokens.space2,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox.square(
              dimension: Tokens.iconSize,
              child: SupportHeart(),
            ),
            const SizedBox(width: Tokens.space2),
            Flexible(
              child: _words(
                'Support Konsou',
                AppText.label(Tokens.ink, bold: true),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _row(SideMenuItem item, double left) => Pressable(
    onPressed: item.onPressed,
    builder: (context, state) => FlatKey(
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      shrink: false,
      corners: BorderRadius.zero,
      child: _held(
        left: left + Tokens.space4,
        right: Tokens.space4,
        child: Row(
          children: [
            AppIcon(item.icon, size: Tokens.iconSize, color: Tokens.inkSoft),
            const SizedBox(width: Tokens.space4),
            Expanded(child: _words(item.label, AppText.label(Tokens.ink))),
          ],
        ),
      ),
    ),
  );

  // a row's height, or more for words that take two lines at a large size
  static Widget _held({
    required double left,
    required double right,
    required Widget child,
  }) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: Tokens.sideMenuRow),
    child: Padding(
      padding: EdgeInsets.fromLTRB(left, Tokens.space2, right, Tokens.space2),
      child: child,
    ),
  );

  static Widget _words(String text, TextStyle style) => CapCentered(
    style: style,
    child: Text(text, style: style.wrapped),
  );
}
