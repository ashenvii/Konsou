import 'package:flutter/widgets.dart';

import '../../components/choice_key.dart';
import '../../components/step_slider.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'display_group.dart';
import 'display_panel.dart';
import 'properties_group.dart';

/// Card size's stops, fewest cards across at the left, most at the right.
final _perRowStops = [
  for (
    var count = GridDisplay.fewestPerRow;
    count <= GridDisplay.mostPerRow;
    count++
  )
    count,
];

/// The grid's Display panel: Properties and Card size. The sort is the Sort
/// key's. Card size is Auto (as many as fit) or a count across from the
/// slider, which is grayed out and does nothing while Auto is on; turning
/// Auto off starts it at what Auto shows now. Its heading says how many go
/// across at this window.
class GridDisplayPanel extends StatelessWidget {
  const GridDisplayPanel({
    super.key,
    required this.display,
    required this.onToggle,
    required this.onPerRow,
    required this.perRow,
  });

  final GridDisplay display;
  final ValueChanged<TitleProperty> onToggle;

  /// Null for Auto.
  final ValueChanged<int?> onPerRow;

  /// How many cards go across now, at this window.
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final set = display.perRow;
    final count = (set ?? perRow).clamp(
      GridDisplay.fewestPerRow,
      GridDisplay.mostPerRow,
    );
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
                  on: set == null,
                  onPressed: () => onPerRow(set == null ? count : null),
                ),
              ),
              const SizedBox(width: Tokens.space3),
              Expanded(
                flex: 2,
                child: StepSlider(
                  label: 'Card size',
                  stops: [for (final count in _perRowStops) '$count across'],
                  index: _perRowStops.indexOf(count),
                  onChanged: set == null
                      ? null
                      : (stop) => onPerRow(_perRowStops[stop]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
