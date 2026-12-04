import 'package:flutter/widgets.dart';

import '../../components/fact_row.dart';
import '../../components/hairline.dart';
import '../../components/held_lines.dart';
import '../../components/measure_text.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/title_details.dart';
import 'detail_frame.dart';
import 'detail_heading.dart';
import 'detail_section.dart';
import 'readable_width.dart';

/// What MAL says about the title: the synopsis cut to three lines in a
/// column of readable width, then the user's note when there is one. More
/// opens the rest of the synopsis, the background and the title's facts in
/// named groups, side by side across the page; Less folds them again. With
/// no synopsis to fold them into, the background and facts show as they are.
class OverviewPart extends StatefulWidget {
  const OverviewPart({
    super.key,
    required this.details,
    required this.hidden,
    required this.fetching,
    this.note,
  });

  final TitleDetails details;

  /// Streamer mode on an adult title: the synopsis is not shown.
  final bool hidden;

  /// The full details are on their way, so a missing part may still come.
  final bool fetching;

  /// The user's note on the title, when it is on the list and has one.
  final String? note;

  /// Whether it has anything to show: a synopsis or background, the
  /// user's note, a fact, or details still on their way.
  static bool hasAny(
    TitleDetails details, {
    required bool fetching,
    String? note,
  }) =>
      fetching ||
      details.synopsis != null ||
      details.background != null ||
      (note != null && note.isNotEmpty) ||
      details.otherNames.isNotEmpty ||
      groupInfoRows(details).isNotEmpty;

  static const lines = 3;

  @override
  State<OverviewPart> createState() => _OverviewPartState();
}

class _OverviewPartState extends State<OverviewPart> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final details = widget.details;
    final synopsis = widget.hidden ? null : details.synopsis;
    final background = details.background;
    final note = widget.note;
    final style = AppText.paragraph(Tokens.inkSoft);
    final backgroundText = background == null
        ? null
        : Text(background, style: AppText.paragraph(Tokens.inkMuted));
    final facts = _Facts.groupsOf(details);

    // right under the section bar, whose Overview names it: no heading
    return DetailSection(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final folds = synopsis != null;
          final cut =
              folds &&
              measureText(
                synopsis,
                style,
                textScaler: MediaQuery.textScalerOf(context),
                maxLines: OverviewPart.lines,
                maxWidth: constraints.maxWidth.clamp(0, Tokens.detailTextWidth),
              ).cut;
          final hides =
              folds && (cut || backgroundText != null || facts.isNotEmpty);
          final shown = !folds || _open;
          final shut = hides && !_open;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReadableWidth(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.hidden)
                      Text(
                        'Synopsis hidden in Streamer mode',
                        style: AppText.paragraph(Tokens.inkMuted),
                      )
                    else if (synopsis != null)
                      Text(
                        synopsis,
                        style: style,
                        maxLines: shut ? OverviewPart.lines : null,
                        overflow: shut ? TextOverflow.ellipsis : null,
                      )
                    else if (widget.fetching)
                      HeldLines(
                        '',
                        style: style,
                        lines: OverviewPart.lines,
                        loading: true,
                      ),
                    if (backgroundText != null && shown) ...[
                      if (synopsis != null || widget.hidden)
                        const SizedBox(height: Tokens.space3),
                      backgroundText,
                    ],
                  ],
                ),
              ),
              if (facts.isNotEmpty && shown) ...[
                if (synopsis != null ||
                    backgroundText != null ||
                    widget.hidden ||
                    widget.fetching)
                  const SizedBox(height: Tokens.space4),
                _Facts(facts),
              ],
              if (hides) ...[
                // under the facts' panel Less needs a step more air
                SizedBox(
                  height: _open && facts.isNotEmpty
                      ? Tokens.space3
                      : Tokens.space2,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: _MoreKey(
                    open: _open,
                    onPressed: () => setState(() => _open = !_open),
                  ),
                ),
              ],
              if (note != null && note.isNotEmpty) ...[
                const SizedBox(height: Tokens.space4),
                ReadableWidth(child: _YourNote(note)),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// More or Less: bold ink over a faint underline, the line inked under the
/// pointer.
class _MoreKey extends StatelessWidget {
  const _MoreKey({required this.open, required this.onPressed});

  final bool open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: open ? 'Show less' : 'Show the whole synopsis and the facts',
      onPressed: onPressed,
      builder: (context, state) => Text(
        open ? 'Less' : 'More',
        style: AppText.label(Tokens.ink, bold: true).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: state.hovered || state.focused
              ? Tokens.ink
              : Tokens.line,
        ),
      ),
    );
  }
}

/// The user's note, set apart from MAL's text by a panel and a pop rule.
class _YourNote extends StatelessWidget {
  const _YourNote(this.note);

  final String note;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Tokens.panelFill,
        border: Border(
          left: BorderSide(color: Tokens.pop, width: Tokens.hoverEdge),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Tokens.space4 - Tokens.hoverEdge,
          Tokens.space3,
          Tokens.space4,
          Tokens.space3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const DetailHeading('Your note'),
            const SizedBox(height: Tokens.space2),
            Text(note, style: AppText.paragraph(Tokens.inkSoft)),
          ],
        ),
      ),
    );
  }
}

/// The title's facts in a quiet panel, in named groups as a wiki's infobox
/// has them: when it airs, where it comes from, and what else it is called.
/// The groups stand side by side where each has room, else one under the
/// other with a rule between.
class _Facts extends StatelessWidget {
  const _Facts(this.groups);

  final List<(String, Widget)> groups;

  // a group narrower than this wraps its values too often to read
  static const _groupMinWidth = Tokens.space5 * 10;
  static const _groupGap = Tokens.space5;

  static List<(String, Widget)> groupsOf(TitleDetails details) {
    final names = details.otherNames;
    return [
      for (final (name, rows) in groupInfoRows(details))
        (
          name,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (label, value) in rows) FactRow(label, value: value),
            ],
          ),
        ),
      if (names.isNotEmpty)
        (
          'Also known as',
          Text(names.join('\n'), style: AppText.paragraph(Tokens.inkSoft)),
        ),
    ];
  }

  Widget _group((String, Widget) group) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      DetailHeading(group.$1),
      const SizedBox(height: Tokens.space2),
      group.$2,
    ],
  );

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Tokens.raised,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space5,
          vertical: Tokens.space4,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final room = constraints.maxWidth;
            final across =
                !DetailFrame.isPhone(context) &&
                room >=
                    groups.length * _groupMinWidth +
                        (groups.length - 1) * _groupGap;
            if (across) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, group) in groups.indexed) ...[
                    if (i > 0) const SizedBox(width: _groupGap),
                    Expanded(child: _group(group)),
                  ],
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, group) in groups.indexed) ...[
                  if (i > 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: Tokens.space4),
                      child: Hairline(color: Tokens.surface),
                    ),
                  _group(group),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
