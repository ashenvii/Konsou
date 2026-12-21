import 'package:flutter/widgets.dart';

import '../../components/panel_frame.dart';
import '../../components/hairline.dart';
import '../../components/text_action.dart';
import '../../design/tokens.dart';

/// The Library's Display panel: its groups one under another with a
/// hairline between, scrolling only in a window too short for them. With
/// [onReset], a quiet Reset sits at its top right.
class DisplayPanel extends StatelessWidget {
  const DisplayPanel({super.key, required this.groups, this.onReset});

  final List<Widget> groups;

  /// Puts this layout's Display back as it starts; null hides Reset, as
  /// while nothing is changed.
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    return PanelFrame(
      child: PanelScroll(
        padding: const EdgeInsets.all(Tokens.space1),
        children: [
          if (onReset case final onReset?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.space2,
                Tokens.space1,
                Tokens.space2,
                0,
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextAction(
                  label: 'Reset',
                  quiet: true,
                  onPressed: onReset,
                ),
              ),
            ),
          for (final (index, group) in groups.indexed) ...[
            if (index > 0)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: Tokens.space1),
                child: Hairline(),
              ),
            group,
          ],
        ],
      ),
    );
  }
}
