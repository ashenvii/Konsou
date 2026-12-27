import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/discover_providers.dart';
import '../../app/providers.dart';
import '../../components/card_name.dart';
import '../../components/cover_image.dart';
import '../../components/hover_mark.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../components/skeleton_line.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import 'found_title.dart';

/// A title on Discover as a card: its cover with the plus in the corner, the
/// name on two lines, then MAL's score and the type and year.
class FoundCard extends StatelessWidget {
  const FoundCard({
    super.key,
    required this.row,
    required this.width,
    required this.onOpen,
    this.line,
  });

  final QuickRow row;
  final double width;
  final ValueChanged<QuickRow> onOpen;

  /// What stands beside the score in place of the type and year.
  final String? line;

  /// From the card's top to where a shelf's arrows stand, level with the
  /// middle of the covers.
  static double arrowTop(double width) =>
      (CoverImage.heightFor(width) - TouchTarget.keyHeight) / 2;

  @override
  Widget build(BuildContext context) => FoundTitle(
    row: row,
    onOpen: onOpen,
    builder: (context, view) {
      final loading = isLoadingRow(row);
      return Stack(
        children: [
          Pressable(
            label: 'Open ${view.name}',
            corners: Tokens.coverCorners,
            onPressed: () => onOpen(row),
            builder: (context, state) => _CardShape(
              cover: HoverMark(
                on: state.hovered || state.focused || view.held,
                corners: Tokens.coverCorners,
                child: ClipRRect(
                  borderRadius: Tokens.coverCorners,
                  child: CoverView(
                    malId: row.malId,
                    width: width,
                    pictureUrl: row.pictureUrl,
                    lane: Lane.page,
                  ),
                ),
              ),
              name: CardName(view.name),
              line: loading
                  ? const SkeletonLine(size: Tokens.text1)
                  : _facts(view.row, line ?? row.line),
            ),
          ),
          Positioned(
            top: Tokens.space2 - TouchTarget.overhang,
            right: Tokens.space2 - TouchTarget.overhang,
            child: view.mark,
          ),
        ],
      );
    },
  );

  static Widget _facts(QuickRow row, String line) => Row(
    children: [
      if (row.malScore != null) ...[
        MalScoreLine(score: row.malScore),
        const SizedBox(width: Tokens.space2),
      ],
      Flexible(
        child: OneLineText(line, style: AppText.caption(Tokens.inkMuted)),
      ),
    ],
  );
}

/// A [FoundCard]'s place while its title is on its way.
class FoundCardSkeleton extends StatelessWidget {
  const FoundCardSkeleton({super.key, required this.width});

  final double width;

  @override
  Widget build(BuildContext context) => _CardShape(
    cover: CoverImage(width: width, loading: true),
    name: const CardName('', loading: true),
    line: const SkeletonLine(size: Tokens.text1),
  );
}

class _CardShape extends StatelessWidget {
  const _CardShape({
    required this.cover,
    required this.name,
    required this.line,
  });

  final Widget cover;
  final Widget name;
  final Widget line;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      cover,
      const SizedBox(height: Tokens.space2),
      name,
      SizedBox(
        height: MediaQuery.textScalerOf(context).scale(Tokens.cardLineHeight),
        child: Align(alignment: Alignment.centerLeft, child: line),
      ),
    ],
  );
}
