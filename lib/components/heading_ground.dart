import 'package:flutter/widgets.dart';

/// The one heading row of a phone held on its side, where the app's heading
/// and the page's have no room for a row each. The page puts [brand] at the
/// start of its own top row and [ground] behind it.
class HeadingGround extends InheritedWidget {
  const HeadingGround({
    super.key,
    required this.brand,
    required this.ground,
    required super.child,
  });

  /// Null while the app's heading has a row of its own.
  final Widget? brand;
  final Widget ground;

  /// Null where the app's heading has a row of its own.
  static HeadingGround? maybeOf(BuildContext context) =>
      switch (context.dependOnInheritedWidgetOfExactType<HeadingGround>()) {
        final row? when row.brand != null => row,
        _ => null,
      };

  @override
  bool updateShouldNotify(HeadingGround old) =>
      old.brand != brand || old.ground != ground;
}
