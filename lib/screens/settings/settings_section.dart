import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../components/section_frame.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/icon_def.dart';
import 'found_text.dart';

/// One part of Settings in a frame of its own: its name on top, then [rows]
/// with a line over each.
class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.label,
    required this.icon,
    required this.rows,
  });

  final String label;
  final IconDef icon;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => SectionFrame(
    head: Padding(
      padding: const EdgeInsets.all(Tokens.space4),
      child: Row(
        children: [
          AppIcon(icon, size: Tokens.iconSize, color: Tokens.inkMuted),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: Semantics(
              header: true,
              child: CapCentered(
                style: AppText.heading,
                child: FoundText(label, style: AppText.heading),
              ),
            ),
          ),
        ],
      ),
    ),
    rows: rows,
  );
}
