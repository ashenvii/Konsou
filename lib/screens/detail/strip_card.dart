import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../app/shown_name.dart';
import '../../components/card_foot.dart';
import '../../components/card_name.dart';
import '../../components/cover_image.dart';
import '../../components/cover_well.dart';
import '../../components/hover_mark.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/skeleton_swap.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/strip_title.dart';
import '../../components/skeleton_line.dart';
import '../../components/touch_target.dart';

/// A [title] in a strip on Detail: the cover in its well with the footer under
/// it, the name on two lines, MAL's score, then [state] in words.
class StripCard extends StatelessWidget {
  const StripCard({
    super.key,
    required this.title,
    required this.width,
    required this.state,
    this.pictureUrl,
    this.lit = false,
  });

  final StripTitle title;
  final double width;
  final String state;
  final String? pictureUrl;

  /// Hover or keyboard focus.
  final bool lit;

  /// From the card's top to the middle of its cover, less half an arrow, for
  /// a strip's arrows.
  static double arrowTop(double width) =>
      Tokens.wellPad +
      (CoverImage.heightFor(width - CoverWell.inset) - TouchTarget.keyHeight) /
          2;

  @override
  Widget build(BuildContext context) {
    final loading = title.isLoadingDetails;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // the cover alone lights: the words stand at the page's edge
        HoverMark(
          on: lit,
          corners: Tokens.wellCorners,
          child: CoverWell(
            // the state is the word under the name, so the footer is the
            // count
            foot: CardFoot(count: title.count),
            child: CoverView(
              lane: Lane.page,
              malId: title.malId,
              width: width - CoverWell.inset,
              pictureUrl: pictureUrl,
              loading: loading,
            ),
          ),
        ),
        const SizedBox(height: Tokens.space2),
        ShownName(
          malId: title.malId,
          name: title.name,
          builder: (name) => CardName(name, loading: title.name.isEmpty),
        ),
        const SizedBox(height: Tokens.space1),
        SkeletonSwap(
          loading: loading || title.isScorePending,
          skeleton: const SkeletonLine(size: Tokens.text1),
          child: MalScoreLine(score: title.malScore),
        ),
        const SizedBox(height: Tokens.space1),
        OneLineText(state, style: AppText.caption(Tokens.inkMuted, bold: true)),
        const SizedBox(height: Tokens.space2),
      ],
    );
  }
}
