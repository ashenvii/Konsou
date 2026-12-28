import 'package:flutter/widgets.dart';

import '../../components/edged_plate.dart';
import '../../components/page_frame.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// What Watching says where there is nothing to show: why, what then, and a
/// key when there is something to do about it.
class WatchingNote extends StatelessWidget {
  const WatchingNote({
    super.key,
    required this.title,
    required this.text,
    this.action,
  });

  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: PageFrame.content,
    child: EdgedPlate(
      fill: Tokens.panelFill,
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppText.label(Tokens.ink, bold: true).wrapped),
            const SizedBox(height: Tokens.space1),
            Text(text, style: AppText.paragraph(Tokens.inkSoft)),
            if (action case final action?) ...[
              const SizedBox(height: Tokens.space4),
              action,
            ],
          ],
        ),
      ),
    ),
  );
}
