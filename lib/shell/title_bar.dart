import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../components/pressable.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import 'bar_key.dart';
import 'maximize_button_link.dart';
import 'quick_search_field.dart';
import 'window_buttons.dart';
import 'window_config.dart';

/// The window's title bar: the mascot and wordmark, Quick search in the
/// middle, then Support and the window buttons.
class TitleBar extends StatelessWidget {
  const TitleBar({
    super.key,
    required this.maximized,
    required this.maximizeButton,
    required this.onMinimize,
    required this.onToggleMaximize,
    required this.onClose,
    this.onSupport,
    this.search,
    this.wordmark,
  });

  final Widget? wordmark;
  final bool maximized;
  final MaximizeButtonState maximizeButton;
  final VoidCallback onMinimize;
  final VoidCallback onToggleMaximize;
  final VoidCallback onClose;
  final Future<void> Function()? onSupport;

  /// The search field in the middle; the closed one when null.
  final Widget? search;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Tokens.barHeight,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: DragToMoveArea(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onDoubleTap: onToggleMaximize,
                    // the window's own menu, as on any title bar
                    onSecondaryTapUp: (_) => windowManager.popUpWindowMenu(),
                    child: Row(
                      children: [
                        // the mascot sits over the rail icons, the wordmark at the rail edge
                        const SizedBox(
                          width: Tokens.railWidth,
                          child: Center(
                            child: AppIcon(
                              AppIcons.nekomimi,
                              size: Tokens.iconSize,
                              color: Tokens.live,
                              lineColor: Tokens.ground,
                            ),
                          ),
                        ),
                        // the capitals sit 2.5 px above the line's middle; the
                        // padding brings their middle to the mascot's
                        Padding(
                          padding: const EdgeInsets.only(
                            top: Tokens.wordmarkDrop,
                          ),
                          child:
                              wordmark ??
                              Text(WindowConfig.title, style: AppText.heading),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _BarIcon(
                icon: AppIcons.heart,
                label: 'Support',
                color: Tokens.red,
                hoverColor: Tokens.red,
                onPressed: onSupport == null ? null : () => onSupport!(),
              ),
              WindowButton(glyph: WindowGlyph.minimize, onPressed: onMinimize),
              WindowButton(
                glyph: maximized ? WindowGlyph.restore : WindowGlyph.maximize,
                onPressed: onToggleMaximize,
                hovered: maximizeButton != MaximizeButtonState.none,
                pressed: maximizeButton == MaximizeButtonState.pressed,
              ),
              WindowButton(glyph: WindowGlyph.close, onPressed: onClose),
            ],
          ),
          // on top of the drag area, on the window's centre
          Center(child: search ?? const QuickSearchField()),
        ],
      ),
    );
  }
}

/// A square icon key in the bar, the same size as the window buttons.
class _BarIcon extends StatelessWidget {
  const _BarIcon({
    required this.icon,
    required this.label,
    required this.color,
    required this.hoverColor,
    this.onPressed,
  });

  final IconDef icon;
  final String label;
  final Color color;
  final Color hoverColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onPressed: onPressed ?? () {},
      builder: (context, state) => BarKey(
        icon: icon,
        color: color,
        lit: state.hovered,
        sunk: state.pressed,
        tint: hoverColor,
        litAlpha: 0.14,
        sunkAlpha: 0.22,
      ),
    );
  }
}
