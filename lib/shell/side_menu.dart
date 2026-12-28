import 'dart:math' show min;

import 'package:flutter/widgets.dart';

import '../components/back_guard.dart';
import '../components/cap_centered.dart';
import '../components/close_on_escape.dart';
import '../components/flat_key.dart';
import '../components/floating_panel.dart';
import '../components/group_heading.dart';
import '../components/open_layer.dart';
import '../components/page_dim.dart';
import '../components/presence.dart';
import '../components/pressable.dart';
import '../components/pulled_sheet.dart';
import '../components/safe_room.dart';
import '../components/touch_target.dart';
import '../components/word_icon.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'support_key.dart';

/// One row of the side menu; [line] under the name says how it stands now.
typedef SideMenuItem = ({
  String label,
  String? line,
  IconDef icon,
  VoidCallback onPressed,
});

/// The rows of the side menu that belong together, with [count] after their
/// name.
typedef SideMenuGroup = ({String name, int? count, List<SideMenuItem> items});

/// A phone's side menu over the dimmed page: Support, then [groups] for what
/// is opened now and then. It slides in from its room's left edge inside a
/// spring [Presence], and a finger can push it back out.
class SideMenu extends StatelessWidget {
  const SideMenu({
    super.key,
    required this.open,
    required this.onClose,
    required this.onSupport,
    required this.groups,
  });

  /// Off while it leaves.
  final bool open;
  final VoidCallback onClose;
  final VoidCallback onSupport;
  final List<SideMenuGroup> groups;

  @override
  Widget build(BuildContext context) => CloseOnEscape(
    onClose: onClose,
    child: BackGuard(
      on: open,
      onBack: onClose,
      child: OpenLayer(
        open: open,
        // it comes out from behind what stands beside it
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, room) => _build(
              context,
              min(
                room.maxWidth * Tokens.sideMenuShare,
                MediaQuery.textScalerOf(context).scale(Tokens.sideMenuWidth),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _build(BuildContext context, double width) {
    final shown = Presence.heldOf(context)!;
    final hold = Presence.holdOf(context)!;
    return GestureDetector(
      // Back and the dim do it for a screen reader
      excludeFromSemantics: true,
      onHorizontalDragUpdate: (drag) => hold.moveTo(
        (hold.shown + drag.primaryDelta! / width).clamp(0.0, 1.0),
      ),
      onHorizontalDragEnd: (drag) => _letGo(hold, drag.primaryVelocity!, width),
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
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Tokens.panelFill,
                      border: Border(
                        top: BorderSide(color: Tokens.panelEdge),
                        right: BorderSide(color: Tokens.panelEdge),
                      ),
                      boxShadow: dropShadow,
                    ),
                    child: _menu(SafeRoom.readBars(context).bottom),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _letGo(PresenceHold hold, double speed, double width) {
    if (!hold.isOpen || hold.shown >= 1) return;
    final closes = isLetGoToClose(pulled: 1 - hold.shown, speed: -speed);
    hold.letGo(speed: speed / width, back: !closes);
    if (closes) onClose();
  }

  Widget _menu(double foot) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      Tokens.space2,
      Tokens.space2,
      Tokens.space2,
      foot + Tokens.space4,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _support(),
        for (final (:name, :count, :items) in groups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space3,
              Tokens.space4,
              Tokens.space3,
              Tokens.space1,
            ),
            child: GroupHeading(name, count: count),
          ),
          for (final item in items) _row(item),
        ],
      ],
    ),
  );

  Widget _support() => Pressable(
    onPressed: onSupport,
    builder: (context, state) => FlatKey(
      words: true,
      face: true,
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      child: _held(
        height: TouchTarget.keyHeight,
        icon: const SizedBox.square(
          dimension: Tokens.iconSize,
          child: SupportHeart(),
        ),
        child: _words('Support Konsou', AppText.label(Tokens.ink, bold: true)),
      ),
    ),
  );

  Widget _row(SideMenuItem item) => Pressable(
    onPressed: item.onPressed,
    builder: (context, state) => FlatKey(
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      shrink: false,
      child: _held(
        height: item.line == null ? Tokens.touchTarget : Tokens.sideMenuRow,
        icon: WordIcon(item.icon, color: Tokens.inkSoft),
        child: item.line == null
            ? _words(item.label, AppText.label(Tokens.ink))
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.label, style: AppText.label(Tokens.ink).wrapped),
                  Text(
                    item.line!,
                    style: AppText.caption(Tokens.inkMuted).wrapped,
                  ),
                ],
              ),
      ),
    ),
  );

  // the icon under the menu key and the words under the Nekomimi, whatever
  // the row is. Taller than [height] when the words take two lines
  static Widget _held({
    required double height,
    required Widget icon,
    required Widget child,
  }) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: height),
    child: Row(
      children: [
        SizedBox(
          width: Tokens.touchKeyHeight,
          child: Center(child: icon),
        ),
        const SizedBox(width: Tokens.space2),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              0,
              Tokens.space1,
              Tokens.space3,
              Tokens.space1,
            ),
            child: child,
          ),
        ),
      ],
    ),
  );

  static Widget _words(String text, TextStyle style) => CapCentered(
    style: style.wrapped,
    child: Text(text, style: style.wrapped),
  );
}
