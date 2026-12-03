import 'package:flutter/widgets.dart';

import '../../components/held_lines.dart';
import '../../components/measure_text.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../components/fact_row.dart';
import '../../components/hairline.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/title_details.dart';
import 'detail_heading.dart';
import 'detail_section.dart';
import 'readable_width.dart';

/// What MAL says about the title: the synopsis cut to three lines, with
/// More to open the rest and the background, in a column of readable width,
/// then the user's note when there is one. Beside it when the window is
/// wide, else under it, a box of facts in named groups with the title's
/// other names.
class OverviewPart extends StatelessWidget {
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

  static const _factsWidth = Tokens.space5 * 14;

  // The text may shrink to this before the facts drop below it.
  static const _minTextWidth = Tokens.space5 * 15;

  static const _gap = Tokens.space5 + Tokens.space4;

  @override
  Widget build(BuildContext context) {
    final synopsis = details.synopsis;
    final background = details.background;
    final note = this.note;
    final backgroundText = background == null
        ? null
        : Text(background, style: AppText.paragraph(Tokens.inkMuted));
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hidden)
          Text(
            'Synopsis hidden in Streamer mode',
            style: AppText.paragraph(Tokens.inkMuted),
          )
        else if (synopsis != null)
          _Clamped(synopsis, rest: backgroundText)
        else if (fetching)
          HeldLines(
            '',
            style: AppText.paragraph(Tokens.inkSoft),
            lines: _Clamped.lines,
            loading: true,
          ),
        // with no synopsis to open, the background shows as it is
        if (backgroundText != null && (hidden || synopsis == null)) ...[
          const SizedBox(height: Tokens.space3),
          backgroundText,
        ],
        if (note != null && note.isNotEmpty) ...[
          const SizedBox(height: Tokens.space4),
          _YourNote(note),
        ],
      ],
    );
    final facts = _Facts(details);
    // right under the section bar, whose Overview names it: no heading
    return DetailSection(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide =
              constraints.maxWidth >= _minTextWidth + _gap + _factsWidth;
          if (!wide) {
            return ReadableWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  text,
                  const SizedBox(height: Tokens.space5),
                  facts,
                ],
              ),
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: ReadableWidth(child: text)),
              const SizedBox(width: _gap),
              SizedBox(width: _factsWidth, child: facts),
            ],
          );
        },
      ),
    );
  }
}

/// The user's note, set apart from MAL's text by a panel and a pop rule.
class _YourNote extends StatelessWidget {
  const _YourNote(this.note);

  final String note;

  static const _rule = 2.0;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Tokens.panelFill,
        border: Border(
          left: BorderSide(color: Tokens.pop, width: _rule),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          Tokens.space4 - _rule,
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

/// The title's facts in a quiet box, as a wiki's infobox groups them: when
/// it airs, where it comes from, and what else it is called.
class _Facts extends StatelessWidget {
  const _Facts(this.details);

  final TitleDetails details;

  @override
  Widget build(BuildContext context) {
    final names = details.otherNames;
    final groups = <(String, Widget)>[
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
    if (groups.isEmpty) return const SizedBox.shrink();
    return ColoredBox(
      color: Tokens.raised,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space5,
          vertical: Tokens.space4,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, (name, child)) in groups.indexed) ...[
              if (i > 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: Tokens.space4),
                  child: Hairline(color: Tokens.surface),
                ),
              DetailHeading(name),
              const SizedBox(height: Tokens.space2),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

/// Running text cut to three lines, with More to open the rest and [rest]
/// under it, and Less to cut it again. Text that fits with nothing under it
/// shows whole, with neither.
class _Clamped extends StatefulWidget {
  const _Clamped(this.text, {this.rest});

  final String text;

  /// Shown only once opened.
  final Widget? rest;

  static const lines = 3;

  @override
  State<_Clamped> createState() => _ClampedState();
}

class _ClampedState extends State<_Clamped> {
  var _open = false;

  @override
  Widget build(BuildContext context) {
    final style = AppText.paragraph(Tokens.inkSoft);
    final rest = widget.rest;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cut = measureText(
          widget.text,
          style,
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: _Clamped.lines,
          maxWidth: constraints.maxWidth,
        ).cut;
        final hides = cut || rest != null;
        final shut = hides && !_open;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              style: style,
              maxLines: shut ? _Clamped.lines : null,
              overflow: shut ? TextOverflow.ellipsis : null,
            ),
            if (_open && rest != null) ...[
              const SizedBox(height: Tokens.space3),
              rest,
            ],
            if (hides) ...[
              const SizedBox(height: Tokens.space2),
              Pressable(
                label: _open ? 'Show less' : 'Show the whole synopsis',
                onPressed: () => setState(() => _open = !_open),
                // bold ink over a faint underline, the line inked under the
                // pointer
                builder: (context, state) => Text(
                  _open ? 'Less' : 'More',
                  style: AppText.label(Tokens.ink, bold: true).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: state.hovered || state.focused
                        ? Tokens.ink
                        : Tokens.line,
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
