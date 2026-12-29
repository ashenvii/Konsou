import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'skeleton_line.dart';

/// The stand-in for a title and the small line under it.
class SkeletonLines extends StatelessWidget {
  const SkeletonLines({super.key});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SkeletonLine(),
      const SizedBox(height: Tokens.space2),
      const SkeletonLine.short(size: Tokens.text1),
    ],
  );
}
