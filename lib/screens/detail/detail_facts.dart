import 'package:flutter/widgets.dart';

import '../../components/hairline.dart';
import '../../components/skeleton_line.dart';
import '../../components/tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/missing_info.dart';
import '../../detail/title_details.dart';

/// The title's facts as MAL's own page lists them: one line each, the label
/// at the left and its value at the right, a hairline between them, then
/// the genres as tags. A fact on its way is a skeleton in its row; the ones
/// that are missing share one quiet line at the foot. On a wide window it is the column at the left of the
/// Detail body; on a phone width it comes first in the one column.
class DetailFacts extends StatelessWidget {
  const DetailFacts(this.details, {super.key, this.load = DetailsLoad.loaded});

  final TitleDetails details;
  final DetailsLoad load;

  // the most of the column a label takes
  static const _labelWidest = Tokens.detailFactsWidth * 0.4;

  @override
  Widget build(BuildContext context) {
    final loading = load == DetailsLoad.loading;
    final rows = [
      for (final fact in listFacts(details))
        if (fact.$2 != null || loading) fact,
    ];
    final missing = describeMissingFacts(details, load);
    final label = AppText.caption(Tokens.inkMuted).wrapped;
    final value = AppText.caption(Tokens.inkSoft).wrapped;
    return Semantics(
      container: true,
      label: 'Facts',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (name, text)) in rows.indexed) ...[
            if (i > 0) const Hairline(),
            Padding(
              // the first line starts at the column's top, level with the
              // first line of the part beside it
              padding: EdgeInsets.only(
                top: i > 0 ? Tokens.space2 : 0,
                bottom: Tokens.space2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // under very large text the label wraps rather than
                  // squeezing its value out
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _labelWidest),
                    child: Text(name, style: label),
                  ),
                  const SizedBox(width: Tokens.space3),
                  Expanded(
                    child: text == null
                        ? const Align(
                            alignment: Alignment.centerRight,
                            child: SizedBox(
                              width: _labelWidest,
                              child: SkeletonLine.full(size: Tokens.text1),
                            ),
                          )
                        : Text(text, textAlign: TextAlign.right, style: value),
                  ),
                ],
              ),
            ),
          ],
          if (details.genres.isNotEmpty) ...[
            if (rows.isNotEmpty) const SizedBox(height: Tokens.space3),
            Wrap(
              spacing: Tokens.space2,
              runSpacing: Tokens.space2,
              children: [for (final genre in details.genres) Tag(genre)],
            ),
          ],
          if (missing != null) ...[
            if (rows.isNotEmpty || details.genres.isNotEmpty)
              const SizedBox(height: Tokens.space3),
            Text(missing, style: label),
          ],
        ],
      ),
    );
  }
}
