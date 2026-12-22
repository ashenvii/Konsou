import 'package:flutter/widgets.dart';

/// Popovers opened under it leave the page scrolling, as the Library top's
/// do: they lay no backdrop over the page, so the wheel still reaches it, and
/// a click outside one closes it and carries on to what it landed on. A tap in one counts as
/// inside [group] too, so a popover in that group (the Library's Filter)
/// stays open while a menu opened from inside it is used.
class ScrollThroughPopovers extends InheritedWidget {
  const ScrollThroughPopovers({
    super.key,
    required this.group,
    required super.child,
    this.closeOnScroll = false,
  });

  final Object group;

  /// A popover closes once the page its anchor is on scrolls, for a page
  /// whose keys scroll away from their menus (Detail). The Library's top
  /// stays put over its rows, so its menus stay open.
  final bool closeOnScroll;

  static ScrollThroughPopovers? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ScrollThroughPopovers>();

  @override
  bool updateShouldNotify(ScrollThroughPopovers oldWidget) => false;
}
