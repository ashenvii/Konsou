import 'package:flutter/widgets.dart';

import '../../app/shown_name.dart';
import '../../components/cover_image.dart';
import '../../components/hover_mark.dart';
import '../../components/page_frame.dart';
import '../../components/row_titles.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/row_labels.dart';
import '../../library/watching_titles.dart';
import '../library/episode_bar.dart';
import 'watching_end.dart';
import 'watching_item.dart';

/// A title of Watching as a row: its cover, its name, how far it is or when
/// the next episode comes, and what can be done about it at the end.
class WatchingRow extends WatchingItem {
  const WatchingRow({
    super.key,
    required super.title,
    required super.now,
    required super.onOpen,
  });

  @override
  Rect findCover(BuildContext context, Rect item) => CoverImage.placeIn(
    item,
    left: PageFrame.edge,
    width: Tokens.listCoverWidth,
  );

  @override
  Widget buildItem(BuildContext context, WatchingItemView view) {
    final (lit: _, openPanel: _, :finish, :stars) = view;
    final waits =
        title.place == WatchingPlace.coming ||
        title.place == WatchingPlace.undated;
    return HoverMark(
      on: view.lit,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          PageFrame.edge,
          Tokens.space2,
          // the square key is hit past its drawn edge
          PageFrame.edge -
              (title.place == WatchingPlace.seen ? TouchTarget.overhang : 0),
          Tokens.space2,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                buildCover(Tokens.listCoverWidth),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(child: _words(waits: waits)),
                      if (finish != null) ...[
                        const SizedBox(height: Tokens.space1),
                        finish,
                      ],
                    ],
                  ),
                ),
                if (finish == null) ...[
                  const SizedBox(width: Tokens.space3),
                  WatchingEnd(title: title, now: now, onPanel: view.openPanel),
                ],
              ],
            ),
            if (stars != null) ...[
              const SizedBox(height: Tokens.space1),
              stars,
            ],
          ],
        ),
      ),
    );
  }

  Widget _words({required bool waits}) {
    final row = title.row;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ShownName(
          malId: row.malId,
          name: row.name,
          builder: (name) => RowTitles(
            name: formatTitle(name),
            nameLines: 2,
            line: buildSmallLine(Tokens.ground, waits: waits),
          ),
        ),
        if (!waits && !finished) ...[
          const SizedBox(height: Tokens.space2),
          EpisodeBar(row),
        ],
      ],
    );
  }
}
