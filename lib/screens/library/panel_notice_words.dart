import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// Why an edit in the quick panel did not go through, on one line that
/// shrinks to its room, and said to a screen reader as it comes.
class PanelNoticeWords extends StatelessWidget {
  const PanelNoticeWords(
    this.text, {
    super.key,
    required this.failed,
    this.size = Tokens.text2,
  });

  final String text;

  /// It could not be saved, so it is red.
  final bool failed;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: CapCenteredText(
        text,
        style: AppText.label(
          failed ? Tokens.red : Tokens.pop,
          bold: true,
          size: size,
        ),
      ),
    ),
  );
}
