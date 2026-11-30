import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/measure_text.dart';
import '../../components/pressable.dart';
import '../../components/text_action.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_filter.dart';

/// The filters that are on, as one line under the Library's heading: each a
/// pop chip naming it, with an X that takes it off, then Clear all. It is
/// shown only while it fits on one line ([widthFor]); past that the Filter
/// key carries the count and an X instead.
class FiltersOnLine extends StatelessWidget {
  const FiltersOnLine({
    super.key,
    required this.filter,
    required this.onClear,
    required this.onClearAll,
  });

  final LibraryFilter filter;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  /// How much room it takes under the heading.
  static const height = Tokens.controlHeight + Tokens.space2;

  static const _gap = Tokens.besideGap;

  static final _decoration = choiceDecoration(on: true, lit: false);

  static TextStyle _style(Color color) => AppText.caption(color);

  static String _text(LibraryFilter filter, FilterField field) =>
      '${formatFilterField(field)}: ${formatFilterSummary(filter, field)}';

  /// How wide the line is at this text size, all on one line.
  static double widthFor(LibraryFilter filter, TextScaler textScaler) {
    var width = TextAction.widthFor('Clear all', textScaler);
    for (final field in FilterField.values.where(filter.isOn)) {
      final text = measureText(
        _text(filter, field),
        _style(Tokens.onPop),
        textScaler: textScaler,
      ).width.ceilToDouble();
      // a chip's border sits outside its padding
      width +=
          _decoration.padding.horizontal +
          Tokens.space2 +
          text +
          Tokens.chipHeight +
          _gap;
    }
    return width;
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topLeft,
      child: SizedBox(
        height: Tokens.controlHeight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final field in FilterField.values.where(filter.isOn)) ...[
              _Chip(
                text: _text(filter, field),
                name: formatFilterField(field),
                onClear: () => onClear(field),
              ),
              const SizedBox(width: _gap),
            ],
            TextAction(label: 'Clear all', quiet: true, onPressed: onClearAll),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.name, required this.onClear});

  final String text;
  final String name;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Tokens.chipHeight,
      padding: const EdgeInsets.only(left: Tokens.space2),
      decoration: FiltersOnLine._decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CapCenteredText(text, style: FiltersOnLine._style(Tokens.onPop)),
          Pressable(
            label: 'Remove $name',
            onPressed: onClear,
            builder: (context, state) => const SizedBox.square(
              dimension: Tokens.chipHeight,
              child: Center(
                child: AppIcon(
                  AppIcons.close,
                  size: Tokens.text1,
                  color: Tokens.onPop,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
