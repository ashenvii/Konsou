import 'package:flutter/widgets.dart';

import '../../components/app_popover.dart';
import '../../components/motion.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';

/// The filter a list column's caption sets with its funnel, when it has one.
FilterField? captionFilter(TitleProperty property) => switch (property) {
  TitleProperty.episodes => FilterField.episodes,
  TitleProperty.malScore => FilterField.malScore,
  TitleProperty.yourScore => FilterField.yourScore,
  TitleProperty.type => FilterField.type,
  TitleProperty.year => FilterField.year,
  TitleProperty.status => null,
};

/// How big a caption's funnel is: a step over the caption's own text
/// (owner, 2026-12-01).
const _funnelSize = Tokens.text2;

/// How much room a caption's funnel takes beside its name.
const captionFunnelRoom = Tokens.space1 + _funnelSize;

/// A list caption's funnel: opens its column's filter under it. It shows
/// while the pointer is over its own caption ([shown]), while focused, and in
/// pop while the filter is on, fading in quickly and out slowly as a flat
/// key's wash does. It lights as a caption does, muted, then soft
/// ink under the pointer, and sits on the caption's centre line, above the
/// room its sort edge keeps.
class CaptionFunnel extends StatelessWidget {
  const CaptionFunnel({
    super.key,
    required this.name,
    required this.on,
    required this.shown,
    required this.panel,
  });

  final String name;
  final bool on;
  final bool shown;
  final WidgetBuilder panel;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        label: on ? 'Filter $name, on' : 'Filter $name',
        expanded: handle.isOpen,
        onPressed: handle.open,
        builder: (context, state) {
          final lit = state.hovered || state.focused || handle.isOpen;
          final visible = on || lit || shown;
          return Container(
            width: captionFunnelRoom,
            height: Tokens.controlHeight,
            padding: const EdgeInsets.only(bottom: Tokens.litEdge),
            alignment: Alignment.centerRight,
            // an alpha on the paint, so no layer is made
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: visible ? 1 : 0),
              duration: chooseMotionDuration(
                context,
                visible ? Tokens.motionHoverIn : Tokens.motionHoverOut,
              ),
              curve: Curves.easeOut,
              builder: (context, alpha, _) {
                final color = on
                    ? Tokens.pop
                    : (lit ? Tokens.inkSoft : Tokens.inkMuted);
                return AppIcon(
                  AppIcons.funnel,
                  size: _funnelSize,
                  color: color.withValues(alpha: color.a * alpha),
                );
              },
            ),
          );
        },
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) =>
          Focus(autofocus: true, child: panel(context)),
    );
  }
}
