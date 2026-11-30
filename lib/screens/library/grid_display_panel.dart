import 'package:flutter/widgets.dart';

import '../../components/choice_key.dart';
import '../../components/step_slider.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'display_group.dart';
import 'display_panel.dart';
import 'properties_group.dart';

/// Card size's stops, from the narrowest card there is to the widest.
final cardSizes = [
  for (
    var width = Tokens.gridCardMinWidth;
    width <= GridDisplay.largestCard;
    width += GridDisplay.cardStep
  )
    width,
];

/// The widest stop no wider than [width], so a row keeps as many cards as it
/// has (a nearer stop above it could leave one fewer across).
double fitCardSize(double width) =>
    cardSizes.lastWhere((size) => size <= width, orElse: () => cardSizes.first);

/// The grid's Display panel: Properties and Card size. The sort is the Sort
/// key's. Card size is Auto (as many as fit) or a size from the slider;
/// moving the slider turns Auto off, and turning Auto off keeps the cards as
/// wide as they are now. Its heading says how many go across at this window.
class GridDisplayPanel extends StatelessWidget {
  const GridDisplayPanel({
    super.key,
    required this.display,
    required this.onToggle,
    required this.onCardWidth,
    required this.shownWidth,
    required this.perRow,
  });

  final GridDisplay display;
  final ValueChanged<TitleProperty> onToggle;

  /// Null for Auto.
  final ValueChanged<double?> onCardWidth;

  /// How wide a card is now, and how many go across, at this window.
  final double shownWidth;
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final auto = display.cardWidth == null;
    final size = fitCardSize(display.cardWidth ?? shownWidth);
    return DisplayPanel(
      groups: [
        PropertiesGroup(
          order: cardProperties,
          shown: display.shown,
          onToggle: onToggle,
        ),
        DisplayGroup(
          title: 'Card size',
          now: '$perRow per row',
          child: Row(
            children: [
              Expanded(
                child: ChoiceKey(
                  label: 'Auto',
                  on: auto,
                  onPressed: () => onCardWidth(auto ? size : null),
                ),
              ),
              const SizedBox(width: Tokens.space3),
              Expanded(
                flex: 2,
                child: StepSlider(
                  label: 'Card size',
                  stops: [for (final width in cardSizes) '${width.round()}'],
                  index: cardSizes.indexOf(size),
                  onChanged: (stop) => onCardWidth(cardSizes[stop]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
