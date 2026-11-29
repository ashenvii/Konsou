import 'package:flutter/widgets.dart';

import '../../components/toggle_chip.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'display_group.dart';

/// Display's Properties: a chip for each thing a row or card can show, lit
/// while it shows.
class PropertiesGroup extends StatelessWidget {
  const PropertiesGroup({
    super.key,
    required this.order,
    required this.shown,
    required this.onToggle,
  });

  /// The chips in the order this layout runs them.
  final List<TitleProperty> order;
  final Set<TitleProperty> shown;
  final ValueChanged<TitleProperty> onToggle;

  @override
  Widget build(BuildContext context) {
    return DisplayGroup(
      title: 'Properties',
      child: Wrap(
        spacing: Tokens.besideGap,
        runSpacing: Tokens.besideGap,
        children: [
          for (final property in order)
            ToggleChip(
              label: formatProperty(property),
              on: shown.contains(property),
              onPressed: () => onToggle(property),
            ),
        ],
      ),
    );
  }
}
