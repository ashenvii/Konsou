import 'package:flutter/widgets.dart';

import '../../components/measure_text.dart';
import '../../components/one_line_text.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';

/// A filter's handful of values as chips, in [values]' order, each with how
/// many titles it would show where that is known. One that would show none is
/// off, unless it is on.
class FilterValues extends StatelessWidget {
  const FilterValues({
    super.key,
    required this.values,
    required this.picked,
    required this.most,
    required this.onToggle,
  });

  final List<({String value, int? count})> values;
  final Set<String> picked;

  /// The most a count can be, so a chip keeps its width as its count changes.
  final int most;
  final ValueChanged<String> onToggle;

  /// Whether a value [count] titles would show for can be pressed: one that
  /// is [on] can always be taken off, and one with no count may have some.
  static bool canToggle(int? count, {required bool on}) =>
      on || count == null || count > 0;

  static TextStyle get _count => AppText.tally(Tokens.ink, size: Tokens.text1);

  @override
  Widget build(BuildContext context) {
    final countWidth = measureText(
      formatCount(most),
      _count,
      textScaler: MediaQuery.textScalerOf(context),
    ).width.ceilToDouble();
    return Wrap(
      spacing: Tokens.space2,
      runSpacing: Tokens.space2,
      children: [
        for (final (:value, :count) in values)
          ToggleChip(
            label: value,
            spokenLabel: count == null ? null : '$value, ${formatCount(count)}',
            on: picked.contains(value),
            onPressed: canToggle(count, on: picked.contains(value))
                ? () => onToggle(value)
                : null,
            trailing: count == null
                ? null
                : (color) => SizedBox(
                    width: countWidth,
                    child: OneLineText(
                      formatCount(count),
                      align: TextAlign.end,
                      style: _count.copyWith(color: color),
                    ),
                  ),
          ),
      ],
    );
  }
}
