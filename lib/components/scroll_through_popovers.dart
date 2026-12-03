import 'package:flutter/widgets.dart';

/// Popovers opened under it leave the page scrolling, as the Library top's
/// do: they lay no backdrop over the page, so the wheel still reaches it, and
/// a click outside one closes it and goes no further. A tap in one counts as
/// inside [group] too, so a panel in that group (the filter bar) stays open
/// while its dropdowns are used.
class ScrollThroughPopovers extends InheritedWidget {
  const ScrollThroughPopovers({
    super.key,
    required this.group,
    required this.onOpen,
    required super.child,
    this.closeOnScroll = false,
  });

  final Object group;

  /// Told true as a popover opens and false as it closes.
  final ValueChanged<bool> onOpen;

  /// A popover closes once the page its anchor is on scrolls, for a page
  /// whose keys scroll away from their menus (Detail). The Library's top
  /// stays put over its rows, so its menus stay open.
  final bool closeOnScroll;

  static ScrollThroughPopovers? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ScrollThroughPopovers>();

  @override
  bool updateShouldNotify(ScrollThroughPopovers oldWidget) => false;
}
