import 'package:flutter/widgets.dart';

import '../../components/toggle_chip.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';

/// The saved presets as chips on one line, as many as fit in order; the rest
/// fold into a "+N more" chip that opens the Presets list. The one on always
/// shows: past the line it takes the last place. One chip always shows, cut
/// short when even it does not fit (owner, 2026-12-03).
class PresetChips extends StatelessWidget {
  const PresetChips({
    super.key,
    required this.presets,
    required this.lit,
    required this.onApply,
    required this.onMore,
  });

  final List<FilterPreset> presets;

  /// The preset whose filters are the ones on, or null.
  final FilterPreset? lit;
  final ValueChanged<FilterPreset> onApply;
  final VoidCallback onMore;

  static const _gap = Tokens.space2;

  static String _more(int left) => '+$left more';

  /// The presets to show, in their order, in [room], leaving room for
  /// "+N more" when some are left over.
  List<FilterPreset> _shown(double room, double Function(String) widthOf) {
    bool fits(List<FilterPreset> shown) {
      var used = 0.0;
      for (final (index, preset) in shown.indexed) {
        used += widthOf(preset.name) + (index > 0 ? _gap : 0);
      }
      final left = presets.length - shown.length;
      if (left > 0) used += _gap + widthOf(_more(left));
      return used <= room;
    }

    for (var count = presets.length; count > 0; count--) {
      final first = presets.take(count).toList();
      final shown = lit == null || first.contains(lit)
          ? first
          : [...first.take(count - 1), lit!];
      if (fits(shown)) return shown;
    }
    return presets.isEmpty ? const [] : [lit ?? presets.first];
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final shown = _shown(
          constraints.maxWidth,
          (label) => ToggleChip.widthOf(label, scaler),
        );
        final left = presets.length - shown.length;
        Widget chip(FilterPreset preset) => ToggleChip(
          label: preset.name,
          on: preset == lit,
          onPressed: () => onApply(preset),
        );
        return Row(
          children: [
            // a lone chip may be too long for the line, so it may shrink to
            // its ellipsis; chips that fit whole never need to
            if (shown case [final only])
              Flexible(child: chip(only))
            else
              for (final (index, preset) in shown.indexed) ...[
                if (index > 0) const SizedBox(width: _gap),
                chip(preset),
              ],
            if (left > 0) ...[
              const SizedBox(width: _gap),
              ToggleChip(label: _more(left), on: false, onPressed: onMore),
            ],
          ],
        );
      },
    );
  }
}
