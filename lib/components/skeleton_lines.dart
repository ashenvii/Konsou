import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'skeleton_line.dart';

/// The stand-in for a title and the small line under it.
class SkeletonLines extends StatelessWidget {
  const SkeletonLines({super.key, this.gap = Tokens.space2});

  final double gap;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SkeletonLine(),
      SizedBox(height: gap),
      const SkeletonLine.short(size: Tokens.text1),
    ],
  );
}
