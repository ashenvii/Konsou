import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../components/step_slider.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'display_group.dart';
import 'display_panel.dart';
import 'ordering_group.dart';
import 'properties_group.dart';

final _cardStops = [
  'Auto',
  for (var n = GridDisplay.fewestCards; n <= GridDisplay.mostCards; n++) '$n',
];

/// The grid's Display panel: Ordering, Properties and Card size.
class GridDisplayPanel extends StatelessWidget {
  const GridDisplayPanel({
    super.key,
    required this.sort,
    required this.display,
    required this.onOrdering,
    required this.onToggle,
    required this.onCardsPerRow,
  });

  final LibrarySort sort;
  final GridDisplay display;
  final ValueChanged<SortBy> onOrdering;
  final ValueChanged<TitleProperty> onToggle;

  /// Null for as many as fit.
  final ValueChanged<int?> onCardsPerRow;

  @override
  Widget build(BuildContext context) {
    final cards = display.cardsPerRow;
    final index = cards == null ? 0 : cards - GridDisplay.fewestCards + 1;
    return DisplayPanel(
      groups: [
        OrderingGroup(sort: sort, onPick: onOrdering),
        PropertiesGroup(
          order: cardProperties,
          shown: display.shown,
          onToggle: onToggle,
        ),
        DisplayGroup(
          title: 'Card size',
          child: Row(
            children: [
              OneLineText(
                'Cards per row',
                style: AppText.label(Tokens.inkSoft, size: Tokens.text1),
              ),
              const SizedBox(width: Tokens.space3),
              Expanded(
                child: StepSlider(
                  label: 'Cards per row',
                  stops: _cardStops,
                  index: index,
                  onChanged: (stop) => onCardsPerRow(
                    stop == 0 ? null : stop - 1 + GridDisplay.fewestCards,
                  ),
                ),
              ),
              const SizedBox(width: Tokens.space3),
              // wide enough for Auto, so the slider never moves as it changes
              SizedBox(
                width: Tokens.space5 + Tokens.space3,
                child: OneLineText(
                  _cardStops[index],
                  style: AppText.tally(Tokens.ink, size: Tokens.text1),
                  align: TextAlign.right,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
