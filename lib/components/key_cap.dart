import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';

/// Key caps for a shortcut such as Ctrl+K, one cap per key. [edged] rings
/// each face, as the season cap is, so it reads as a badge.
class KeyCaps extends StatelessWidget {
  const KeyCaps(this.keys, {super.key, this.edged = false});

  final String keys;
  final bool edged;

  @override
  Widget build(BuildContext context) {
    // a lone "+" is the key itself, not a separator
    final parts = keys == '+' ? const ['+'] : keys.split('+');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (index, part) in parts.indexed) ...[
          if (index > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: Tokens.space1),
              child: Text(
                '+',
                style: AppText.tally(Tokens.inkMuted, size: Tokens.text1),
              ),
            ),
          _KeyCap(part, edged: edged),
        ],
      ],
    );
  }
}

class _KeyCap extends StatelessWidget {
  const _KeyCap(this.label, {required this.edged});

  final String label;
  final bool edged;

  @override
  Widget build(BuildContext context) {
    // the slab under the face is the key's side
    return ColoredBox(
      color: Tokens.keyCapSlab,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Tokens.keyDepth),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Tokens.keyCapFace,
            border: edged ? Border.all(color: Tokens.checkboxEdge) : null,
          ),
          child: Padding(
            // a ring takes its width out of the padding, so an edged cap is
            // as big as a plain one
            padding: EdgeInsets.symmetric(
              horizontal: Tokens.keyPadX - (edged ? 1 : 0),
              vertical: Tokens.keyPadY - (edged ? 1 : 0),
            ),
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: AppText.tally(Tokens.inkSoft, size: Tokens.text1),
            ),
          ),
        ),
      ),
    );
  }
}
