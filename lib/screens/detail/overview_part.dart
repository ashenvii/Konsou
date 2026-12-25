import 'package:flutter/widgets.dart';

import '../../components/held_lines.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_details.dart';
import 'detail_heading.dart';
import 'detail_section.dart';
import 'readable_width.dart';

/// What the title is about: MAL's synopsis, whole, in a column of readable
/// width, then the background quieter under it, then the user's note when
/// there is one. The title's facts are in the facts column beside it.
class OverviewPart extends StatelessWidget {
  const OverviewPart({
    super.key,
    required this.details,
    required this.hidden,
    required this.fetching,
    this.note,
  });

  final TitleDetails details;

  /// Streamer mode on an adult title: MAL's texts are not shown.
  final bool hidden;

  /// The full details are on their way, so a missing part may still come.
  final bool fetching;

  /// The user's note on the title, when it is on the list and has one.
  final String? note;

  /// Whether it has anything to show: a synopsis or background, the
  /// user's note, or details still on their way.
  static bool hasAny(
    TitleDetails details, {
    required bool fetching,
    String? note,
  }) =>
      fetching ||
      details.synopsis != null ||
      details.background != null ||
      (note != null && note.isNotEmpty);

  /// How many lines wait as skeletons while the text is on its way.
  static const lines = 3;

  @override
  Widget build(BuildContext context) {
    final synopsis = details.synopsis;
    final background = details.background;
    final note = this.note;
    final blocks = [
      if (hidden)
        const _Prose('Synopsis hidden in Streamer mode', Tokens.inkMuted)
      else if (synopsis != null)
        _Prose(synopsis, Tokens.inkSoft)
      else if (fetching)
        HeldLines(
          '',
          style: AppText.prose(Tokens.inkSoft),
          lines: lines,
          loading: true,
        ),
      if (background != null && !hidden) _Prose(background, Tokens.inkMuted),
      if (note != null && note.isNotEmpty) _YourNote(note),
    ];
    return DetailSection(
      title: 'About',
      child: ReadableWidth(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, block) in blocks.indexed) ...[
              if (i > 0) const SizedBox(height: Tokens.space4),
              block,
            ],
          ],
        ),
      ),
    );
  }
}

/// Running text, its paragraphs a step apart rather than a whole empty line.
class _Prose extends StatelessWidget {
  const _Prose(this.text, this.color);

  final String text;
  final Color color;

  static final _paragraphs = RegExp(r'\s*\n\s*\n\s*');

  @override
  Widget build(BuildContext context) {
    final style = AppText.prose(color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, part) in text.trim().split(_paragraphs).indexed) ...[
          if (i > 0) const SizedBox(height: Tokens.space3),
          Text(part, style: style),
        ],
      ],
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
