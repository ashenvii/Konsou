import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/count_badge.dart';
import '../../components/panel_column.dart';
import '../../components/hairline.dart';
import '../../components/one_line_text.dart';
import '../../components/page_frame.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_dropdown.dart';
import 'filter_field_control.dart';

/// The bar the Filter key opens under the Library's heading: a labelled
/// dropdown for Airing, Type, Genre, Year and Your score, More for the rest,
/// and Clear all once anything is set. It keeps one line, the dropdowns
/// narrowing in a narrow window.
class LibraryFilterBar extends StatelessWidget {
  const LibraryFilterBar({
    super.key,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onRange,
    required this.onClear,
    required this.onClearAll,
  });

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  static TextStyle _label(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);

  /// How tall the bar is at this text size.
  static double heightFor(TextScaler textScaler) =>
      Tokens.space1 +
      textScaler.scale(Tokens.text1) +
      Tokens.besideGap +
      Tokens.controlHeight +
      Tokens.space3;

  Widget _control(FilterField field, {bool chips = false}) =>
      FilterFieldControl(
        field: field,
        rows: rows,
        filter: filter,
        onToggle: onToggle,
        onRange: onRange,
        chips: chips,
      );

  Widget _column(String label, Widget dropdown) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OneLineText(label, style: _label(Tokens.inkMuted)),
      const SizedBox(height: Tokens.besideGap),
      dropdown,
    ],
  );

  @override
  Widget build(BuildContext context) {
    final moreOn = moreFilters.where(filter.isOn).length;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        PageFrame.content.left,
        Tokens.space1,
        PageFrame.content.right,
        Tokens.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final field in mainFilters) ...[
            Flexible(
              child: SizedBox(
                width: FilterDropdown.fullWidth,
                child: _column(
                  formatFilterField(field),
                  FilterDropdown(
                    width: double.infinity,
                    label: formatFilterField(field),
                    summary: formatFilterSummary(filter, field),
                    on: filter.isOn(field),
                    panel: (context) => _FieldPanel(
                      control: _control(field),
                      clearLabel: 'Clear ${formatFilterField(field)}',
                      onClear: () => onClear(field),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Tokens.space2),
          ],
          // More's column has no label, but keeps the dropdowns' line
          _column(
            '',
            FilterDropdown(
              label: 'More filters',
              summary: moreOn == 0 ? null : '$moreOn on',
              on: moreOn > 0,
              width: null,
              content: (color) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.sliders, size: Tokens.text2, color: color),
                  const SizedBox(width: Tokens.space2),
                  OneLineText(
                    'More',
                    style: AppText.label(color, size: Tokens.text1),
                  ),
                  if (moreOn > 0) ...[
                    const SizedBox(width: Tokens.space2),
                    CountBadge(moreOn, onAccent: true),
                  ],
                ],
              ),
              panel: (context) => PanelColumn(
                children: [
                  for (final (index, field) in moreFilters.indexed) ...[
                    if (index > 0) const Hairline(),
                    _MoreHeading(
                      name: formatFilterField(field),
                      summary: filter.isOn(field)
                          ? formatFilterSummary(filter, field)
                          : null,
                    ),
                    _control(field, chips: true),
                  ],
                ],
              ),
            ),
          ),
          if (!filter.isEmpty) ...[
            const SizedBox(width: Tokens.space3),
            SizedBox(
              height: Tokens.controlHeight,
              child: Center(
                child: TextAction(
                  label: 'Clear all',
                  quiet: true,
                  onPressed: onClearAll,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FieldPanel extends StatelessWidget {
  const _FieldPanel({
    required this.control,
    required this.clearLabel,
    required this.onClear,
  });

  final Widget control;
  final String clearLabel;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return PanelColumn(
      children: [
        control,
        const Hairline(),
        AppMenu(
          panel: false,
          entries: [MenuEntry(label: clearLabel, onPressed: onClear)],
        ),
      ],
    );
  }
}

class _MoreHeading extends StatelessWidget {
  const _MoreHeading({required this.name, required this.summary});

  final String name;
  final String? summary;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space3,
        Tokens.space3,
        Tokens.space3,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: OneLineText(
              name,
              style: AppText.label(Tokens.ink, size: Tokens.text1),
            ),
          ),
          if (summary != null)
            OneLineText(
              summary!,
              style: AppText.tally(Tokens.inkSoft, size: Tokens.text1),
            ),
        ],
      ),
    );
  }
}
