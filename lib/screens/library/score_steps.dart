import 'package:flutter/widgets.dart';

import '../../components/check_row.dart';
import '../../components/icon_square_button.dart';
import '../../components/one_line_text.dart';
import '../../components/sunk_well.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/library_filter.dart';
import 'from_to.dart';

/// Your score's filter: From and To, each a number between a lower and a
/// raise key, stepping from 1 to 10 and never past each other, and Unrated
/// only. Nothing is typed, so no number can fall outside the scores.
class ScoreSteps extends StatelessWidget {
  const ScoreSteps({super.key, required this.range, required this.onChanged});

  final FilterRange range;
  final ValueChanged<FilterRange> onChanged;

  @override
  Widget build(BuildContext context) {
    final unrated = range.unrated;
    final low = unrated ? scoreReach.min : range.from ?? scoreReach.min;
    final high = unrated ? scoreReach.max : range.to ?? scoreReach.max;

    Widget side(String name, num value, {required bool from}) {
      final lowest = from ? scoreReach.min : low;
      final highest = from ? high : scoreReach.max;
      void step(int by) => onChanged(stepScore(range, from: from, by: by));
      return Row(
        children: [
          IconSquareButton(
            icon: AppIcons.minus,
            label: 'Lower $name',
            onPressed: value > lowest ? () => step(-1) : null,
          ),
          const SizedBox(width: Tokens.space1),
          Expanded(
            child: SunkWell(
              height: Tokens.controlHeight - SunkWell.lip,
              child: Center(
                child: OneLineText(
                  // Unrated has no numbers
                  unrated ? '-' : '$value',
                  style: AppText.tally(Tokens.ink),
                ),
              ),
            ),
          ),
          const SizedBox(width: Tokens.space1),
          IconSquareButton(
            icon: AppIcons.plus,
            label: 'Raise $name',
            onPressed: value < highest ? () => step(1) : null,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FromTo(
          from: side('From', low, from: true),
          to: side('To', high, from: false),
        ),
        const SizedBox(height: Tokens.space2),
        CheckRow(
          label: 'Unrated only',
          checked: unrated,
          onPressed: () => onChanged(
            unrated ? const FilterRange() : const FilterRange(unrated: true),
          ),
        ),
      ],
    );
  }
}
