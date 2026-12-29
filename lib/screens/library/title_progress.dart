import 'package:flutter/widgets.dart';

import '../../components/season_tag.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';
import 'episode_bar.dart';
import 'episode_count.dart';
import 'list_columns.dart';

/// How far a Library title is, in a list row's Episodes column: the bar, a
/// franchise's season, then the count at the right. Each has a place of its
/// own, so the bars end and the numbers line up down the whole list.
class TitleProgress extends StatelessWidget {
  const TitleProgress(this.row, {super.key});

  final LibraryRow row;

  static const double _seasonRoom = Tokens.space5 + Tokens.space2;

  /// Two counts of four digits.
  static const double _countRoom = Tokens.space5 * 4;

  @override
  Widget build(BuildContext context) {
    final grow = ListColumns.growFor(MediaQuery.textScalerOf(context));
    return Row(
      children: [
        Expanded(child: EpisodeBar(row)),
        const SizedBox(width: Tokens.space2),
        SizedBox(
          width: _seasonRoom * grow,
          child: switch (row.seasonNumber) {
            final season? => FittedBox(
              fit: BoxFit.scaleDown,
              child: SeasonTag(season),
            ),
            null => null,
          },
        ),
        SizedBox(
          width: _countRoom * grow,
          child: Align(
            alignment: Alignment.centerRight,
            child: EpisodeCount(row, plate: Tokens.ground),
          ),
        ),
      ],
    );
  }
}
