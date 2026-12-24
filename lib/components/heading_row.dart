import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'heading_ground.dart';

/// The one heading row of a phone on its side: the app's heading at its start
/// and the page's own row, [child], in what is left. Where that is too little,
/// or the page needs all of it ([alone]), the app's heading steps out.
class HeadingRow extends StatelessWidget {
  const HeadingRow({
    super.key,
    required this.shared,
    this.alone = false,
    this.end = 0,
    required this.child,
  });

  final HeadingGround shared;
  final bool alone;

  /// The room kept at its end.
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: SizedBox(
      height: Tokens.phoneSideHeading,
      child: Stack(
        children: [
          Positioned.fill(child: shared.ground),
          Positioned.fill(
            left: Tokens.space3,
            right: end,
            child: LayoutBuilder(
              builder: (context, room) => Row(
                children: [
                  if (!alone && room.maxWidth >= Tokens.phoneBrandMinRow) ...[
                    ?shared.brand,
                    const SizedBox(width: Tokens.space3),
                  ],
                  Expanded(key: const ValueKey('page'), child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
