import 'package:flutter/widgets.dart';

import '../../components/hairline.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// Settings that belong together: [rows] in one box with a line between them,
/// and what they do in a small [note] under it.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.rows, this.note});

  final List<Widget> rows;
  final String? note;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DecoratedBox(
        decoration: const BoxDecoration(
          color: Tokens.surface,
          borderRadius: Tokens.wellCorners,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: Tokens.space4),
                  child: Hairline(color: Tokens.panelEdge),
                ),
              row,
            ],
          ],
        ),
      ),
      if (note case final note?)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Tokens.space4,
            Tokens.space2,
            Tokens.space4,
            0,
          ),
          child: Text(note, style: AppText.caption(Tokens.inkMuted).wrapped),
        ),
    ],
  );
}
