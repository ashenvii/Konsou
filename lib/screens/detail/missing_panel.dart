import 'package:flutter/widgets.dart';

import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// One panel in place of every section of the Detail page with nothing in
/// it: a [title], a line on which they are and why, and Retry when asking
/// again can help.
class MissingPanel extends StatelessWidget {
  const MissingPanel({
    super.key,
    required this.title,
    required this.text,
    this.onRetry,
  });

  final String title;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Tokens.panelFill,
        border: Border.all(color: Tokens.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.label(Tokens.ink, bold: true)),
            const SizedBox(height: Tokens.space2),
            Text(text, style: AppText.caption(Tokens.inkSoft).wrapped),
            if (onRetry != null) ...[
              const SizedBox(height: Tokens.space3),
              // only as wide as the action, so its hover stays on it
              IntrinsicWidth(
                child: TextAction(label: 'Retry', onPressed: onRetry),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
