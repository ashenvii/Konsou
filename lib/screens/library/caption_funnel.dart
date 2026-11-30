import 'package:flutter/widgets.dart';

import '../../components/app_popover.dart';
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

/// How much room a caption's funnel takes beside its name.
const captionFunnelRoom = Tokens.space1 + Tokens.text1;

/// A list caption's funnel: opens its column's filter under it. It shows
/// while the pointer is over the captions ([shown]), while focused, and in
/// pop while the filter is on.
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
          return SizedBox(
            width: captionFunnelRoom,
            height: Tokens.controlHeight,
            child: Align(
              alignment: Alignment.centerRight,
              child: visible
                  ? AppIcon(
                      AppIcons.funnel,
                      size: Tokens.text1,
                      color: on
                          ? Tokens.pop
                          : (lit ? Tokens.ink : Tokens.inkMuted),
                    )
                  : null,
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
