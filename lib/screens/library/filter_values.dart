import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
import '../../components/one_line_text.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// A filter's handful of values as chips, in [values]' order, each with how
/// many titles it would show.
class FilterValues extends StatelessWidget {
  const FilterValues({
    super.key,
    required this.values,
    required this.picked,
    required this.most,
    required this.onToggle,
  });

  final List<({String value, int count})> values;
  final Set<String> picked;

  /// The most a count can be, so a chip keeps its width as its count changes.
  final int most;
  final ValueChanged<String> onToggle;

  static final _count = AppText.tally(Tokens.ink, size: Tokens.text1);

  @override
  Widget build(BuildContext context) {
    final countWidth = measureText(
      '$most',
      _count,
      textScaler: MediaQuery.textScalerOf(context),
    ).width.ceilToDouble();
    return Wrap(
      spacing: Tokens.besideGap,
      runSpacing: Tokens.besideGap,
      children: [
        for (final (:value, :count) in values)
          ToggleChip(
            label: value,
            spokenLabel: '$value, $count',
            on: picked.contains(value),
            onPressed: () => onToggle(value),
            trailing: (color) => SizedBox(
              width: countWidth,
              child: OneLineText(
                '$count',
                align: TextAlign.end,
                style: _count.copyWith(color: color),
              ),
            ),
          ),
      ],
    );
  }
}
