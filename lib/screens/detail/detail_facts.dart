import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/skeleton_line.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/missing_info.dart';
import '../../detail/title_details.dart';
import 'detail_heading.dart';

/// The title's facts in small groups, each fact a line with its label at the
/// left and its value beside it. A fact on its way is a skeleton in its row;
/// a group with nothing to say is left out, and what is missing shares one
/// quiet line at the foot. On a wide window it is the column at the right of
/// the Detail body; on a phone width it comes after the synopsis.
class DetailFacts extends StatelessWidget {
  const DetailFacts(
    this.details, {
    super.key,
    this.load = DetailsLoad.loaded,
    this.hidden = false,
  });

  final TitleDetails details;
  final DetailsLoad load;

  /// Streamer mode on an adult title: its other names are left out.
  final bool hidden;

  // every value starts on one line down the column; larger text widens the
  // labels, up to half of it, so none breaks inside a word
  static double _labelWidthFor(BuildContext context) => min(
    MediaQuery.textScalerOf(context).scale(Tokens.detailFactsWidth * 0.36),
    Tokens.detailFactsWidth / 2,
  );

  @override
  Widget build(BuildContext context) {
    final loading = load == DetailsLoad.loading;
    final groups = [
      for (final (title, facts) in groupFacts(details, names: !hidden))
        (
          title,
          [
            for (final fact in facts)
              if (fact.$2 != null || loading) fact,
          ],
        ),
    ].where((group) => group.$2.isNotEmpty).toList();
    final missing = describeMissingFacts(details, load);
    final labelWidth = _labelWidthFor(context);
    return Semantics(
      container: true,
      label: 'Facts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (title, facts)) in groups.indexed) ...[
            if (i > 0) const SizedBox(height: Tokens.space5),
            DetailHeading(title),
            for (final (name, text) in facts)
              Padding(
                padding: const EdgeInsets.only(top: Tokens.space3),
                child: _row(name, text, labelWidth),
              ),
          ],
          if (missing != null) ...[
            if (groups.isNotEmpty) const SizedBox(height: Tokens.space5),
            Text(missing, style: AppText.caption(Tokens.inkMuted).wrapped),
          ],
        ],
      ),
    );
  }

  Widget _row(String name, String? text, double labelWidth) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: labelWidth,
        child: Text(name, style: AppText.paragraph(Tokens.inkMuted)),
      ),
      const SizedBox(width: Tokens.space3),
      Expanded(
        child: text == null
            ? const SkeletonLine.full()
            : Text(text, style: AppText.paragraph(Tokens.ink)),
      ),
    ],
  );
}
