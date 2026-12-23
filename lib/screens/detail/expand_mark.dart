import 'package:flutter/widgets.dart';

import '../../components/page_dim.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';

/// A picture that opens full size, with a mark in its corner while [lit].
class ExpandMark extends StatelessWidget {
  const ExpandMark({super.key, required this.lit, required this.child});

  /// Hover or keyboard focus.
  final bool lit;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      if (lit)
        Positioned(
          top: Tokens.space2,
          right: Tokens.space2,
          child: Container(
            padding: const EdgeInsets.all(Tokens.space1),
            decoration: BoxDecoration(
              color: PageDim.color,
              borderRadius: Tokens.coverCorners,
            ),
            child: const AppIcon(
              AppIcons.expand,
              size: Tokens.iconSize,
              color: Tokens.ink,
            ),
          ),
        ),
    ],
  );
}
