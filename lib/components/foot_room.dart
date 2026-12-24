import 'package:flutter/widgets.dart';

/// How much of a page's foot something fixed floats over, such as a phone's
/// search key. A page that scrolls ends with that much room, so its last row
/// can be scrolled clear of it.
class FootRoom extends InheritedWidget {
  const FootRoom({super.key, required this.height, required super.child});

  final double height;

  /// The room to leave, 0 where nothing floats.
  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FootRoom>()?.height ?? 0;

  @override
  bool updateShouldNotify(FootRoom old) => old.height != height;
}
