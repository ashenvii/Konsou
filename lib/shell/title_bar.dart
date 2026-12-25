import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../components/measure_text.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'maximize_button_link.dart';
import 'quick_search_field.dart';
import 'support_key.dart';
import 'window_buttons.dart';
import 'window_config.dart';

/// The window's title bar: the mascot, wordmark and sync cloud, Quick search in the
/// middle, then Support and the window buttons.
class TitleBar extends StatelessWidget {
  const TitleBar({
    super.key,
    required this.maximized,
    required this.maximizeButton,
    required this.onMinimize,
    required this.onToggleMaximize,
    required this.onClose,
    required this.onSupport,
    this.fullScreen = false,
    this.search,
    this.wordmark,
    this.cloud,
  });

  final Widget? wordmark;

  /// The sync cloud beside the wordmark.
  final Widget? cloud;
  final bool maximized;
  final bool fullScreen;
  final MaximizeButtonState maximizeButton;
  final VoidCallback onMinimize;
  final VoidCallback onToggleMaximize;
  final VoidCallback onClose;
  final VoidCallback onSupport;

  /// The search field in the middle; the closed one when null.
  final Widget? search;

  @override
  Widget build(BuildContext context) {
    // the wordmark's own place whatever it says, so the cloud never moves
    final wordWidth = measureText(
      WindowConfig.title,
      AppText.heading,
      textScaler: MediaQuery.textScalerOf(context),
    ).width;
    return SizedBox(
      height: Tokens.barHeight,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DragToMoveArea(
                        child: GestureDetector(
                          // the window's own title bar does this for a
                          // screen reader
                          excludeFromSemantics: true,
                          behavior: HitTestBehavior.opaque,
                          onDoubleTap: onToggleMaximize,
                          // the window's own menu, as on any title bar. Its Move
                          // would take a full screen window off the screen
                          onSecondaryTapUp: fullScreen
                              ? null
                              : (_) => windowManager.popUpWindowMenu(),
                          // over the rail icons; the wordmark is at the rail edge
                          child: const Align(
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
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
                          ),
                        ),
                      ),
                    ),
                    // over the drag area, not in it: a click there waits to
                    // see if a second one follows
                    Positioned(
                      left: Tokens.railWidth,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        widthFactor: 1,
                        // the capitals sit 2.5 px above the line's middle; the
                        // padding brings their middle to the mascot's
                        child: Padding(
                          padding: const EdgeInsets.only(
                            top: Tokens.wordmarkDrop,
                          ),
                          child:
                              wordmark ??
                              IgnorePointer(
                                child: Text(
                                  WindowConfig.title,
                                  style: AppText.heading,
                                ),
                              ),
                        ),
                      ),
                    ),
                    if (cloud case final cloud?)
                      Positioned(
                        left: Tokens.railWidth + wordWidth + Tokens.space1,
                        top: 0,
                        child: cloud,
                      ),
                  ],
                ),
              ),
              SupportKey(onPressed: onSupport),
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
