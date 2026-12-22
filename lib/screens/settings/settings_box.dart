import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';

/// What a row opened under itself, on a ground a step lighter than its group.
class SettingsBox extends StatelessWidget {
  const SettingsBox({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Tokens.fieldFill,
      borderRadius: Tokens.wellCorners,
    ),
    child: Padding(
      padding: const EdgeInsets.all(Tokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}
