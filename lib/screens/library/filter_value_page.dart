import 'package:flutter/widgets.dart';

import '../../components/back_guard.dart';
import '../../components/check_row.dart';
import '../../components/close_on_escape.dart';
import '../../components/find_field.dart';
import '../../components/icon_square_button.dart';
import '../../components/one_line_text.dart';
import '../../components/panel_head.dart';
import '../../components/row_glide.dart';
import '../../components/smooth_scroll.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/count_format.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'filter_values.dart';

/// A filter with values without end, Genre or Studio, on a page of its own
/// over the filters: the way back, a find box, then every value as a checkbox
/// with how many titles it would show. The list has the whole height, so
/// nothing scrolls inside something else that scrolls.
class FilterValuePage extends StatefulWidget {
  const FilterValuePage({
    super.key,
    required this.field,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onClear,
    required this.onBack,
    this.trailing,
    this.autofocus = true,
    this.offer = libraryOffer,
  });

  final FilterField field;

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final ValueChanged<String> onToggle;
  final VoidCallback onClear;
  final VoidCallback onBack;

  /// Puts the keyboard in the find box at once. Off on a phone, where its
  /// keyboard would cover the list.
  final bool autofocus;

  final FilterOffer offer;

  /// As [PanelHead.trailing].
  final Widget? trailing;

  @override
  State<FilterValuePage> createState() => _FilterValuePageState();
}

class _FilterValuePageState extends State<FilterValuePage> {
  var _query = '';

  // it moves into the list where the page is low, and keeps its words there
  final _heading = GlobalKey();

  // the least height the heading leaves the list room in
  static const _roomy = Tokens.touchTarget * 5;

  // while the details are still coming in, the list is not whole yet
  String _note(int found, int all) {
    if (!widget.offer.counts) {
      return '${formatCount(found)} of ${formatCount(all)}';
    }
    final facts = countGenreFacts(widget.rows);
    return facts.saved == facts.linked
        ? '${formatCount(found)} of ${formatCount(all)}'
        : 'So far for ${formatCount(facts.saved)} of '
              '${formatCountOf(facts.linked, 'title')}';
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final values = widget.offer.listValues(widget.rows, widget.filter, field);
    final picked = widget.filter.pickedIn(field);
    final query = foldTitle(_query);
    final found = [
      for (final value in values)
        if (query.isEmpty || foldTitle(value.value).contains(query)) value,
    ];
    final name = formatFilterField(field);
    return BackGuard(
      onBack: widget.onBack,
      child: CloseOnEscape(
        onClose: widget.onBack,
        child: LayoutBuilder(
          builder: (context, room) {
            final isLow = room.maxHeight < _roomy;
            final heading = Column(
              key: _heading,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelHead(
                  title: name,
                  action: 'Clear',
                  onAction: picked.isEmpty ? null : widget.onClear,
                  leading: IconSquareButton(
                    icon: AppIcons.chevronLeft,
                    label: 'Back to all filters',
                    flat: true,
                    onPressed: widget.onBack,
                  ),
                  trailing: widget.trailing,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Tokens.space3,
                    Tokens.space3,
                    Tokens.space3,
                    Tokens.space2,
                  ),
                  child: FindField(
                    initial: _query,
                    hint: 'Find ${name.toLowerCase()}',
                    width: double.infinity,
                    closeWhenEmpty: false,
                    // seen on the panel's own shade
                    fill: Tokens.ground,
                    autofocus: widget.autofocus,
                    onChanged: (text) => setState(() => _query = text),
                    onClose: widget.onBack,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Tokens.space4,
                  ),
                  child: OneLineText(
                    _note(found.length, values.length),
                    style: AppText.caption(Tokens.inkMuted),
                  ),
                ),
                const SizedBox(height: Tokens.space2),
              ],
            );
            final nothing = Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: Tokens.space4,
                vertical: Tokens.space2,
              ),
              child: Text(
                values.isEmpty
                    ? 'No ${name.toLowerCase()} saved yet.'
                    : 'Nothing matches.',
                style: AppText.label(Tokens.inkSoft),
              ),
            );
            final over = [if (isLow) heading, if (found.isEmpty) nothing];
            final list = RowGlideScope(
              inset: RowGlideScope.panelInset,
              child: SmoothScroll(
                // a new search starts at the top
                restart: query,
                builder: (context, controller) => ListView.builder(
                  controller: controller,
                  padding: const EdgeInsets.only(bottom: Tokens.space2),
                  itemCount: over.length + found.length,
                  itemBuilder: (context, index) {
                    if (index < over.length) return over[index];
                    final (:value, :count) = found[index - over.length];
                    return CheckRow(
                      key: ValueKey(value),
                      label: value,
                      count: count,
                      inset: true,
                      checked: picked.contains(value),
                      onPressed:
                          FilterValues.canToggle(
                            count,
                            on: picked.contains(value),
                          )
                          ? () => widget.onToggle(value)
                          : null,
                    );
                  },
                ),
              ),
            );
            return isLow
                ? list
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      Expanded(child: list),
                    ],
                  );
          },
        ),
      ),
    );
  }
}
