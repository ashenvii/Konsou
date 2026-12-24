import 'package:flutter/widgets.dart';

import '../../components/choice_key.dart';
import '../../components/foot_sheet.dart';
import '../../components/hairline.dart';
import '../../components/panel_frame.dart';
import '../../components/one_line_text.dart';
import '../../components/panel_group.dart';
import '../../components/panel_head.dart';
import '../../components/step_slider.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';

/// The Library's Display panel: which view, what each title shows in it, and
/// its size: how many cards go across, or how tall a row is. It is the same
/// height with every part in the same place whichever view is on. Each view
/// keeps its own choices.
class DisplayPanel extends StatelessWidget {
  const DisplayPanel({
    super.key,
    required this.layout,
    required this.onLayout,
    required this.shown,
    required this.onToggle,
    required this.onReset,
    required this.size,
  });

  final LibraryLayout layout;
  final ValueChanged<LibraryLayout> onLayout;
  final Set<TitleProperty> shown;
  final ValueChanged<TitleProperty> onToggle;

  /// Puts this view back as it starts; null while nothing is changed.
  final VoidCallback? onReset;

  /// The view's size: [AcrossGroup] or [RowHeightGroup].
  final Widget size;

  @override
  Widget build(BuildContext context) => PanelFrame(
    sheet: hasFootSheets(context),
    maxHeight: hasFootSheets(context) ? getFootSheetHeight(context) : null,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PanelHead(title: 'Display', action: 'Reset', onAction: onReset),
        Flexible(
          child: PanelScroll(
            children: [
              PanelGroup(
                title: 'View',
                child: _Choices(
                  values: LibraryLayout.values,
                  picked: layout,
                  labelOf: (layout) => layout.label,
                  onPick: onLayout,
                ),
              ),
              const Hairline.inPanel(),
              PanelGroup(
                title: 'Show',
                child: Wrap(
                  spacing: Tokens.space2,
                  // a finger's chips have room of their own over and under
                  runSpacing: TouchTarget.active ? 0 : Tokens.space2,
                  children: [
                    for (final property in displayProperties)
                      ToggleChip(
                        label: formatProperty(property),
                        on: shown.contains(property),
                        onPressed: () => onToggle(property),
                      ),
                  ],
                ),
              ),
              const Hairline.inPanel(),
              size,
            ],
          ),
        ),
      ],
    ),
  );
}

/// How many cards go across: Auto, as many as fit, or the slider's count,
/// kept at every window size. While Auto is on the slider is gray and does
/// nothing. The heading says how many go across now.
class AcrossGroup extends StatelessWidget {
  const AcrossGroup({
    super.key,
    required this.display,
    required this.perRow,
    required this.most,
    required this.onCount,
    required this.onAuto,
  });

  final GridDisplay display;

  /// How many cards go across now, at this window.
  final int perRow;

  /// The slider's last stop.
  final int most;
  final ValueChanged<int> onCount;
  final ValueChanged<bool> onAuto;

  @override
  Widget build(BuildContext context) {
    final fewest = display.fewestPerRow;
    // on Auto it keeps the count last set, wherever the window goes
    final now = display.count ?? perRow;
    return PanelGroup(
      title: 'Across',
      trailing: Padding(
        padding: const EdgeInsets.only(right: Tokens.space3),
        child: OneLineText('$perRow', style: AppText.tally(Tokens.inkMuted)),
      ),
      child: Row(
        children: [
          ChoiceKey(
            label: 'Auto',
            hugs: true,
            on: display.auto,
            onPressed: () => onAuto(!display.auto),
          ),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: StepSlider(
              label: 'Across',
              stops: [
                for (var count = fewest; count <= most; count++)
                  '$count across',
              ],
              index: now.clamp(fewest, most) - fewest,
              onChanged: display.auto ? null : (stop) => onCount(fewest + stop),
            ),
          ),
        ],
      ),
    );
  }
}

/// How tall a row of the list is.
class RowHeightGroup extends StatelessWidget {
  const RowHeightGroup({super.key, required this.height, required this.onPick});

  final RowHeight height;
  final ValueChanged<RowHeight> onPick;

  @override
  Widget build(BuildContext context) => PanelGroup(
    title: 'Row height',
    child: _Choices(
      values: RowHeight.values,
      picked: height,
      labelOf: formatRowHeight,
      onPick: onPick,
    ),
  );
}

/// A row of keys to pick one from, sharing the width.
class _Choices<T> extends StatelessWidget {
  const _Choices({
    required this.values,
    required this.picked,
    required this.labelOf,
    required this.onPick,
  });

  final List<T> values;
  final T picked;
  final String Function(T value) labelOf;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) => Row(
    spacing: Tokens.space2,
    children: [
      for (final value in values)
        Expanded(
          child: ChoiceKey(
            label: labelOf(value),
            on: value == picked,
            onPressed: () => onPick(value),
          ),
        ),
    ],
  );
}
