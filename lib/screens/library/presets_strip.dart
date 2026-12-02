import 'package:flutter/widgets.dart';

import '../../components/toggle_chip.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';

/// The line at the top of the filter bar: the Presets key, which renames and
/// deletes, a chip for each saved preset that applies it or takes it off, then
/// [save], all on one wrapping line.
class PresetsStrip extends StatelessWidget {
  const PresetsStrip({
    super.key,
    required this.presets,
    required this.lit,
    required this.onApply,
    required this.manage,
    required this.save,
  });

  final List<FilterPreset> presets;

  /// The preset whose filters are the ones on, or null.
  final FilterPreset? lit;
  final ValueChanged<FilterPreset> onApply;

  /// The Presets key, which renames and deletes.
  final Widget manage;

  /// The Save preset key, drawn at the end of the line.
  final Widget save;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: Tokens.space2,
      runSpacing: Tokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        manage,
        for (final preset in presets)
          ToggleChip(
            label: preset.name,
            on: preset.id == lit?.id,
            onPressed: () => onApply(preset),
          ),
        save,
      ],
    );
  }
}
