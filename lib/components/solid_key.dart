import 'package:flutter/widgets.dart';

import 'flat_key.dart';
import 'pressable.dart';

/// A key on a dark ground of its own, for a control that has to stand out over
/// pictures or a busy page.
class SolidKey extends StatelessWidget {
  const SolidKey({
    super.key,
    this.label,
    this.atNight = false,
    required this.onPressed,
    required this.child,
  });

  /// Its name, where [child] has no words.
  final String? label;

  /// Over the Support page's night, which stays dark in both palettes.
  final bool atNight;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onPressed: onPressed,
    builder: (context, state) => FlatKey(
      face: true,
      overPicture: true,
      atNight: atNight,
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      child: child,
    ),
  );
}
