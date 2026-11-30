import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// One group in the Display panel: a small heading, an optional word at its
/// right (how many cards go across, for Card size), and what the group holds.
class DisplayGroup extends StatelessWidget {
  const DisplayGroup({
    super.key,
    required this.title,
    required this.child,
    this.now,
  });

  final String title;
  final String? now;
  final Widget child;

  static TextStyle _heading(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Tokens.space2),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: OneLineText(title, style: _heading(Tokens.inkMuted)),
              ),
              if (now != null) OneLineText(now!, style: _heading(Tokens.ink)),
            ],
          ),
          const SizedBox(height: Tokens.space2),
          child,
        ],
      ),
    );
  }
}
