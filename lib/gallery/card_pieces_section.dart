import 'package:flutter/widgets.dart';

import 'detail_parts_section.dart';
import '../components/card_foot.dart';
import '../components/key_cap.dart';
import '../components/mal_score_line.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/entry_status.dart';
import '../library/library_row.dart';
import '../library/row_labels.dart';
import '../screens/library/card_details.dart';
import '../screens/library/quick_panel.dart';

const _types = [
  'tv',
  'movie',
  'ova',
  'ona',
  'special',
  'tv_special',
  'music',
  'cm',
  'pv',
];

/// The pieces every card shares, each in its states: the footer as it sits
/// in the well under a cover, the type tag, and the MAL score line.
class CardPiecesSection extends StatelessWidget {
  const CardPiecesSection({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _samples(Tokens.space4, [
        _foot(
          'On your list',
          CardFoot(count: countCard(onList: true, watched: 9, total: 28)),
        ),
        _foot(
          'Long counts',
          CardFoot(count: countCard(onList: true, watched: 1071, total: 1100)),
        ),
        _foot(
          'Not on your list',
          CardFoot(count: countCard(onList: false, total: 12)),
        ),
        _foot('No total from MAL', CardFoot(count: countCard(onList: false))),
      ]),
      const SizedBox(height: Tokens.space5),
      _samples(Tokens.space3, [
        for (final type in _types) KeyCaps(formatType(type)),
      ]),
      const SizedBox(height: Tokens.space5),
      _samples(Tokens.space5, [
        const MalScoreLine(score: 9.29),
        const MalScoreLine(score: null),
      ]),
      const SizedBox(height: Tokens.space5),
      _popovers(),
    ],
  );
}

/// The quick panel, one height in every state: watching, a franchise, planned
/// with nothing watched, dropped, and a title with no MAL page.
Widget _popovers() => _samples(Tokens.space4, [
  for (final (status, details, seasons, notLinked) in [
    (EntryStatus.watching, sampleDetails, 1, false),
    (EntryStatus.completed, sampleDetails, 3, false),
    (EntryStatus.planned, sampleDetails, 1, false),
    (EntryStatus.dropped, sampleDetails, 1, false),
    (EntryStatus.onHold, null, 1, true),
  ])
    Builder(
      builder: (context) {
        final row = LibraryRow(
          current: LibraryEntry(
            entryId: 'gallery',
            name: details?.name ?? 'Saved name only',
            status: status,
            episodesWatched: status == EntryStatus.planned ? 0 : 9,
            episodes: 28,
            malScore: notLinked ? null : 9.29,
            malId: notLinked ? null : 52991,
            hasDetails: !notLinked,
            addedAt: 0,
            changedAt: 0,
          ),
          entryIds: [for (var i = 0; i < seasons; i++) 'gallery $i'],
          addedAt: 0,
          changedAt: 0,
          seasonsDone: seasons > 1 ? seasons : null,
          seasonsTotal: seasons > 1 ? seasons : null,
          seasonNumber: seasons > 1 ? seasons : null,
        );
        return QuickPanel(
          row: row,
          details: CardDetails.forRow(row, details: details),
          onStatus: (_) {},
          onMinus: (_) {},
          onPlus: (_) {},
          onSetEpisodes: (_) {},
          onOpen: () {},
          onRemove: () {},
          onClose: () {},
        );
      },
    ),
]);

Widget _samples(double gap, List<Widget> children) =>
    Wrap(spacing: gap, runSpacing: gap, children: children);

Widget _foot(String label, CardFoot foot) => SizedBox(
  width: Tokens.gridCardMinWidth,
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppText.caption(Tokens.inkMuted)),
      const SizedBox(height: Tokens.space2),
      ColoredBox(color: Tokens.wellFill, child: foot),
    ],
  ),
);
