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
/// key's. Card size is Auto (as many as fit) or the slider's count across,
/// kept at every window size. While Auto is on the slider is grayed out,
/// does nothing and stays on its count; turning Auto off starts there. Its
/// heading says how many go across now.
class GridDisplayPanel extends StatelessWidget {
  const GridDisplayPanel({
    super.key,
    required this.display,
    required this.onToggle,
    required this.onCount,
    required this.onAuto,
    required this.perRow,
    required this.onReset,
  });

  final GridDisplay display;
  final ValueChanged<TitleProperty> onToggle;

  /// Puts this layout's Display back as it starts; Reset shows only while
  /// something is changed.
  final VoidCallback onReset;
  final ValueChanged<int> onCount;
  final ValueChanged<bool> onAuto;

  /// How many cards go across now, at this window.
  final int perRow;

  @override
  Widget build(BuildContext context) {
    final count = (display.count ?? perRow).clamp(
      GridDisplay.fewestPerRow,
      GridDisplay.mostPerRow,
    );
    return DisplayPanel(
      onReset: display.isDefault ? null : onReset,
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
                  on: display.auto,
                  onPressed: () => onAuto(!display.auto),
                ),
              ),
              const SizedBox(width: Tokens.space3),
              Expanded(
                flex: 2,
                child: StepSlider(
                  label: 'Card size',
                  stops: [for (final count in _perRowStops) '$count across'],
                  index: _perRowStops.indexOf(count),
                  onChanged: display.auto
                      ? null
                      : (stop) => onCount(_perRowStops[stop]),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
