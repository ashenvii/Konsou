import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../app/providers.dart';
import '../../components/cover_image.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/hover_mark.dart';
import '../../components/page_frame.dart';
import '../../components/pressable.dart';
import '../../components/skeleton_lines.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import '../../library/quick_search.dart';
import '../../library/row_labels.dart';
import 'found_title.dart';

/// A title of Top 10: its place, cover, name, what it is, MAL's score with how
/// many people have it, and the plus. The first place is garnet.
class RankRow extends StatelessWidget {
  const RankRow({
    super.key,
    required this.place,
    required this.row,
    required this.onOpen,
  });

  /// From 1.
  final int place;

  /// Null while the list is on its way.
  final QuickRow? row;
  final ValueChanged<QuickRow> onOpen;

  static double get _coverWidth =>
      TouchTarget.active ? Tokens.rankCoverPhoneWidth : Tokens.rankCoverWidth;

  static Rect _coverOf(Rect item) {
    final height = CoverImage.heightFor(_coverWidth);
    return Rect.fromLTWH(
      item.left + PageFrame.edge + Tokens.rankNumberWidth + Tokens.space3,
      item.top + (item.height - height) / 2,
      _coverWidth,
      height,
    );
  }

  @override
  Widget build(BuildContext context) {
    final row = this.row;
    if (row == null) {
      return _layOut(
        cover: CoverImage(width: _coverWidth, loading: true),
        words: const SkeletonLines(),
      );
    }
    return FoundTitle(
      row: row,
      onOpen: onOpen,
      coverOf: _coverOf,
      builder: (context, view) => Pressable(
        label: '$place. ${view.name}',
        corners: BorderRadius.zero,
        onPressed: () => onOpen(row),
        builder: (context, state) => HoverMark(
          on: state.hovered || state.focused || view.held,
          child: _layOut(
            cover: ClipRRect(
              borderRadius: Tokens.coverCorners,
              child: CoverView(
                malId: row.malId,
                width: _coverWidth,
                pictureUrl: row.pictureUrl,
                lane: Lane.page,
              ),
            ),
            words: _Words(row: row, name: view.name),
            mark: view.mark,
          ),
        ),
      ),
    );
  }

  Widget _layOut({
    required Widget cover,
    required Widget words,
    Widget? mark,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(
      PageFrame.edge,
      Tokens.space2,
      PageFrame.edge - TouchTarget.overhang,
      Tokens.space2,
    ),
    child: Row(
      children: [
        SizedBox(
          width: Tokens.rankNumberWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '$place',
              style: AppText.tally(
                place == 1 ? Tokens.pop : Tokens.ink,
                size: Tokens.text5,
              ),
            ),
          ),
        ),
        const SizedBox(width: Tokens.space3),
        cover,
        const SizedBox(width: Tokens.space3),
        Expanded(child: words),
        const SizedBox(width: Tokens.space2),
        ?mark,
      ],
    ),
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.row, required this.name});

  final QuickRow row;
  final String name;

  @override
  Widget build(BuildContext context) {
    final small = AppText.caption(Tokens.inkMuted).wrapped;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Tokens.space1,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppText.label(Tokens.ink, bold: true).wrapped,
        ),
        OneLineText(
          joinParts([
            row.line,
            if (row.episodes case final count?) formatEpisodes(count),
          ]),
          style: small,
        ),
        Row(
          children: [
            MalScoreLine(score: row.malScore),
            if (row.page?.members case final members?) ...[
              const SizedBox(width: Tokens.space2),
              Flexible(
                child: OneLineText(
                  '${formatCount(members)} people',
                  style: small,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
