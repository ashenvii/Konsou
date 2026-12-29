import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'smooth_scroll.dart';
import 'touch_scroll_physics.dart';
import 'touch_target.dart';

/// How every scrolling area in the app scrolls. It replaces the platform's own
/// scrollbar, so there is one scrollbar everywhere: a square muted ink thumb
/// with no track, always in view, kept off the window's resize strip. Phones
/// get no scrollbar, as the platform does.
class AppScrollBehavior extends ScrollBehavior {
  const AppScrollBehavior();

  /// The app's bounce, for a list that stands still while all of it fits.
  static ScrollPhysics get bounce => TouchTarget.active
      ? const TouchScrollPhysics(parent: BouncingScrollPhysics())
      : const BouncingScrollPhysics();

  // every list rubber-bands at its ends the way an iPhone's does, and on the
  // desktop flings on Apple's decay, where the wheel stretches it past its
  // ends too (owner, 2026-12-10: "at all scrolls no matter where"). Under a
  // finger it flings as the phone's other lists do
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) => TouchTarget.active
      ? const TouchScrollPhysics(
          parent: BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
        )
      : const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  // bouncing replaces android's glow and stretch, so none is drawn on top.
  // A wheel push at an end the list rests on never reaches the list, so it
  // is caught here for a list that glides
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => switch (details.controller) {
    final SmoothScrollController controller => Listener(
      onPointerSignal: controller.onWheel,
      child: child,
    ),
    _ => child,
  };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    switch (getPlatform(context)) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.fuchsia:
        return child;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
        return RawScrollbar(
          controller: details.controller,
          thumbVisibility: true,
          interactive: true,
          thickness: Tokens.scrollbarWidth,
          radius: Radius.zero,
          // a long list would make the thumb too small to grab
          minThumbLength: Tokens.touchTarget,
          thumbColor: Tokens.inkMuted,
          child: child,
        );
    }
  }
}
