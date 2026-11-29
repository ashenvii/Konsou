import 'package:flutter/widgets.dart';

import '../../components/panel_column.dart';
import '../../components/hairline.dart';
import '../../design/tokens.dart';

/// The Library's Display panel: its groups one under another with a
/// hairline between, scrolling only in a window too short for them.
class DisplayPanel extends StatelessWidget {
  const DisplayPanel({super.key, required this.groups});

  final List<Widget> groups;

  @override
  Widget build(BuildContext context) {
    return PanelColumn(
      padding: const EdgeInsets.all(Tokens.space1),
      children: [
        for (final (index, group) in groups.indexed) ...[
          if (index > 0)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: Tokens.space1),
              child: Hairline(),
            ),
          group,
        ],
      ],
    );
  }
}
