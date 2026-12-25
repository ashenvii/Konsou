import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'floating_panel.dart';
import 'group_heading.dart';
import 'one_line_text.dart';
import 'smooth_scroll.dart';
import '../library/earlier_titles.dart';
import '../library/entry_status.dart';
import 'app_button.dart';
import 'app_checkbox.dart';
import 'app_menu.dart';
import 'cap_centered_text.dart';
import 'menu_switcher.dart';
import 'text_action.dart';

/// Every word the earlier titles review shows, passed in from the app.
class EarlierReviewWords {
  const EarlierReviewWords({
    required this.heading,
    required this.extrasHeading,
    required this.notNow,
    required this.mark,
    required this.storiesHeading,
    required this.all,
    required this.none,
    required this.selected,
    required this.mediaType,
    required this.episodes,
    required this.status,
    required this.setTo,
  });

  final String heading;
  final String extrasHeading;
  final String notNow;
  final String Function(int count) mark;

  final String storiesHeading;
  final String all;
  final String none;
  final String Function(int count, int total) selected;
  final String Function(String type) mediaType;
  final String Function(int count) episodes;
  final String Function(String? stored) status;

  /// The label before the status picker.
  final String setTo;
}

const _bulkFrom = 4;

/// Lists earlier titles to mark as completed after a finish.
class EarlierReview extends StatefulWidget {
  const EarlierReview({
    super.key,
    required this.titles,
    required this.words,
    required this.onMark,
    required this.onNotNow,
    this.cover,
    this.names,
  });

  final Widget Function(EarlierTitle title, double width)? cover;

  /// A title's name as it may be shown, its own when null.
  final String Function(EarlierTitle title)? names;

  final List<EarlierTitle> titles;
  final EarlierReviewWords words;
  final void Function(List<EarlierTitle> chosen, EntryStatus status) onMark;
  final VoidCallback onNotNow;

  @override
  State<EarlierReview> createState() => _EarlierReviewState();
}

class _EarlierReviewState extends State<EarlierReview> {
  final _scroll = SmoothScrollController();

  // every status an earlier title can take; rewatching only means something
  // for a title already completed, so it is not offered here
  final _pickable = [
    for (final status in EntryStatus.values)
      if (status != EntryStatus.rewatching) status,
  ];

  EntryStatus _status = EntryStatus.completed;

  // answered once: a second press would leave the marks out of the Undo
  var _answered = false;

  void _answer(VoidCallback send) {
    if (_answered) return;
    _answered = true;
    send();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  late final Set<int> _ticked = {
    for (final title in widget.titles)
      if (!title.isExtra) title.malId,
  };

  void _tick(Iterable<EarlierTitle> titles, bool on) => setState(() {
    for (final title in titles) {
      on ? _ticked.add(title.malId) : _ticked.remove(title.malId);
    }
  });

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final titles = widget.titles;
    final stories = [
      for (final title in titles)
        if (!title.isExtra) title,
    ];
    final extras = [
      for (final title in titles)
        if (title.isExtra) title,
    ];
    final chosen = [
      for (final title in titles)
        if (_ticked.contains(title.malId)) title,
    ];
    Widget group(String heading, List<EarlierTitle> members) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            top: Tokens.space2,
            bottom: Tokens.space1,
          ),
          child: GroupHeading(heading, count: members.length),
        ),
        for (final title in members)
          _TitleRow(
            title: title,
            words: words,
            cover: widget.cover,
            name: widget.names?.call(title) ?? title.name,
            ticked: _ticked.contains(title.malId),
            completes: _status == EntryStatus.completed,
            onChanged: (on) => _tick([title], on),
          ),
      ],
    );
    return FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(words.heading, style: AppText.label(Tokens.ink, bold: true)),
            const SizedBox(height: Tokens.space1),
            Text(
              words.selected(chosen.length, titles.length),
              style: AppText.caption(Tokens.inkSoft),
            ),
            const SizedBox(height: Tokens.space2),
            Row(
              children: [
                CapCenteredText(
                  words.setTo,
                  style: AppText.label(Tokens.inkSoft),
                ),
                const SizedBox(width: Tokens.space2),
                MenuSwitcher(
                  current: _status.label,
                  style: AppText.label(Tokens.ink),
                  entries: [
                    for (final status in _pickable)
                      MenuEntry(
                        label: status.label,
                        selected: status == _status,
                        onPressed: () => setState(() => _status = status),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: Tokens.space2),
            Flexible(
              child: SingleChildScrollView(
                controller: _scroll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (stories.isNotEmpty)
                      group(words.storiesHeading, stories),
                    if (extras.isNotEmpty) group(words.extrasHeading, extras),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Tokens.space4),
            Row(
              children: [
                if (titles.length >= _bulkFrom) ...[
                  TextAction(
                    label: words.all,
                    quiet: true,
                    onPressed: chosen.length == titles.length
                        ? null
                        : () => _tick(titles, true),
                  ),
                  TextAction(
                    label: words.none,
                    quiet: true,
                    onPressed: chosen.isEmpty
                        ? null
                        : () => _tick(titles, false),
                  ),
                ],
                const Spacer(),
                TextAction(
                  label: words.notNow,
                  onPressed: () => _answer(widget.onNotNow),
                  quiet: true,
                ),
                const SizedBox(width: Tokens.space2),
                AppButton(
                  label: words.mark(chosen.length),
                  onPressed: chosen.isEmpty
                      ? null
                      : () => _answer(() => widget.onMark(chosen, _status)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    required this.title,
    required this.words,
    required this.name,
    required this.cover,
    required this.ticked,
    required this.completes,
    required this.onChanged,
  });

  final EarlierTitle title;
  final String name;
  final EarlierReviewWords words;
  final Widget Function(EarlierTitle title, double width)? cover;
  final bool ticked;
  final bool completes;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final episodes = title.episodes;
    final detail = joinParts([
      if (title.mediaType != null) words.mediaType(title.mediaType!),
      formatYear(title.startDate),
      if (episodes != null && episodes > 0) words.episodes(episodes),
      words.status(title.status),
    ]);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(!ticked),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Tokens.space2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppCheckbox(
                value: ticked ? CheckValue.checked : CheckValue.empty,
                onChanged: (value) => onChanged(value == CheckValue.checked),
                completes: completes,
                label: name,
              ),
              const SizedBox(width: Tokens.space3),
              if (cover != null) ...[
                cover!(title, Tokens.listCoverWidth),
                const SizedBox(width: Tokens.space3),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.paragraph(Tokens.ink),
                    ),
                    OneLineText(detail, style: AppText.caption(Tokens.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
