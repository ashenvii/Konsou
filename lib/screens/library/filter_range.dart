import 'package:flutter/widgets.dart';

import '../../components/number_field.dart';
import '../../components/one_line_text.dart';
import '../../components/range_slider.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import 'from_to.dart';

/// A range filter's From and To, with a two-handled slider under them whose
/// ends mean no limit. Your score has its own control, `ScoreSteps`.
class FilterRangeControl extends StatelessWidget {
  const FilterRangeControl({
    super.key,
    required this.field,
    required this.range,
    required this.reach,
    required this.onChanged,
  });

  final FilterField field;
  final FilterRange range;
  final ({num min, num max}) reach;
  final ValueChanged<FilterRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final step = readFilterStep(field);
    final last = ((reach.max - reach.min) / step).round();
    int stopOf(num value) =>
        ((value - reach.min) / step).round().clamp(0, last);
    num valueAt(int stop) => snapFilterNumber(field, reach.min + stop * step);
    final decimals = step is! int;
    // what is typed is held to the reach and the other end as it is typed
    num? hold(num? value, {required bool from}) => value == null
        ? null
        : holdFilterNumber(
            field,
            value,
            reach,
            from: from,
            other: from ? range.to : range.from,
          );
    final ends = AppText.tally(Tokens.inkMuted, size: Tokens.text1);

    Widget box(num? value, num end, ValueChanged<num?> onTyped) => NumberField(
      value: value == null ? '' : formatFilterNumber(value),
      placeholder: formatFilterNumber(end),
      decimals: decimals,
      onChanged: onTyped,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FromTo(
          from: box(
            range.from,
            reach.min,
            (value) => onChanged(
              FilterRange(from: hold(value, from: true), to: range.to),
            ),
          ),
          to: box(
            range.to,
            reach.max,
            (value) => onChanged(
              FilterRange(from: range.from, to: hold(value, from: false)),
            ),
          ),
        ),
        const SizedBox(height: Tokens.space2),
        RangeStepSlider(
          stops: last + 1,
          from: range.from == null ? 0 : stopOf(range.from!),
          to: range.to == null ? last : stopOf(range.to!),
          onChanged: (from, to) => onChanged(
            FilterRange(
              from: from == 0 ? null : valueAt(from),
              to: to == last ? null : valueAt(to),
            ),
          ),
        ),
        Row(
          children: [
            OneLineText(formatFilterNumber(reach.min), style: ends),
            const Spacer(),
            OneLineText(formatFilterNumber(reach.max), style: ends),
          ],
        ),
      ],
    );
  }
}
