import 'package:flutter/widgets.dart';

import '../../components/number_field.dart';
import '../../components/range_slider.dart';
import '../../components/tap_room.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';

/// A range filter's From and To as typed numbers, with a two-handled slider
/// between them whose ends mean no limit.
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
    // a number is held to the reach and the other end
    num? hold(num? value, {required bool from}) => value == null
        ? null
        : holdFilterNumber(
            field,
            value,
            reach,
            from: from,
            other: from ? range.to : range.from,
          );
    final name = formatFilterField(field);

    Widget box({required bool from}) {
      final value = from ? range.from : range.to;
      final limit = from ? reach.min : reach.max;
      final low = from ? reach.min : range.from ?? reach.min;
      final high = from ? range.to ?? reach.max : reach.max;
      void set(num? value) => onChanged(
        from
            ? FilterRange(from: hold(value, from: true), to: range.to)
            : FilterRange(from: range.from, to: hold(value, from: false)),
      );
      return SizedBox(
        width: NumberField.widthFor(
          formatFilterNumber(reach.max),
          MediaQuery.textScalerOf(context),
        ),
        child: NumberField(
          label: '$name ${from ? 'from' : 'to'}',
          value: value == null ? '' : formatFilterNumber(value),
          hint: formatFilterNumber(limit),
          decimals: decimals,
          // half a year typed is out of reach: it waits until the number is
          // whole or the field is left, so the rows do not jump about
          onChanged: (typed) {
            if (typed == null || (typed >= low && typed <= high)) set(typed);
          },
          onDone: set,
          onStep: (by) => set((value ?? limit) + by * step),
        ),
      );
    }

    return TapRoom.around(
      child: Row(
        children: [
          box(from: true),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: RangeStepSlider(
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
          ),
          const SizedBox(width: Tokens.space3),
          box(from: false),
        ],
      ),
    );
  }
}
