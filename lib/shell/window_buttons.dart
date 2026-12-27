import 'package:flutter/widgets.dart';

import '../components/pressable.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import 'bar_key.dart';

/// The window buttons' glyphs.
enum WindowGlyph { minimize, maximize, restore, close }

/// One of the three window buttons, drawn like every other app button: a
/// flat key with an icon from the library. The slot keeps the size Windows
/// is told about, so snap layouts still line up. Close fills red on hover.
/// Built on [Pressable], so the keyboard reaches it and it has a spoken name.
class WindowButton extends StatelessWidget {
  const WindowButton({
    super.key,
    required this.glyph,
    required this.onPressed,
    this.hovered = false,
    this.pressed = false,
  });

  final WindowGlyph glyph;
  final VoidCallback onPressed;

  // the maximize button's pointer belongs to Windows, which reports it here
  final bool hovered;
  final bool pressed;

  String get _label => switch (glyph) {
    WindowGlyph.minimize => 'Minimize',
    WindowGlyph.maximize => 'Maximize',
    WindowGlyph.restore => 'Restore',
    WindowGlyph.close => 'Close',
  };

  IconDef get _icon => switch (glyph) {
    WindowGlyph.minimize => AppIcons.minimize,
    WindowGlyph.maximize => AppIcons.maximize,
    WindowGlyph.restore => AppIcons.restore,
    WindowGlyph.close => AppIcons.close,
  };

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _label,
      child: Pressable(
        onPressed: onPressed,
        ring: false,
        cursor: SystemMouseCursors.basic,
        builder: (context, state) {
          final held = state.pressed || pressed;
          final over = state.hovered || hovered;
          final close = glyph == WindowGlyph.close;
          final color = !over && !held
              ? Tokens.inkMuted
              : close
              ? Tokens.onPop
              : Tokens.ink;
          return BarKey(
            lit: over && !held,
            sunk: held,
            focused: state.focused,
            tint: close ? Tokens.closeFill : Tokens.ink,
            litAlpha: close ? 1 : Tokens.flatHoverAlpha,
            sunkAlpha: close ? 0.8 : Tokens.flatPressAlpha,
            child: AppIcon(_icon, size: Tokens.iconSize, color: color),
          );
        },
      ),
    );
  }
}
