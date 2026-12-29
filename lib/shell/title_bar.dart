import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'maximize_button_link.dart';
import 'nekomimi_logo.dart';
import 'quick_search_field.dart';
import 'support_key.dart';
import 'title_bar_room.dart';
import 'window_buttons.dart';
import 'window_config.dart';

/// The window's title bar: the mascot, wordmark and sync cloud, Quick search in
/// the middle, then Support and the window buttons.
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
    final wordWidth = TitleBarRoom.getNameWidth(context);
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
                          // the window's own menu, as on any title bar. Its
                          // Move would take a full screen window off the screen
                          onSecondaryTapUp: fullScreen
                              ? null
                              : (_) => windowManager.popUpWindowMenu(),
                          // over the rail icons; the wordmark is at the rail
                          // edge. In the drag area, so the window can be
                          // dragged by him too
                          child: const Align(
                            alignment: Alignment.topLeft,
                            child: SizedBox(
                              width: Tokens.railWidth,
                              height: Tokens.barHeight,
                              child: NekomimiLogo(
                                onLedge: true,
                                size: Tokens.iconSize,
                                left: (Tokens.railWidth - Tokens.iconSize) / 2,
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
          // on top of the drag area, which takes what the field leaves
          Positioned.fill(child: search ?? const QuickSearchField()),
        ],
      ),
    );
  }
}
