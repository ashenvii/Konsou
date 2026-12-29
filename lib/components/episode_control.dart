import 'package:flutter/widgets.dart';

import '../library/row_labels.dart';
import 'is_typing.dart';
import 'step_plate.dart';
import 'typed_count.dart';

/// The episode you are on as one control: minus, the number, plus. The number
/// is pressed to type. A part with no callback is off.
class EpisodeControl extends StatelessWidget {
  const EpisodeControl({
    super.key,
    required this.count,
    required this.progress,
    required this.onSet,
    required this.onMinus,
    required this.onPlus,
    this.wide = false,
    this.plusWords,
    this.turns = 0,
  });

  final CardCount count;

  /// How much is watched, 0 to 1, as a line under the number; null for none.
  final double? progress;
  final ValueChanged<int>? onSet;
  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;

  /// As wide as its room, the number taking what is over.
  final bool wide;

  /// Beside the plus: the episode it adds.
  final String? plusWords;

  /// See [TypedCount.turns].
  final int turns;

  // a number still being typed is set first, so the step counts from it
  static ValueChanged<int>? _afterTyping(ValueChanged<int>? onStep) =>
      onStep == null
      ? null
      : (by) {
          if (isTyping()) {
            FocusManager.instance
              ..primaryFocus?.unfocus()
              ..applyFocusChangesIfNeeded();
          }
          onStep(by);
        };

  @override
  Widget build(BuildContext context) => StepPlate(
    minusLabel: 'One episode less',
    plusLabel: 'One episode more',
    onMinus: _afterTyping(onMinus),
    onPlus: _afterTyping(onPlus),
    wide: wide,
    plusWords: plusWords,
    child: TypedCount(
      count: count,
      progress: progress,
      onSet: onSet,
      wide: wide,
      turns: turns,
    ),
  );
}
