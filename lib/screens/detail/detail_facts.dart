import 'package:flutter/widgets.dart';

import '../../components/hairline.dart';
import '../../components/tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/title_details.dart';

/// The title's facts as MAL's own page lists them: one line each, the label
/// at the left and its value at the right, a hairline between them, then
/// the genres as tags. On a wide window it is the column at the left of the
/// Detail body; on a phone width it comes first in the one column.
class DetailFacts extends StatelessWidget {
  const DetailFacts(this.details, {super.key});

  final TitleDetails details;

  // the most of the column a label takes
  static const _labelWidest = Tokens.detailFactsWidth * 0.4;

  static bool hasAny(TitleDetails details) =>
      listFacts(details).isNotEmpty || details.genres.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final rows = listFacts(details);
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
                    child: Text(text, textAlign: TextAlign.right, style: value),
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
        ],
      ),
    );
  }
}
